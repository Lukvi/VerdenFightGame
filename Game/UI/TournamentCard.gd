extends Control
## Torneio dos Reinos: chave (bracket), apresentação da fase, eliminação e campeão. Só apresentação; a lógica está em Modes/Tournament.gd.
const UiFit = preload("res://Game/UI/UiFit.gd")
const MenuKit = preload("res://Game/UI/MenuKit.gd")
const Fonts = preload("res://Game/UI/Fonts.gd")
const TexUtil = preload("res://Game/Core/TexUtil.gd")
signal done(action: String)   ## "go" | "menu"

var run: RefCounted
var roster := {}
var kind := "pre"             ## pre | out | end
var report := {}              ## end: {hero, placement, xp, unlocked:[nomes], level_up}
var cur_match := {}           ## pre: a luta que vem a seguir
var tt := 0.0
var _ports := {}


func _ready() -> void:
	UiFit.attach(self)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _port(id: String) -> Texture2D:
	if not _ports.has(id):
		_ports[id] = TexUtil.load_tex("res://Assets/Characters/%s/Portrait/portrait.png" % id)
	return _ports[id]


func _name_of(id: String) -> String:
	return String((roster.get(id, {}) as Dictionary).get("name", id)).to_upper()


func _process(d: float) -> void:
	tt += d
	if tt > 0.6:
		if Input.is_action_just_pressed("nav_ok"):
			done.emit("go")
		elif Input.is_action_just_pressed("nav_back") and kind == "pre":
			done.emit("menu")
	queue_redraw()


func _draw() -> void:
	draw_rect(MenuKit.FULLR, Color(0.02, 0.01, 0.05, 1.0))
	MenuKit.vignette(self, 0.7)
	MenuKit.embers(self, tt, Rect2(0, 0, 1280, 720), 34, 0.6, 11)
	if run == null:
		return
	var k := MenuKit.ease_out(tt * 2.0)
	match kind:
		"pre":
			_draw_pre(k)
		"out":
			_draw_out(k)
		_:
			_draw_end(k)


## Posição (centro) da entrada `i` na coluna `r` da chave.
func _slot(r: int, i: int, area: Rect2, cols: int) -> Vector2:
	var colw := area.size.x / float(cols)
	var n0: int = run.size
	var step := area.size.y / float(n0)
	var span := step * float(1 << r)
	return Vector2(area.position.x + colw * (float(r) + 0.5), area.position.y + span * (float(i) + 0.5))


func _entry(c: Vector2, id: String, w: float, state: int, k: float, h := 40.0) -> void:
	# state: 0 pendente, 1 vencedor, 2 derrotado, 3 luta atual, 4 vazio
	var r := Rect2(c.x - w * 0.5, c.y - h * 0.5, w, h)
	var ac := MenuKit.accent(id) if id != "" else Color(0.4, 0.4, 0.5)
	var a := k * (0.45 if state == 2 else 1.0)
	draw_rect(r, Color(0.05, 0.03, 0.08, 0.88 * a))
	draw_rect(r, Color(MenuKit.GOLD if state == 3 else ac, (1.0 if state == 3 else 0.55) * a), false, 2.0 if state == 3 else 1.0)
	if id == "":
		MenuKit.text(self, "?", Vector2(r.position.x, r.position.y + 29), 24, Color(0.5, 0.5, 0.6, a), w, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(800))
		return
	var t := _port(id)
	if t != null:
		draw_texture_rect(t, Rect2(r.position.x + 2, r.position.y + 2, h - 4, h - 4), false, Color(1, 1, 1, a))
	var col := Color(1, 0.95, 0.8, a) if state != 2 else Color(0.6, 0.58, 0.64, a)
	MenuKit.text_fit(self, _name_of(id), Vector2(r.position.x + h + 4, r.position.y + h * 0.5 + 6), 17 if h >= 36 else 14, col, w - h - 10, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800), 10)
	if run.is_human(id):
		draw_rect(Rect2(r.end.x - 6, r.position.y, 6, r.size.y), Color(MenuKit.GOLD_HI, a))
	if state == 1:
		draw_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), Color(0.45, 1.0, 0.55, a))


func _draw_bracket(k: float, area: Rect2) -> void:
	var cols: int = run.total_rounds() + 1
	var w := minf(190.0, area.size.x / float(cols) - 34.0)
	var bh := minf(40.0, area.size.y / float(run.size) - 3.0)
	for r in cols:
		if r < cols - 1:
			var name: String = run.round_name_at(r)
			MenuKit.text(self, name, Vector2(area.position.x + area.size.x / float(cols) * float(r), area.position.y - 30), 14, Color(MenuKit.GOLD, 0.8 * k), area.size.x / float(cols), HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
		else:
			MenuKit.text(self, "CAMPEÃO", Vector2(area.position.x + area.size.x / float(cols) * float(r), area.position.y - 30), 14, Color(MenuKit.GOLD_HI, 0.9 * k), area.size.x / float(cols), HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
	for r in cols:
		var count: int = run.size >> r if r < cols - 1 else 1
		for i in count:
			var c := _slot(r, i, area, cols)
			var id := ""
			var st := 4
			if r < cols - 1:
				if r < run.rounds.size():
					var m: Dictionary = run.rounds[r][i / 2]
					id = String(m["a"]) if i % 2 == 0 else String(m["b"])
					st = 0
					if m["played"]:
						st = 1 if String(m["winner"]) == id else 2
					elif r == run.round_idx and not cur_match.is_empty() and (m["a"] == cur_match.get("a", "") and m["b"] == cur_match.get("b", "")):
						st = 3
			else:
				id = String(run.champion)
				st = 1 if id != "" else 4
			_entry(c, id, w, st, k, bh)
			# ligações para a coluna seguinte
			if r < cols - 2 and i % 2 == 0:
				var c2 := _slot(r, i + 1, area, cols)
				var nx := _slot(r + 1, i / 2, area, cols)
				var xe := c.x + w * 0.5
				var xm := (xe + nx.x - w * 0.5) * 0.5
				var lc := Color(0.55, 0.45, 0.3, 0.7 * k)
				draw_line(Vector2(xe, c.y), Vector2(xm, c.y), lc, 1.5)
				draw_line(Vector2(xe, c2.y), Vector2(xm, c2.y), lc, 1.5)
				draw_line(Vector2(xm, c.y), Vector2(xm, c2.y), lc, 1.5)
				draw_line(Vector2(xm, nx.y), Vector2(nx.x - w * 0.5, nx.y), lc, 1.5)
			elif r == cols - 2:
				var nx2 := _slot(cols - 1, 0, area, cols)
				var lc2 := Color(0.55, 0.45, 0.3, 0.7 * k)
				draw_line(Vector2(c.x + w * 0.5, c.y), Vector2(nx2.x - w * 0.5, nx2.y), lc2, 1.5)


func _draw_pre(k: float) -> void:
	var rn: String = run.round_name()
	# abertura da fase: título grande que se recolhe para o cabeçalho
	var big := clampf(1.0 - tt / 1.4, 0.0, 1.0)
	if big > 0.0:
		MenuKit.text(self, rn, Vector2(0, 380), 84 + int(big * 20.0), Color(1, 0.92, 0.7, big), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(900))
	MenuKit.header(self, "TORNEIO DOS REINOS", rn, k)
	_draw_bracket(k, Rect2(70, 190, 1140, 360))
	if not cur_match.is_empty():
		var a := String(cur_match["a"])
		var b := String(cur_match["b"])
		MenuKit.text(self, "%s   ×   %s" % [_name_of(a), _name_of(b)], Vector2(0, 600), 38, Color(MenuKit.CREAM, k), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(900))
		var who := ""
		if run.is_human(a) and run.is_human(b):
			who = "DUELO ENTRE OS DOIS JOGADORES"
		elif run.is_human(a) or run.is_human(b):
			who = "SUA LUTA  ·  IA %s" % ["FÁCIL", "NORMAL", "DIFÍCIL"][run.level]
		MenuKit.text(self, who, Vector2(0, 632), 17, Color(MenuKit.GOLD, k), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
	MenuKit.text(self, "ENTER ►  LUTAR", Vector2(0, 676), 22, Color(MenuKit.GOLD_HI, k * (0.6 + 0.4 * sin(tt * 5.0))), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
	MenuKit.hints(self, [["Enter", "lutar", "A"], ["Esc", "sair do torneio", "B"]], false)


func _draw_out(k: float) -> void:
	MenuKit.header(self, "ELIMINADO", String(report.get("placement", "")), k)
	_draw_bracket(k, Rect2(70, 190, 1140, 360))
	MenuKit.para(self, "Seu torneio terminou. Veja como a chave se resolve: o restante será simulado com combates reais entre as CPUs.", Vector2(240, 590), 800, 20, Color(0.9, 0.88, 0.95, k), 28.0)
	MenuKit.text(self, "ENTER ►  SIMULAR O RESTANTE", Vector2(0, 676), 22, Color(MenuKit.GOLD_HI, k * (0.6 + 0.4 * sin(tt * 5.0))), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))


func _draw_end(k: float) -> void:
	var ch: String = run.champion
	var ac := MenuKit.accent(ch)
	MenuKit.header(self, "CAMPEÃO DOS REINOS", _name_of(ch), k)
	var t := _port(ch)
	if t != null:
		draw_texture_rect(t, Rect2(70, 150, 250, 300), false, Color(1, 1, 1, k))
	draw_rect(Rect2(70, 150, 250, 300), Color(ac, 0.6 * k), false, 2.0)
	_draw_bracket(k, Rect2(350, 190, 860, 260))
	var hero := String(report.get("hero", ""))
	var st: Dictionary = run.stats.get(hero, {})
	var y := 500.0
	var champ_me: bool = hero == ch
	MenuKit.text(self, ("VOCÊ É O CAMPEÃO!" if champ_me else "SEU RESULTADO: %s" % String(report.get("placement", ""))), Vector2(70, y), 28, Color(1.0, 0.9, 0.55, k) if champ_me else Color(0.9, 0.88, 0.95, k), 1140, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
	MenuKit.text(self, "%s   ·   Lutas: %d V / %d D   ·   Rounds: %d × %d   ·   +%d XP%s" % [_name_of(hero), int(st.get("wins", 0)), int(st.get("losses", 0)), int(st.get("rounds_won", 0)), int(st.get("rounds_lost", 0)), int(report.get("xp", 0)), "   ·   NÍVEL SUBIU!" if bool(report.get("level_up", false)) else ""], Vector2(70, y + 36), 19, Color(0.85, 0.83, 0.9, k), 1140, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	var yy := y + 66.0
	for n in (report.get("unlocked", []) as Array).slice(0, 3):
		MenuKit.text(self, "CONQUISTA: " + String(n), Vector2(70, yy), 18, Color(1.0, 0.85, 0.45, k), 1140, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
		yy += 26.0
	MenuKit.text(self, "ENTER ►  MENU", Vector2(0, 690), 22, Color(MenuKit.GOLD_HI, k * (0.6 + 0.4 * sin(tt * 5.0))), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
