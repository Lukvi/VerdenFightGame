extends Control
## Modo Torre: tela entre lutas (escada de adversários) e tela de final. Só apresentação; a lógica está em Modes/TowerRun.gd.
const UiFit = preload("res://Game/UI/UiFit.gd")
const MenuKit = preload("res://Game/UI/MenuKit.gd")
const Fonts = preload("res://Game/UI/Fonts.gd")
const TexUtil = preload("res://Game/Core/TexUtil.gd")
signal done(action: String)   ## "go" (continuar) | "menu"

var run: RefCounted
var roster := {}              ## id -> dados do Roster.json
var kind := "pre"             ## pre | ending
var tt := 0.0
var _ports := {}


func _ready() -> void:
	UiFit.attach(self)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _port(id: String) -> Texture2D:
	if not _ports.has(id):
		_ports[id] = TexUtil.load_tex("res://Assets/Characters/%s/Portrait/portrait.png" % id)
	return _ports[id]


func _process(d: float) -> void:
	tt += d
	if tt > 0.5:
		if Input.is_action_just_pressed("nav_ok"):
			done.emit("go")
		elif Input.is_action_just_pressed("nav_back") and kind == "pre":
			done.emit("menu")
	queue_redraw()


func _draw() -> void:
	draw_rect(MenuKit.FULLR, Color(0.02, 0.01, 0.05, 1.0))
	MenuKit.vignette(self, 0.7)
	MenuKit.embers(self, tt, Rect2(0, 0, 1280, 720), 30, 0.6, 7)
	if run == null:
		return
	var k := MenuKit.ease_out(tt * 2.0)
	if kind == "ending":
		_draw_ending(k)
	else:
		_draw_pre(k)


func _draw_pre(k: float) -> void:
	var n: int = run.total()
	MenuKit.header(self, "TORRE", "LUTA %d DE %d  ·  %s" % [run.step + 1, n, String(["FÁCIL", "NORMAL", "DIFÍCIL"][clampi(run.ai_level(), 0, 2)])], k)
	# escada de retratos
	var w := 118.0
	var x0 := (1280.0 - (n * w + (n - 1) * 14.0)) * 0.5
	for i in n:
		var id := String(run.ladder[i])
		var r := Rect2(x0 + i * (w + 14.0), 150, w, 140)
		var done_i: bool = i < run.step
		var now: bool = i == run.step
		MenuKit.panel(self, r, now, 0.9 * k, MenuKit.accent(id))
		var t := _port(id)
		if t != null:
			draw_texture_rect(t, r.grow(-6), false, Color(1, 1, 1, (1.0 if now else (0.35 if done_i else 0.6)) * k))
		if done_i:
			MenuKit.text(self, "✓", Vector2(r.position.x, r.position.y + 94), 60, Color(0.5, 1.0, 0.6, 0.9 * k), w, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(900))
	# confronto atual
	var opp: String = run.opponent()
	var o: Dictionary = roster.get(opp, {})
	var me: Dictionary = roster.get(run.player, {})
	MenuKit.text(self, String(me.get("name", run.player)).to_upper() + "   ×   " + String(o.get("name", opp)).to_upper(), Vector2(0, 372), 50, Color(MenuKit.CREAM, k), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(900))
	MenuKit.text(self, String(o.get("tag", "")), Vector2(0, 410), 20, Color(MenuKit.accent(opp), k), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
	MenuKit.para(self, String(o.get("style", "")), Vector2(300, 452), 680, 20, Color(0.88, 0.86, 0.92, k), 26.0, null, 3)
	if run.is_last():
		MenuKit.text(self, "LUTA FINAL", Vector2(0, 560), 26, Color(1.0, 0.35, 0.3, k * (0.7 + 0.3 * sin(tt * 4.0))), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(800))
	if run.continues > 0:
		MenuKit.text(self, "Continues usados: %d" % run.continues, Vector2(0, 600), 16, Color(0.7, 0.66, 0.8, k), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
	MenuKit.text(self, "ENTER ►  LUTAR", Vector2(0, 660), 22, Color(MenuKit.GOLD_HI, k * (0.6 + 0.4 * sin(tt * 5.0))), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
	MenuKit.hints(self, [["Enter", "lutar", "A"], ["Esc", "sair da torre", "B"]], false)


func _draw_ending(k: float) -> void:
	var me: Dictionary = roster.get(run.player, {})
	var ac := MenuKit.accent(run.player)
	MenuKit.header(self, "TORRE CONCLUÍDA", String(me.get("name", run.player)).to_upper(), k)
	var t := _port(run.player)
	if t != null:
		draw_texture_rect(t, Rect2(140, 170, 340, 410), false, Color(1, 1, 1, k))
	draw_rect(Rect2(140, 170, 340, 410), Color(ac, 0.5 * k), false, 2.0)
	MenuKit.text_fit(self, String(run.ending.get("title", "")), Vector2(560, 250), 40, Color(MenuKit.CREAM, k), 640, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(900), 24)
	draw_rect(Rect2(560, 268, 120, 3), Color(ac, k))
	MenuKit.para(self, String(run.ending.get("text", "")), Vector2(560, 320), 640, 24, Color(0.92, 0.9, 0.96, k), 34.0)
	MenuKit.text(self, "Continues usados: %d" % run.continues, Vector2(560, 560), 18, Color(0.7, 0.66, 0.8, k), 640, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
	MenuKit.text(self, "ENTER ►  MENU", Vector2(0, 660), 22, Color(MenuKit.GOLD_HI, k * (0.6 + 0.4 * sin(tt * 5.0))), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
