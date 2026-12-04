extends RefCounted
## Ecos de Verden: lógica pura (sem cena) de uma batalha histórica. Dados em Game/Data/Echoes.json, com proveniência
## por campo: C = canônico (livro), A = adaptação de jogo, P = pendente. A cena (FightScene3D) só apresenta e aplica
## o que esta classe decide. Fases: title → talk → fight ⇄ beat → finale → ending.
const DATA_PATH := "res://Game/Data/Echoes.json"
const SAVE_PATH := "user://echoes.json"
const FighterLogic = preload("res://Game/Combat/FighterLogic.gd")

var echo: Dictionary = {}
var alt := false                ## realidade alternativa: o resultado é livre
var fi := {}                    ## id do lutador -> índice no sim
var phase := "title"
var t := 0                      ## quadros na fase atual
var fight_frames := 0
var beats_done: Array = []
var recomposed := false         ## o Eco precisou intervir (piso de vida ou tempo)
var dmg := [0, 0]
var downs := [0, 0]
var getups := [0, 0]
var prev_hp := [-1, -1]
var prev_state := [-1, -1]
var _was_down := [false, false]
var lines: Array = []
var li := 0
var lt := 0
var cur_beat := ""
var sword_at := -1
var ended := false
var alt_winner := -1
var toasts: Array = []          ## textos para a cena exibir {text, kind}


static func load_data() -> Dictionary:
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


static func find(id: String, data := {}) -> Dictionary:
	var d: Dictionary = data if not data.is_empty() else load_data()
	for e in d.get("echoes", []):
		if String(e.get("id", "")) == id:
			return e
	return {}


static func create(echo_id: String, ids: Array, alt_reality := false, data := {}) -> RefCounted:
	var r = load("res://Game/Modes/EchoRun.gd").new()
	r.echo = find(echo_id, data)
	r.alt = alt_reality
	for i in ids.size():
		r.fi[String(ids[i])] = i
	return r


func rules() -> Dictionary:
	return echo.get("rules", {})


func busy() -> bool:
	return phase in ["title", "talk", "beat", "finale"]


func me() -> String:
	return String(echo["fighters"][0])


func beat(id: String) -> Dictionary:
	for b in echo.get("beats", []):
		if String(b["id"]) == id:
			return b
	return {}


func _frac(sim, id: String) -> float:
	var f = sim.f[int(fi[id])]
	return float(f.hp) / float(f.max_hp)


# ------------------------------------------------------------ diálogo
func _line_frames(l: Dictionary) -> int:
	return clampi(70 + String(l.get("text", "")).length() * 3, 110, 300)


func _start_lines(ls: Array) -> void:
	lines = ls
	li = 0
	lt = 0


## Avança as falas; true quando acabaram.
func _talk(ok: bool) -> bool:
	if lines.is_empty():
		return true
	lt += 1
	if lt >= _line_frames(lines[li]) or (ok and lt > 24):
		li += 1
		lt = 0
		if li >= lines.size():
			lines = []
			return true
	return false


func current_line() -> Dictionary:
	if lines.is_empty() or li >= lines.size():
		return {}
	return lines[li]


## Chamado a cada quadro enquanto busy(); retorna evento para a cena: "" | "talk_start" | "fight_start" | "beat_end:<id>"
func step_busy(ok: bool) -> String:
	t += 1
	match phase:
		"title":
			if t >= 230 or (ok and t > 70):
				phase = "talk"
				t = 0
				_start_lines(echo.get("intro_dialogue", []))
				return "talk_start"
		"talk":
			if _talk(ok):
				phase = "fight"
				t = 0
				return "fight_start"
		"beat":
			if _talk(ok):
				var id := cur_beat
				beats_done.append(id)
				cur_beat = ""
				t = 0
				phase = "finale" if id == "pin" else "fight"
				return "beat_end:" + id
	return ""


# ------------------------------------------------------------ luta
## Chamado após cada sim.tick() na fase fight. Retorna "" | "beat:<id>" | "end_alt".
func after_tick(sim) -> String:
	fight_frames += 1
	for i in 2:
		var f = sim.f[i]
		if prev_hp[i] >= 0 and f.hp < prev_hp[i]:
			dmg[1 - i] += prev_hp[i] - f.hp
		var is_down: bool = f.state == FighterLogic.S.DOWN
		if is_down and not _was_down[i]:
			downs[i] += 1
		if _was_down[i] and f.state == FighterLogic.S.GETUP:
			getups[i] += 1
			_was_down[i] = false
		if is_down:
			_was_down[i] = true
		prev_hp[i] = f.hp
		prev_state[i] = f.state
	if alt:
		if "sword" not in beats_done and _beat_due(sim, "sword") != "":
			return _begin("sword")
		if sim.winner != -1:
			alt_winner = sim.winner
			return "end_alt"
		return ""
	# histórico: pisos de vida (o resultado não muda)
	var fl: Dictionary = rules().get("floor", {})
	for id in fl:
		if fi.has(id):
			var f2 = sim.f[int(fi[id])]
			var mn := int(round(float(fl[id]) * float(f2.max_hp)))
			if f2.hp < mn:
				f2.hp = mn
				prev_hp[int(fi[id])] = mn
	for b in echo.get("beats", []):
		var id := String(b["id"])
		if id == "final" or id in beats_done:
			continue
		var why := _beat_due(sim, id)
		if why != "":
			if why == "forced":
				recomposed = true
				toasts.append({"text": "O ECO SE RECOMPÕE", "kind": "echo"})
				var at: Dictionary = b["at"]
				var tf = sim.f[int(fi[String(at["fighter"])])]
				tf.hp = mini(tf.hp, int(float(tf.max_hp) * float(at["hp_below"])) - 1)
				prev_hp[int(fi[String(at["fighter"])])] = tf.hp
			return _begin(id)
		break    # em ordem
	return ""


func _beat_due(sim, id: String) -> String:
	var b := beat(id)
	if b.is_empty():
		return ""
	var at: Dictionary = b["at"]
	if at.has("after") and String(at["after"]) not in beats_done:
		return ""
	if at.has("hp_below") and _frac(sim, String(at["fighter"])) < float(at["hp_below"]):
		return "hp"
	if alt:
		return ""
	var base := 0 if id == "sword" else sword_at
	if base >= 0 and at.has("or_frames") and fight_frames - base >= int(at["or_frames"]):
		return "forced"
	var other: String = "marie" if String(at.get("fighter", "")) != "marie" else "trinity"
	if fi.has("marie") and _frac(sim, "marie") <= float(rules().get("floor", {}).get("marie", 0.1)) + 0.005 and at.has("hp_below"):
		return "forced"
	return ""


func _begin(id: String) -> String:
	cur_beat = id
	phase = "beat"
	t = 0
	if id == "sword":
		sword_at = fight_frames
	_start_lines(beat(id).get("lines", []))
	return "beat:" + id


func dmg_mult(id: String) -> float:
	if id == "trinity" and "sword" in beats_done:
		return float(rules().get("sword_dmg_mult", 0.7))
	return 1.0


func sword_broken() -> bool:
	return "sword" in beats_done or cur_beat == "sword"


# ------------------------------------------------------------ objetivos
func _stat(kind: String, id: String) -> int:
	var i := int(fi.get(id, 0))
	match kind:
		"dmg_dealt":
			return dmg[i]
		"getups":
			return getups[i]
		"downs":
			return downs[i]
	return 0


## Estado de um objetivo: {text, done, progress, goal, tag}
func objective_state(o: Dictionary) -> Dictionary:
	var parts := String(o.get("check", "")).split(":")
	var done := false
	var prog := ""
	var goal := 0
	var val := 0
	match parts[0]:
		"beat":
			done = parts[1] in beats_done or (parts[1] == "final" and phase == "ending" and not alt)
		"dmg_dealt", "getups":
			goal = int(parts[2])
			val = _stat(parts[0], parts[1])
			done = val >= goal
			prog = "%d/%d" % [mini(val, goal), goal]
		"no_down":
			done = ended and downs[int(fi[parts[1]])] == 0 and winner_id() == parts[1]
			prog = "" if ended else ("ok" if downs[int(fi[parts[1]])] == 0 else "falhou")
	return {"text": String(o["text"]), "done": done, "progress": prog, "tag": String(o.get("tag", "A")), "failed": parts[0] == "no_down" and downs[int(fi[parts[1]])] > 0}


func winner_id() -> String:
	if alt:
		for k in fi:
			if int(fi[k]) == alt_winner:
				return String(k)
		return ""
	return String(echo.get("canonical_winner", ""))


func objectives_for(side: String) -> Dictionary:
	var o: Dictionary = echo.get("objectives", {}).get(side, {})
	var out := {"marcos": [], "feitos": []}
	for k in out:
		for x in o.get(k, []):
			out[k].append(objective_state(x))
	return out


## Cartão final: {title, text, tag, note, note_tag}
func ending_card() -> Dictionary:
	var e: Dictionary = echo.get("ending", {})
	if alt:
		var a: Dictionary = (e.get("alt", {}) as Dictionary).duplicate()
		a["winner"] = winner_id()
		return a
	var c: Dictionary = (e.get("canon", {}) as Dictionary).duplicate()
	if recomposed:
		var r: Dictionary = e.get("recompoe", {})
		c["note"] = String(r.get("title", "")) + ": " + String(r.get("text", ""))
		c["note_tag"] = String(r.get("tag", "A"))
	return c


func finish() -> void:
	ended = true
	phase = "ending"
	t = 0


# ------------------------------------------------------------ salvamento
func record() -> Dictionary:
	var side := me()
	var o := objectives_for(side)
	var m := 0
	var f := 0
	for x in o["marcos"]:
		if x["done"]:
			m += 1
	for x in o["feitos"]:
		if x["done"]:
			f += 1
	return {"mode": "alt" if alt else "canon", "side": side, "marcos": m, "feitos": f, "frames": fight_frames}


static func load_save(path := SAVE_PATH) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


func save_result(path := SAVE_PATH) -> void:
	var all := load_save(path)
	var id := String(echo.get("id", ""))
	var e: Dictionary = all.get(id, {"canon_done": false, "alt_done": false, "sides": {}, "plays": 0})
	var r := record()
	e["plays"] = int(e.get("plays", 0)) + 1
	if alt:
		e["alt_done"] = true
	else:
		e["canon_done"] = true
	var sides: Dictionary = e.get("sides", {})
	var s: Dictionary = sides.get(r["side"], {"marcos": 0, "feitos": 0})
	s["marcos"] = maxi(int(s.get("marcos", 0)), int(r["marcos"]))
	s["feitos"] = maxi(int(s.get("feitos", 0)), int(r["feitos"]))
	sides[r["side"]] = s
	e["sides"] = sides
	all[id] = e
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(all, " "))
