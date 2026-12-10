extends Control
## Cartão do tutorial: lição atual, instrução com as teclas reais do jogador, barra de progresso e ✓ ao concluir.
const UiFit = preload("res://Game/UI/UiFit.gd")
const Fonts = preload("res://Game/UI/Fonts.gd")
const MenuKit = preload("res://Game/UI/MenuKit.gd")
const GOLD := Color(0.86, 0.70, 0.36)
var tut: RefCounted
var tt := 0.0
const ACTIONS := {"left": "p1_left", "right": "p1_right", "up": "p1_up", "down": "p1_down", "light": "p1_light", "medium": "p1_medium",
	"heavy": "p1_heavy", "special": "p1_special", "ult": "p1_ult", "grab": "p1_grab"}


func _ready() -> void:
	UiFit.attach(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Nome da primeira tecla do teclado ligada à ação (ex.: "J"); "?" se não houver.
static func key_name(action: String) -> String:
	if not InputMap.has_action(action):
		return "?"
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			return OS.get_keycode_string(e.physical_keycode if e.physical_keycode != 0 else e.keycode)
	return "?"


## Troca {right}, {light}... pelas teclas atuais. {forward}/{back} usam a direita/esquerda (jogador 1 começa virado para a direita).
static func fill(text: String) -> String:
	var out := text
	for k in ACTIONS:
		out = out.replace("{%s}" % k, "[" + key_name(String(ACTIONS[k])) + "]")
	out = out.replace("{forward}", "[" + key_name("p1_right") + "]").replace("{back}", "[" + key_name("p1_left") + "]")
	return out


func _process(d: float) -> void:
	tt += d
	queue_redraw()


func _draw() -> void:
	if tut == null:
		return
	var x := 330.0
	var y := 138.0
	var w := 620.0
	var f := Fonts.label(true)
	var fm := Fonts.label()
	if tut.finished:
		draw_rect(Rect2(x, y, w, 120), Color(0.03, 0.02, 0.06, 0.85))
		draw_rect(Rect2(x, y, w, 120), Color(GOLD, 0.8), false, 2.0)
		draw_string(Fonts.title(800), Vector2(x, y + 48), "TUTORIAL CONCLUÍDO", HORIZONTAL_ALIGNMENT_CENTER, w, 30, Color(1, 0.95, 0.8))
		draw_string(fm, Vector2(x, y + 84), "Continue treinando à vontade (F9 abre as ferramentas) ou volte ao menu pelo Pause (Esc).", HORIZONTAL_ALIGNMENT_CENTER, w, 18, Color(0.9, 0.88, 0.95))
		return
	var l: Dictionary = tut.lesson()
	var done: bool = tut.done_t >= 0
	draw_rect(Rect2(x, y, w, 128), Color(0.03, 0.02, 0.06, 0.82))
	draw_rect(Rect2(x, y, w, 128), Color(0.4, 1.0, 0.55, 0.9) if done else Color(GOLD, 0.7), false, 2.0)
	draw_string(f, Vector2(x + 16, y + 26), "%s %d DE %d" % [tut.label, tut.idx + 1, tut.lessons.size()], HORIZONTAL_ALIGNMENT_LEFT, 240, 16, GOLD)
	draw_string(Fonts.title(800), Vector2(x + 16, y + 56), String(l["title"]) + ("  ✓" if done else ""), HORIZONTAL_ALIGNMENT_LEFT, w - 32, 28, Color(0.5, 1.0, 0.6) if done else Color(1, 0.95, 0.8))
	MenuKit.para(self, fill(String(l["text"])), Vector2(x + 16, y + 82), w - 32, 17, Color(0.9, 0.88, 0.95), 21.0, null, 2)
	var bar := Rect2(x + 16, y + 112, w - 32, 8)
	draw_rect(bar, Color(0.15, 0.13, 0.2, 0.9))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * tut.fraction(), bar.size.y)), Color(0.4, 1.0, 0.55) if done else GOLD)
