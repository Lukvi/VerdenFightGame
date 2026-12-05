extends Control
## Treinamento: frame data do último golpe, vantagem no acerto/bloqueio medida na simulação, combo e histórico de comandos do P1.
## Só leitura/apresentação: observa a FightSim, não altera nada.
const UiFit = preload("res://Game/UI/UiFit.gd")
const Fonts = preload("res://Game/UI/Fonts.gd")
const GOLD := Color(0.86, 0.70, 0.36)
const MAX_HIST := 14
const BUTTONS := ["light", "medium", "heavy", "grab", "special", "ult"]
const BTN_LABEL := {"light": "L", "medium": "M", "heavy": "H", "grab": "G", "special": "S", "ult": "U"}

var shown := true
var last := {}          ## último golpe medido: {name, startup, active, recovery, total, kind, damage, att, adv, combo, combo_dmg}
var hist: Array = []    ## [{dir: String, btn: String, n: int}] mais recente no fim
var _meas := {}         ## medição de vantagem em andamento
var _prev_key := ""
var _frame := 0


func _ready() -> void:
	UiFit.attach(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func dir_glyph(x: int, up: bool, down: bool) -> String:
	var h := "→" if x > 0 else ("←" if x < 0 else "")
	var v := "↑" if up else ("↓" if down else "")
	return (v + h) if (v + h) != "" else "·"


## Chamado a cada quadro simulado (fora do hitstop). inp = comandos do P1; events = sim.last_events.
func feed(sim, inp: Dictionary, events: Array) -> void:
	_frame += 1
	var btn := ""
	for b in BUTTONS:
		if bool(inp.get(b, false)):
			btn += String(BTN_LABEL[b])
	var d := dir_glyph(int(inp.get("x", 0)), bool(inp.get("up", false)), bool(inp.get("down", false)))
	var key := d + "|" + btn
	if key == _prev_key and not hist.is_empty() and btn == "":
		hist[hist.size() - 1]["n"] = int(hist[hist.size() - 1]["n"]) + 1
	else:
		if not (key == "·|" and hist.is_empty()):
			hist.append({"dir": d, "btn": btn, "n": 1})
		if hist.size() > MAX_HIST:
			hist.pop_front()
	_prev_key = key
	for ev in events:
		var t := String(ev.get("type", ""))
		if t == "hit" or t == "block":
			var a: int = int(ev["attacker"])
			var mv: Dictionary = sim.f[a].move
			if mv.is_empty() or String(ev.get("move", "")).ends_with("_proj"):
				continue
			var st := int(mv.get("startup", 0))
			var ac := int(mv.get("active", 0))
			var rc := int(mv.get("recovery", 0))
			last = {"name": String(ev["move"]), "startup": st, "active": ac, "recovery": rc, "total": st + ac + rc, "kind": t,
				"damage": int(ev["damage"]), "att": a, "adv": null, "combo": int(sim.f[a].combo_hits), "combo_dmg": int(sim.f[a].combo_damage)}
			_meas = {"att": a, "def": int(ev["defender"]), "t_att": -1, "t_def": -1, "n": 0}
	if not _meas.is_empty():
		_meas["n"] = int(_meas["n"]) + 1
		var fa = sim.f[_meas["att"]]
		var fd = sim.f[_meas["def"]]
		# o atacante começou outro golpe ou foi atingido antes de ficar livre: a vantagem não se aplica
		var pmf: int = int(_meas.get("pmf", 0))
		if int(_meas["t_att"]) < 0 and ((fa.state == 4 and int(fa.move_frame) < pmf) or fa.state == 6 or fa.state == 7):
			last["adv"] = "—"
			_meas = {}
			return
		_meas["pmf"] = int(fa.move_frame)
		if int(_meas["t_att"]) < 0 and fa.is_actionable():
			_meas["t_att"] = _meas["n"]
		if int(_meas["t_def"]) < 0 and fd.is_actionable():
			_meas["t_def"] = _meas["n"]
		if int(_meas["t_att"]) >= 0 and int(_meas["t_def"]) >= 0:
			last["adv"] = int(_meas["t_def"]) - int(_meas["t_att"])
			_meas = {}
		elif int(_meas["n"]) > 150:
			_meas = {}   # derrubada / combo contínuo: sem vantagem definida
		if not _meas.is_empty() and last.get("combo", 0) is int:
			var f2 = sim.f[_meas["att"]]
			last["combo"] = int(f2.combo_hits)
			last["combo_dmg"] = int(f2.combo_damage)


func _process(_d: float) -> void:
	if Input.is_action_just_pressed("train_info"):
		shown = not shown
	queue_redraw()


func _draw() -> void:
	if not shown:
		return
	var x := 1000.0
	var y := 150.0
	var w := 262.0
	draw_rect(Rect2(x, y, w, 270), Color(0.03, 0.02, 0.06, 0.72))
	draw_rect(Rect2(x, y, w, 270), Color(GOLD, 0.6), false, 1.0)
	var f := Fonts.label(true)
	var fm := Fonts.label()
	draw_string(f, Vector2(x + 12, y + 22), "TREINO · ÚLTIMO GOLPE", HORIZONTAL_ALIGNMENT_LEFT, w - 24, 16, GOLD)
	if last.is_empty():
		draw_string(fm, Vector2(x + 12, y + 52), "Acerte ou bloqueie para medir.", HORIZONTAL_ALIGNMENT_LEFT, w - 24, 16, Color(0.8, 0.78, 0.88))
	else:
		draw_string(f, Vector2(x + 12, y + 48), String(last["name"]).to_upper() + ("  (BLOQUEADO)" if last["kind"] == "block" else ""), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 18, Color(1, 0.95, 0.8))
		var rows := [
			["STARTUP", str(last["startup"]) + "f"],
			["ATIVO", str(last["active"]) + "f"],
			["RECUPERAÇÃO", str(last["recovery"]) + "f"],
			["DANO", str(last["damage"])],
		]
		var adv = last.get("adv")
		var veredito := ""
		if adv != null and not (adv is String):
			# heurística de leitura (não é regra do jogo): >0 vantagem; 0 a -3 seguro; pior que -3 o oponente tem tempo de punir
			veredito = "  vantagem" if int(adv) > 0 else ("  seguro" if int(adv) >= -3 else "  ARRISCADO")
		rows.append(["VANTAGEM", (("—" if adv is String else "%+d%s" % [int(adv), veredito]) if adv != null else "…")])
		rows.append(["COMBO", "%d hits · %d" % [int(last["combo"]), int(last["combo_dmg"])]])
		for i in rows.size():
			var yy := y + 74.0 + i * 22.0
			draw_string(fm, Vector2(x + 12, yy), String(rows[i][0]), HORIZONTAL_ALIGNMENT_LEFT, 120, 16, Color(0.72, 0.7, 0.82))
			var col := Color(1, 1, 1)
			if rows[i][0] == "VANTAGEM" and adv != null and not (adv is String):
				col = Color(0.5, 1.0, 0.6) if int(adv) > 0 else (Color(1.0, 0.5, 0.45) if int(adv) < 0 else Color(1, 1, 1))
			draw_string(f, Vector2(x + 132, yy), String(rows[i][1]), HORIZONTAL_ALIGNMENT_LEFT, w - 144, 17, col)
	# histórico de comandos
	var hy := y + 218.0
	draw_string(f, Vector2(x + 12, hy), "COMANDOS (P1)", HORIZONTAL_ALIGNMENT_LEFT, w - 24, 14, GOLD)
	var line := ""
	for i in range(maxi(0, hist.size() - 7), hist.size()):
		var h: Dictionary = hist[i]
		line += "%s%s%s  " % [h["dir"], h["btn"], ("(%d)" % int(h["n"])) if int(h["n"]) > 1 else ""]
	draw_string(fm, Vector2(x + 12, hy + 22), line, HORIZONTAL_ALIGNMENT_LEFT, w - 20, 16, Color(0.92, 0.9, 0.98))
