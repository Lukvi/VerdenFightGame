extends Control
## Abertura do jogo: logo que acende, brasas, barra de progresso real (carregamento dos modelos e da arena) e frase de estado.
## O App alimenta `progress` (0..1) e `stage`; `closing` faz o fade de saída.
const UiFit = preload("res://Game/UI/UiFit.gd")
const Fonts = preload("res://Game/UI/Fonts.gd")
const MenuKit = preload("res://Game/UI/MenuKit.gd")
const GOLD := Color(0.86, 0.70, 0.36)
var progress := 0.0      ## valor exibido (suavizado)
var target := 0.0
var stage := "Acordando o Vestígio"
var tt := 0.0
var fade := 0.0          ## 0..1 saída
var closing := false
var done := false        ## fade concluído


func _ready() -> void:
	UiFit.attach(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_stage(text: String, p: float) -> void:
	stage = text
	target = clampf(p, 0.0, 1.0)


func _process(d: float) -> void:
	tt += d
	progress = move_toward(progress, target, d * 1.2)
	if closing and progress >= 0.995:
		fade = minf(1.0, fade + d * 2.2)
		if fade >= 1.0:
			done = true
			get_parent().queue_free()
	queue_redraw()


func _draw() -> void:
	var a := 1.0 - fade
	draw_rect(UiFit.FULL, Color(0.015, 0.01, 0.03, a))
	# clarão roxo atrás do logo, que respira
	var pulse := 0.8 + 0.2 * sin(tt * 1.6)
	for i in 9:
		var rr := 520.0 - i * 52.0
		draw_circle(Vector2(640, 300), rr, Color(0.28, 0.12, 0.42, 0.035 * pulse * a))
	MenuKit.embers(self, tt, Rect2(-200, 0, 1680, 720), 46, a, 7)
	# logo: surge de baixo com um brilho que cresce
	var k := MenuKit.ease_out(clampf(tt / 1.4, 0.0, 1.0))
	var lt: Texture2D = MenuKit.tex("res://Assets/UI/logo_verden.png")
	if lt != null:
		var w := 700.0 * (0.9 + 0.1 * k)
		var h := w * float(lt.get_height()) / float(lt.get_width())
		var r := Rect2(640.0 - w * 0.5, 285.0 - h * 0.5 + (1.0 - k) * 18.0, w, h)
		draw_texture_rect(lt, r, false, Color(1, 1, 1, k * a))
		var sw := fmod(maxf(tt - 1.2, 0.0) * 0.45, 2.4) - 0.7
		if tt > 1.2 and sw > 0.0 and sw < 1.0:
			draw_rect(Rect2(r.position.x + r.size.x * sw - 24.0, r.position.y + r.size.y * 0.3, 48.0, r.size.y * 0.35), Color(1.0, 0.9, 0.58, 0.06 * a * sin(sw * PI)))
	else:
		MenuKit.spaced(self, "VERDEN", Vector2(0, 300), 120, Color(1, 0.9, 0.6, k * a), 10.0, Fonts.title(900), 1280.0)
	# barra fina e elegante
	var bx := 390.0
	var bw := 500.0
	var by := 560.0
	var bk := clampf((tt - 0.6) / 0.8, 0.0, 1.0)
	draw_rect(Rect2(bx, by, bw, 3), Color(0.25, 0.2, 0.3, 0.8 * bk * a))
	draw_rect(Rect2(bx, by, bw * progress, 3), Color(GOLD, a * bk))
	var hx := bx + bw * progress
	draw_circle(Vector2(hx, by + 1.5), 5.0 + 1.5 * sin(tt * 6.0), Color(1.0, 0.9, 0.58, 0.9 * bk * a))
	draw_circle(Vector2(hx, by + 1.5), 14.0, Color(1.0, 0.8, 0.4, 0.12 * bk * a))
	draw_string(Fonts.label(true), Vector2(bx, by - 14), stage.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, bw - 60.0, 16, Color(0.86, 0.84, 0.94, 0.9 * bk * a))
	draw_string(Fonts.label(true), Vector2(bx, by - 14), "%d%%" % int(progress * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, bw, 16, Color(GOLD, bk * a))
