extends Control
const TexUtil = preload("res://Game/Core/TexUtil.gd")
const UiFit = preload("res://Game/UI/UiFit.gd")
## Tela de carregamento "versus": retratos, nomes, arena, dica e barra de progresso.
## A cena de luta é montada de forma síncrona; a barra marca as etapas reais (arena → lutadores → pronto).
const Fonts = preload("res://Game/UI/Fonts.gd")
const GOLD := Color(0.86, 0.70, 0.36)
const TIPS := [
	"Segure para trás para bloquear. Agachado, você também bloqueia golpes baixos.",
	"Toque duas vezes para a frente ou para trás para dar um dash.",
	"Encha o medidor de Vestígio até 100% e aperte o botão de ultimate: o jogo sorteia uma das 3 ultimates.",
	"Golpes certos, bloqueios e dano sofrido enchem o medidor de Vestígio.",
	"Cada lutador tem um recurso próprio (água, vapor, dardos, névoa, chi, runa). Veja a barrinha sob a vida.",
	"No modo Treino, F9 abre as ferramentas de teste.",
	"F5 a F8 abrem os painéis de ajuda durante a luta; H fecha.",
]
var ids: Array = []
var roster := {}
var arena_name := ""
var progress := 0.0
var target := 0.0
var stage := "Preparando"
var tt := 0.0
var fade := 0.0
var closing := false
var tip := ""
var portraits := [null, null]


func _ready() -> void:
	UiFit.attach(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tip = TIPS[randi() % TIPS.size()]
	var _c := ConfigFile.new()
	if _c.load("user://verden.cfg") == OK and not bool(_c.get_value("opt", "tips", true)):
		tip = ""
	for i in 2:
		var p := "res://Assets/Characters/%s/Portrait/portrait.png" % ids[i]
		var pt := TexUtil.load_tex(p)   # importado (jogo exportado) ou PNG solto (editor)
		if pt != null:
			portraits[i] = pt
	var rf := FileAccess.open("res://Game/Data/Roster.json", FileAccess.READ)
	if rf != null:
		var rj = JSON.parse_string(rf.get_as_text())
		if typeof(rj) == TYPE_DICTIONARY:
			for fi in rj["fighters"]:
				roster[fi["id"]] = fi


func set_stage(label: String, frac: float) -> void:
	stage = label
	target = frac


func _process(d: float) -> void:
	tt += d
	progress = move_toward(progress, target, d * 0.9)
	if closing:
		fade += d * 3.0
		if fade >= 1.0:
			queue_free()
	queue_redraw()


func _draw() -> void:
	var a := 1.0 - clampf(fade, 0.0, 1.0)
	draw_rect(UiFit.FULL, Color(0.03, 0.02, 0.06, a))
	# fundo: faixas diagonais discretas
	for k in 9:
		var x := -200.0 + k * 220.0 + fmod(tt * 14.0, 220.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 90.0, 0), Vector2(x - 150.0, 720), Vector2(x - 240.0, 720)]), Color(0.18, 0.10, 0.28, 0.16 * a))
	draw_rect(Rect2(-4000, 90, 9280, 3), Color(GOLD, 0.7 * a))
	draw_rect(Rect2(-4000, 560, 9280, 3), Color(GOLD, 0.7 * a))
	draw_string(Fonts.label(true), Vector2(0, 62), "CARREGANDO LUTA", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 22, Color(GOLD, a))
	if arena_name != "":
		draw_string(Fonts.label(), Vector2(0, 84), arena_name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 16, Color(0.8, 0.78, 0.9, 0.8 * a))
	for i in 2:
		var left := i == 0
		var pw := 330.0
		var ph := 380.0
		var slide := (1.0 - clampf(tt * 2.5, 0.0, 1.0))
		var px := (110.0 - slide * 300.0) if left else (1280.0 - 110.0 - pw + slide * 300.0)
		var r := Rect2(px, 140.0, pw, ph)
		draw_rect(Rect2(r.position - Vector2(6, 6), r.size + Vector2(12, 12)), Color(0.02, 0.01, 0.05, 0.95 * a))
		if portraits[i] != null:
			var ts: Vector2 = (portraits[i] as Texture2D).get_size()
			var sc := maxf(r.size.x / ts.x, r.size.y / ts.y)
			var src := Rect2((ts - r.size / sc) * 0.5, r.size / sc)
			draw_texture_rect_region(portraits[i], r, src, Color(1, 1, 1, a))
		draw_rect(r, Color(GOLD, a), false, 3.0)
		draw_rect(Rect2(r.position + Vector2(0, ph - 90.0), Vector2(pw, 90.0)), Color(0, 0, 0, 0.55 * a))
		var info: Dictionary = roster.get(ids[i], {})
		var al := HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT
		draw_string(Fonts.title(800), Vector2(px + 14.0, 140.0 + ph - 38.0), String(info.get("name", ids[i])).to_upper(), al, pw - 28.0, 38, Color(1, 0.96, 0.85, a))
		draw_string(Fonts.label(true), Vector2(px + 14.0, 140.0 + ph - 12.0), String(info.get("tag", "")), al, pw - 28.0, 16, Color(GOLD, a))
	# VS pulsante
	var pulse := 1.0 + 0.05 * sin(tt * 4.0)
	draw_string_outline(Fonts.title(900), Vector2(0, 372), "VS", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, int(96 * pulse), 10, Color(0.03, 0.02, 0.06, a))
	draw_string(Fonts.title(900), Vector2(0, 372), "VS", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, int(96 * pulse), Color(1.0, 0.88, 0.5, a))
	# barra
	var bx := 340.0
	var bw := 600.0
	draw_rect(Rect2(bx - 3, 598, bw + 6, 20), Color(0.08, 0.06, 0.12, a))
	draw_rect(Rect2(bx, 601, bw * progress, 14), Color(GOLD, a))
	draw_rect(Rect2(bx, 601, bw * progress, 5), Color(1, 1, 1, 0.22 * a))
	draw_rect(Rect2(bx - 3, 598, bw + 6, 20), Color(GOLD, a), false, 2.0)
	draw_string(Fonts.label(true), Vector2(bx, 590), stage.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, bw, 16, Color(0.85, 0.83, 0.95, a))
	draw_string(Fonts.label(true), Vector2(bx, 590), "%d%%" % int(progress * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, bw, 16, Color(GOLD, a))
	if tip != "":
		draw_string(Fonts.title(500), Vector2(120, 660), "Dica: " + tip, HORIZONTAL_ALIGNMENT_CENTER, 1040.0, 20, Color(0.92, 0.9, 0.96, 0.9 * a))
