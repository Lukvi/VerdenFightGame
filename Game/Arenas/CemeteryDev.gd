extends Node2D
## Arena provisória "Cemitério da Catedral" (inspirada na referência enviada pelo projeto).
## Camadas com parallax desenhadas por código. Será substituída por arte final em camadas
## (ver Documentation/Arena-Art-Spec.md): o contrato é manter 4 camadas + chão.

const PPM := 190.0
const GROUND_Y := 600.0
const HALF := 2300.0

var layer := 0
var factor := 1.0
var cam_x := 0.0


func _process(_d: float) -> void:
	position.x = cam_x * (1.0 - factor)


func _draw() -> void:
	match layer:
		0: _sky()
		1: _cathedral()
		2: _graves()
		3: _ground()


func _sky() -> void:
	var top := Color(0.13, 0.09, 0.2)
	var mid := Color(0.55, 0.28, 0.35)
	var low := Color(0.95, 0.55, 0.4)
	var steps := 24
	for i in steps:
		var t := float(i) / float(steps - 1)
		var c := top.lerp(mid, minf(t * 1.6, 1.0)) if t < 0.62 else mid.lerp(low, (t - 0.62) / 0.38)
		draw_rect(Rect2(-HALF, -200.0 + t * 880.0, HALF * 2.0, 880.0 / steps + 2.0), c)
	for i in 60:
		var r := RandomNumberGenerator.new()
		r.seed = i * 977
		draw_circle(Vector2(r.randf_range(-HALF, HALF), r.randf_range(-100.0, 260.0)), r.randf_range(0.8, 1.8), Color(1, 1, 1, 0.5))
	for i in 5:
		draw_rect(Rect2(-HALF + i * 900.0 - 200.0, 120.0 + (i % 2) * 70.0, 700.0, 26.0), Color(0.3, 0.14, 0.25, 0.55))


func _tower(x: float, w: float, h: float, spire: float, col: Color) -> void:
	var base := GROUND_Y - 60.0
	draw_rect(Rect2(x - w * 0.5, base - h, w, h), col)
	draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.55, base - h), Vector2(x, base - h - spire), Vector2(x + w * 0.55, base - h)]), col)


func _cathedral() -> void:
	var col := Color(0.12, 0.09, 0.16)
	var glow := Color(1.0, 0.8, 0.5)
	draw_rect(Rect2(-500, 230, 1700, 310), col)
	_tower(-380, 90, 360, 160, col)
	_tower(-160, 110, 470, 230, col)
	_tower(60, 140, 560, 280, col)
	_tower(300, 100, 430, 210, col)
	_tower(520, 90, 340, 150, col)
	_tower(800, 120, 400, 190, col)
	_tower(1080, 90, 300, 130, col)
	draw_circle(Vector2(60, 300), 42.0, glow.darkened(0.15))
	draw_circle(Vector2(60, 300), 30.0, col)
	for i in 5:
		draw_line(Vector2(60, 300), Vector2(60, 300) + Vector2.from_angle(i * PI / 5.0) * 42.0, glow.darkened(0.15), 3.0)
		draw_line(Vector2(60, 300), Vector2(60, 300) - Vector2.from_angle(i * PI / 5.0) * 42.0, glow.darkened(0.15), 3.0)
	for x in [-380, -160, 300, 520, 800]:
		draw_rect(Rect2(x - 7, 330, 14, 40), glow.darkened(0.2))
	draw_rect(Rect2(-HALF, 540, HALF * 2.0, 100), Color(0.1, 0.07, 0.12, 0.9))


func _graves() -> void:
	var col := Color(0.09, 0.07, 0.11)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 22:
		var x := -HALF + i * 215.0 + rng.randf_range(-40.0, 40.0)
		var h := rng.randf_range(70.0, 140.0)
		if i % 3 == 0:
			draw_rect(Rect2(x - 6, GROUND_Y - h - 20.0, 12, h), col)
			draw_rect(Rect2(x - 28, GROUND_Y - h + 10.0, 56, 12), col)
		else:
			draw_rect(Rect2(x - 30, GROUND_Y - h * 0.8, 60, h * 0.8), col)
			draw_circle(Vector2(x, GROUND_Y - h * 0.8), 30.0, col)
	# estátua de anjo
	var ax := -520.0
	draw_rect(Rect2(ax - 40, GROUND_Y - 120.0, 80, 120), col)
	draw_rect(Rect2(ax - 24, GROUND_Y - 330.0, 48, 210), col)
	draw_circle(Vector2(ax, GROUND_Y - 350.0), 24.0, col)
	draw_colored_polygon(PackedVector2Array([Vector2(ax - 20, GROUND_Y - 300.0), Vector2(ax - 130, GROUND_Y - 400.0), Vector2(ax - 90, GROUND_Y - 230.0)]), col)
	draw_colored_polygon(PackedVector2Array([Vector2(ax + 20, GROUND_Y - 300.0), Vector2(ax + 130, GROUND_Y - 400.0), Vector2(ax + 90, GROUND_Y - 230.0)]), col)
	# grade de ferro
	for i in 60:
		draw_line(Vector2(-HALF + i * 80.0, GROUND_Y - 90.0), Vector2(-HALF + i * 80.0, GROUND_Y), col, 4.0)
	draw_line(Vector2(-HALF, GROUND_Y - 70.0), Vector2(HALF, GROUND_Y - 70.0), col, 4.0)


func _ground() -> void:
	draw_rect(Rect2(-HALF, GROUND_Y, HALF * 2.0, 300), Color(0.2, 0.17, 0.2))
	draw_rect(Rect2(-HALF, GROUND_Y, HALF * 2.0, 10), Color(0.4, 0.3, 0.32))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 40:
		var x := -HALF + i * 120.0
		draw_line(Vector2(x, GROUND_Y + 10.0), Vector2(x - 40.0, GROUND_Y + 300.0), Color(0.12, 0.1, 0.13), 2.0)
	for j in 4:
		draw_line(Vector2(-HALF, GROUND_Y + 40.0 + j * 55.0), Vector2(HALF, GROUND_Y + 40.0 + j * 55.0), Color(0.12, 0.1, 0.13), 2.0)
	for i in 70:
		draw_circle(Vector2(rng.randf_range(-HALF, HALF), GROUND_Y + rng.randf_range(4.0, 90.0)), rng.randf_range(2.0, 5.0), Color(0.6, 0.12, 0.15, 0.7))
