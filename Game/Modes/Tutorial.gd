extends RefCounted
## Tutorial jogável: lições em sequência, cada uma validada pela própria simulação (eventos e estado do P1).
## Lógica pura, sem cena: o FightScene3D chama feed() a cada quadro simulado e usa dummy_input() para o P2.
const LESSONS := [
	{"id": "walk", "title": "MOVER", "text": "Segure {right} ou {left} para andar.", "goal": 3.0, "unit": "m"},
	{"id": "jump", "title": "PULAR", "text": "Aperte {up} para pular.", "goal": 1, "unit": "x"},
	{"id": "dash", "title": "DASH", "text": "Toque duas vezes {right} ou {left} para dar um dash.", "goal": 2, "unit": "x"},
	{"id": "block", "title": "BLOQUEAR", "text": "Segure {back} (para trás) enquanto o boneco ataca. Agachado ({down}) também bloqueia golpes baixos.", "goal": 3, "unit": "x"},
	{"id": "light", "title": "GOLPE LEVE", "text": "Aproxime-se e aperte {light}. É rápido e abre os combos.", "goal": 3, "unit": "hits", "move": "light"},
	{"id": "medium", "title": "GOLPE MÉDIO", "text": "Aperte {medium}: mais alcance e dano que o leve.", "goal": 2, "unit": "hits", "move": "medium"},
	{"id": "heavy", "title": "GOLPE PESADO", "text": "Aperte {heavy}: lento, mas muito forte.", "goal": 2, "unit": "hits", "move": "heavy"},
	{"id": "fwd", "title": "GOLPE DE AVANÇO", "text": "Segure {forward} e aperte {medium}: o golpe avança e acerta quem se defende agachado.", "goal": 1, "unit": "hits", "move": "fwd_m", "needs": "fwd_m"},
	{"id": "sweep", "title": "RASTEIRA", "text": "Segure {down} e aperte {heavy}: derruba o oponente.", "goal": 1, "unit": "hits", "move": "sweep", "needs": "sweep"},
	{"id": "air", "title": "GOLPE NO AR", "text": "Pule ({up}) e aperte {light}, {medium} ou {heavy} no ar. O pesado no ar mergulha. Máximo 2 golpes por pulo.", "goal": 1, "unit": "hits", "moves": ["air", "air_m", "air_h"]},
	{"id": "combo", "title": "COMBO", "text": "Encadeie 3 golpes seguidos sem o oponente se recuperar. Dica: leve, leve, médio.", "goal": 3, "unit": "hits"},
	{"id": "special", "title": "ESPECIAL", "text": "Aperte {special}. Alguns especiais mudam com a direção ({forward}, {back}, {down}).", "goal": 1, "unit": "x"},
	{"id": "ex", "title": "ESPECIAL REFORÇADO", "text": "Aperte {special} e {medium} juntos. Gasta 25 de medidor e dá +30% de dano e mais vantagem.", "goal": 1, "unit": "x"},
	{"id": "tech", "title": "ESCAPAR DE AGARRÃO", "text": "O boneco vai tentar te agarrar. Aperte {grab} um instante antes do contato para escapar.", "goal": 2, "unit": "x"},
	{"id": "breaker", "title": "QUEBRA-COMBO", "text": "Quando o boneco te acertar em combo, segure {forward} e aperte {heavy} (50 de medidor, uma vez por combo).", "goal": 1, "unit": "x"},
	{"id": "ult", "title": "ULTIMATE", "text": "O medidor está cheio. Aperte {ult} para soltar a ultimate.", "goal": 1, "unit": "x"},
]

var lessons: Array = []
var label := "LIÇÃO"      ## "DESAFIO" no modo Desafios de Combo
var _hist: Array = []     ## golpes do jogador 1 no combo em curso (desafios "seq")
var idx := 0
var progress := 0.0
var done_t := -1          ## contagem após concluir uma lição (mostra ✓ antes de avançar)
var finished := false
var _walk_prev := 0.0
var _last_hit_count := 0
var _t := 0


static func create(moves: Dictionary) -> RefCounted:
	var t = load("res://Game/Modes/Tutorial.gd").new()
	for l in LESSONS:
		if l.has("needs") and not moves.has(String(l["needs"])):
			continue
		t.lessons.append(l)
	return t


const MOVE_LABEL := {"light": "Leve", "medium": "Médio", "heavy": "Pesado", "low": "Baixo", "low_m": "Baixo médio", "air": "Aéreo"}


## Desafios de Combo: sequências geradas a partir do grafo de cancelamentos do próprio lutador (moves[x].cancels).
## Cada desafio ("seq") conclui quando os últimos golpes do combo em curso completam a sequência.
static func create_trials(char_data: Dictionary) -> RefCounted:
	var t = load("res://Game/Modes/Tutorial.gd").new()
	t.label = "DESAFIO"
	var mv: Dictionary = char_data.get("moves", {})
	var sp: Dictionary = char_data.get("specials", {})
	var seqs: Array = []   # [{names:[eventos], shown:[rótulos], keys:"texto"}]
	# elo válido: o grupo está nos cancelamentos E o próximo golpe chega antes de a vítima sair do hitstun (margem de 3 quadros de reação)
	var reach := func(a: String, b: String) -> int:   # quadros até o golpe/projétil b acertar
		if not mv.has(b):
			return 999
		var st := int(mv[b].get("startup", 10))
		if mv[b].has("spawn") and not (mv[b]["spawn"] as Array).is_empty():
			var pr: Dictionary = mv[b]["spawn"][0]
			st = int(pr.get("frame", st)) + int(1.0 / maxf(absf(float(pr.get("vx", 0.3))), 0.05))
		return st
	var cancels := func(a: String, grp: String, target := "") -> bool:
		if not mv.has(a) or not (mv[a].get("cancels", []) as Array).has(grp):
			return false
		var nxt: Array = []
		if grp == "special" and target != "":
			nxt.append(target)
		elif grp == "special":
			for slot in ["neutral", "fwd", "down"]:
				if sp.has(slot): nxt.append(String(sp[slot]))
		else:
			nxt.append(grp)
		for b in nxt:
			if int(reach.call(a, b)) + 3 <= int(mv[a].get("hitstun", 0)):
				return true
		return false
	var ender := func(slot: String) -> Dictionary:
		var n := String(sp.get(slot, ""))
		if n == "" or not mv.has(n):
			return {}
		var ev := n
		if mv[n].has("spawn") and not (mv[n]["spawn"] as Array).is_empty():
			ev = String(mv[n]["spawn"][0].get("name", n + "_proj"))
		return {"ev": ev, "name": n}
	var enders := []
	for slot in ["neutral", "fwd", "down"]:
		var e: Dictionary = ender.call(slot)
		if not e.is_empty():
			e["slot"] = slot
			enders.append(e)
	var add := func(names: Array, shown: Array, hint: String) -> void:
		seqs.append({"names": names, "shown": shown, "hint": hint})
	if cancels.call("light", "medium") and cancels.call("medium", "heavy"):
		add.call(["light", "medium", "heavy"], ["{light}", "{medium}", "{heavy}"], "Leve, médio e pesado: o combo básico.")
	for e in enders:
		var key: String = {"neutral": "{special}", "fwd": "{forward}+{special}", "down": "{down}+{special}"}[e["slot"]]
		if cancels.call("light", "medium") and cancels.call("medium", "special", e["name"]):
			add.call(["light", "medium", e["ev"]], ["{light}", "{medium}", key], "Cancele o golpe médio em especial.")
		elif cancels.call("light", "special", e["name"]):
			add.call(["light", e["ev"]], ["{light}", key], "Cancele o golpe leve em especial.")
		if cancels.call("heavy", "special", e["name"]):
			add.call(["heavy", e["ev"]], ["{heavy}", key], "Cancele o pesado em especial.")
		if cancels.call("low", "special", e["name"]):
			add.call(["low", e["ev"]], ["{down}+{light}", key], "Baixo cancelado em especial.")
	var seen := {}
	var n := 0
	for q in seqs:
		var k := ",".join(q["names"])
		if seen.has(k) or n >= 6:
			continue
		if not _validate(char_data, q["names"]):   # só entram desafios comprovadamente cumpríveis na simulação
			continue
		seen[k] = true
		n += 1
		t.lessons.append({"id": "seq", "title": "COMBO %d" % n, "text": "%s   %s" % [" › ".join(q["shown"]), q["hint"]], "goal": (q["names"] as Array).size(), "unit": "golpes", "seq": q["names"]})
	if t.lessons.is_empty():
		t.lessons.append({"id": "combo", "title": "COMBO", "text": "Encadeie 3 golpes seguidos.", "goal": 3, "unit": "hits"})
	return t


## Entrada que dispara o golpe/projétil `name` do lutador (normais, baixo e especiais por direção).
static func _input_for(char_data: Dictionary, name: String) -> Dictionary:
	var d := {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false}
	if name in ["light", "medium", "heavy"]:
		d[name] = true
	elif name == "low":
		d["down"] = true
		d["light"] = true
	elif name != "":
		d["special"] = true
		var sp: Dictionary = char_data.get("specials", {})
		var mv: Dictionary = char_data.get("moves", {})
		for slot in sp:
			var mvn := String(sp[slot])
			if not mv.has(mvn):
				continue
			var pn := String(mv[mvn]["spawn"][0].get("name", mvn)) if mv[mvn].has("spawn") and not (mv[mvn]["spawn"] as Array).is_empty() else mvn
			if pn == name:
				if slot == "fwd":
					d["x"] = 1
				elif slot == "down":
					d["down"] = true
	return d


## Roda a sequência contra um boneco parado: true se o desafio conclui.
static func _validate(char_data: Dictionary, names: Array) -> bool:
	var FS = load("res://Game/Combat/FightSim.gd")
	var DB = load("res://Game/Core/CharacterDB.gd")
	var sim = FS.new(char_data, DB.load_character("dan"))
	sim.f[0].x = -0.5
	sim.f[1].x = 0.5
	var t = load("res://Game/Modes/Tutorial.gd").new()
	t.lessons.append({"id": "seq", "goal": names.size(), "seq": names})
	var step := 0
	var armed := true
	var idle := _input_for(char_data, "")
	for fr in 400:
		var press := idle
		if fr >= 3 and armed and step < names.size():
			press = _input_for(char_data, String(names[step]))
			armed = false
		sim.tick([press, idle])
		for ev in sim.last_events:
			if int(ev["attacker"]) != 0 or step >= names.size():
				continue
			if String(ev["type"]) == "hit" and String(ev["move"]) == String(names[step]):
				step += 1
				armed = true
			elif String(ev["type"]) == "spawn" and step == names.size() - 1:
				armed = false
		t.feed(sim, sim.last_events)
		if t.done_t >= 0:
			return true
	return false


func lesson() -> Dictionary:
	return lessons[mini(idx, lessons.size() - 1)]


func fraction() -> float:
	return clampf(progress / float(lesson()["goal"]), 0.0, 1.0)


## Quadro simulado: atualiza o progresso da lição atual. sim = FightSim; events = sim.last_events.
func feed(sim, events: Array) -> void:
	if finished:
		return
	_t += 1
	if done_t >= 0:
		done_t += 1
		if done_t >= 70:
			done_t = -1
			idx += 1
			progress = 0.0
			_hist.clear()
			_walk_prev = sim.f[0].x
			if idx >= lessons.size():
				finished = true
		return
	var l: Dictionary = lesson()
	var p = sim.f[0]
	match String(l["id"]):
		"walk":
			if p.is_grounded() and p.state == 1:   # S.WALK
				progress += absf(p.x - _walk_prev)
			_walk_prev = p.x
		"jump":
			if p.y > 0.4 and progress < 1.0:
				progress = 1.0
		"dash":
			if p.state == 9 and _last_state != 9:   # S.DASH (borda de subida)
				progress += 1.0
		"block":
			for ev in events:
				if String(ev["type"]) == "block" and int(ev["defender"]) == 0:
					progress += 1.0
		"combo":
			progress = maxf(progress, float(p.combo_hits))
		"seq":
			for ev in events:
				if String(ev["type"]) == "hit" and int(ev["attacker"]) == 0:
					if sim.f[1].combo_hits == 1:   # (0 = golpe que derruba zera o contador no mesmo quadro) o contador de combo fica no lutador que apanha
						_hist.clear()
					_hist.append(String(ev["move"]))
			var sq: Array = l["seq"]
			var kmax := 0
			for k in range(1, mini(sq.size(), _hist.size()) + 1):
				if _hist.slice(_hist.size() - k) == sq.slice(0, k):
					kmax = k
			progress = float(kmax)
			if sim.f[1].combo_hits == 0 and not _hist.is_empty() and kmax < sq.size():   # combo terminou sem completar: recomeça
				_hist.clear()
		"special":
			for ev in events:
				if int(ev["attacker"]) != 0:
					continue
				var t := String(ev["type"])
				if t == "spawn" or (t == "hit" and (String(ev["move"]).begins_with("sp_") or String(ev["move"]).ends_with("_proj"))):
					progress += 1.0
		"ex":
			p.meter = maxf(p.meter, 60.0)
			if p.ex_just:
				progress += 1.0
		"tech":
			for ev in events:
				if String(ev["type"]) == "tech" and int(ev["attacker"]) == 0:
					progress += 1.0
		"breaker":
			p.meter = maxf(p.meter, 60.0)
			for ev in events:
				if String(ev["type"]) == "breaker" and int(ev["attacker"]) == 0:
					progress += 1.0
		"ult":
			p.meter = 100.0
			for ev in events:
				if String(ev["type"]) == "ult_start" and int(ev["attacker"]) == 0:
					progress += 1.0
		_:
			for ev in events:
				if String(ev["type"]) == "hit" and int(ev["attacker"]) == 0:
					var mv := String(ev["move"])
					if (l.has("move") and mv == String(l["move"])) or (l.has("moves") and mv in l["moves"]):
						progress += 1.0
	_last_state = p.state
	if progress >= float(l["goal"]) - 0.0001:
		progress = float(l["goal"])
		done_t = 0


var _last_state := 0


## Entrada do boneco (P2): parado; na lição "bloquear" se aproxima e ataca de tempos em tempos.
func dummy_input(sim) -> Dictionary:
	var d := {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false}
	if finished or idx >= lessons.size() or done_t >= 0:
		return d
	var id := String(lesson()["id"])
	if not id in ["block", "tech", "breaker"]:
		return d
	var dist: float = absf(sim.f[0].x - sim.f[1].x)
	var me = sim.f[1]
	if not me.is_actionable() and me.state != 4:   # só age livre ou em ataque (4 = ATTACK)
		return d
	match id:
		"block":
			if dist > 1.3:
				d["x"] = -1 if sim.f[1].x > sim.f[0].x else 1
			elif _t % 80 == 0:
				d["light"] = true
		"tech":
			if dist > 1.1:
				d["x"] = -1 if sim.f[1].x > sim.f[0].x else 1
			elif _t % 110 == 0:
				d["grab"] = true
		"breaker":
			if dist > 1.15:
				d["x"] = -1 if sim.f[1].x > sim.f[0].x else 1
			else:
				var c := _t % 150
				if c == 0:
					d["light"] = true
				elif c == 9:
					d["medium"] = true
				elif c == 22:
					d["heavy"] = true
	return d
