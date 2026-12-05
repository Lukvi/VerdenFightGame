extends Control
## Modo Sobrevivência: tela entre lutas e tela de fim de corrida. Só apresentação; lógica em Modes/SurvivalRun.gd.
const UiFit = preload("res://Game/UI/UiFit.gd")
const MenuKit = preload("res://Game/UI/MenuKit.gd")
const Fonts = preload("res://Game/UI/Fonts.gd")
const TexUtil = preload("res://Game/Core/TexUtil.gd")
signal done(action: String)   ## "go" | "menu"

var run: RefCounted
var roster := {}
var kind := "pre"             ## pre | ending
var best := 0
var new_best := false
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
			done.emit("go" if kind == "pre" else "menu")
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
	var ac := MenuKit.accent(String(run.opponent() if kind == "pre" else run.player))
	if kind == "ending":
		MenuKit.header(self, "FIM DA SOBREVIVÊNCIA", String((roster.get(run.player, {}) as Dictionary).get("name", run.player)).to_upper(), k)
		MenuKit.text(self, str(run.wins), Vector2(0, 260), 200, Color(MenuKit.GOLD_HI, k), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(900))
		MenuKit.text(self, "VITÓRIA%s SEGUIDA%s" % ["" if run.wins == 1 else "S", "" if run.wins == 1 else "S"], Vector2(0, 480), 28, Color(MenuKit.CREAM, k), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(800))
		var msg := "NOVO RECORDE!" if new_best else "Recorde: %d" % best
		MenuKit.text(self, msg, Vector2(0, 540), 24, Color(1.0, 0.8, 0.3, k) if new_best else Color(0.75, 0.7, 0.85, k), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
		MenuKit.text(self, "ENTER ►  MENU", Vector2(0, 660), 22, Color(MenuKit.GOLD_HI, k * (0.6 + 0.4 * sin(tt * 5.0))), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
		return
	MenuKit.header(self, "SOBREVIVÊNCIA", "SEQUÊNCIA %d  ·  %s  ·  RECORDE %d" % [run.wins, String(["FÁCIL", "NORMAL", "DIFÍCIL"][clampi(run.ai_level(), 0, 2)]), best], k)
	var opp: String = run.opponent()
	var o: Dictionary = roster.get(opp, {})
	var me: Dictionary = roster.get(run.player, {})
	var r := Rect2(570, 150, 140, 170)
	MenuKit.panel(self, r, true, 0.9 * k, ac)
	var t := _port(opp)
	if t != null:
		draw_texture_rect(t, r.grow(-6), false, Color(1, 1, 1, k))
	MenuKit.text(self, String(me.get("name", run.player)).to_upper() + "   ×   " + String(o.get("name", opp)).to_upper(), Vector2(0, 372), 46, Color(MenuKit.CREAM, k), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(900))
	MenuKit.text(self, String(o.get("tag", "")), Vector2(0, 416), 20, Color(ac, k), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
	# barra de vida que será carregada
	var bw := 420.0
	var bx := 430.0
	draw_rect(Rect2(bx, 500, bw, 18), Color(0.15, 0.12, 0.2, k))
	draw_rect(Rect2(bx, 500, bw * run.carry, 18), Color(0.4, 0.9, 0.5, k) if run.carry > 0.6 else Color(0.95, 0.75, 0.3, k))
	MenuKit.text(self, "SUA VIDA NA LUTA: %d%%  (recupera 30%% entre lutas)" % int(round(run.carry * 100.0)), Vector2(0, 532), 16, Color(0.8, 0.76, 0.9, k), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
	MenuKit.text(self, "UMA VIDA SÓ — A PRIMEIRA DERROTA ENCERRA A CORRIDA", Vector2(0, 580), 16, Color(1.0, 0.45, 0.4, k * (0.7 + 0.3 * sin(tt * 3.0))), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
	MenuKit.text(self, "ENTER ►  LUTAR", Vector2(0, 660), 22, Color(MenuKit.GOLD_HI, k * (0.6 + 0.4 * sin(tt * 5.0))), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
	MenuKit.hints(self, [["Enter", "lutar", "A"], ["Esc", "desistir", "B"]], false)
