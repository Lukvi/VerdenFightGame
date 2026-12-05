extends Control
## Título FATALITY / BRUTALITY ao iniciar a finalização. Fica fora do HUD (que escurece durante cinemáticas). Só apresentação.
const UiFit = preload("res://Game/UI/UiFit.gd")
const Fonts = preload("res://Game/UI/Fonts.gd")
var fin_title := ""
var fin_title_t := 0   ## quadros restantes (150 = início)


func _ready() -> void:
	UiFit.attach(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	if fin_title != "":
		var el := 150 - fin_title_t   # quadros desde o início
		var k := clampf(float(el) / 12.0, 0.0, 1.0)
		var a := clampf(float(fin_title_t) / 30.0, 0.0, 1.0)
		var sz := int(lerpf(220.0, 132.0, 1.0 - pow(1.0 - k, 3.0)))
		var jit := Vector2(sin(float(el) * 2.7), cos(float(el) * 3.3)) * 3.0 * (1.0 - k)
		var sp := "\u200A".join(PackedStringArray(fin_title.split("")))
		var tp := Vector2(0, size.y * 0.40) + jit
		draw_rect(Rect2(0, tp.y - float(sz) * 0.82, size.x, float(sz) * 1.0), Color(0.02, 0.0, 0.03, 0.8 * a * k))
		draw_string_outline(Fonts.title(900), tp, sp, HORIZONTAL_ALIGNMENT_CENTER, size.x, sz, 18, Color(0.25, 0.0, 0.02, 1.0 * a))
		draw_string(Fonts.title(900), tp, sp, HORIZONTAL_ALIGNMENT_CENTER, size.x, sz, Color(1.0, 0.28, 0.2, a))
