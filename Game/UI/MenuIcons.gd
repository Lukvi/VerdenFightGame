extends RefCounted
## Ícones vetoriais do menu (desenhados com primitivas; sem arquivos). Coordenadas em [-1,1] escaladas por `size`/2.
## Uso: MenuIcons.draw(control, "sword", centro, tamanho, cor [, espessura]).
const NAMES := ["sword", "swords", "tower", "book", "dummy", "eye", "frame", "gear", "door", "shield", "bolt", "arrow", "fist", "boot", "star", "crown", "skull", "flame", "wave", "play", "flag"]


static func _p(pts: Array, c: Vector2, h: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		out.append(c + Vector2(float(q[0]), float(q[1])) * h)
	return out


static func _line(cv: Control, a: Array, b: Array, c: Vector2, h: float, col: Color, w: float) -> void:
	cv.draw_line(c + Vector2(float(a[0]), float(a[1])) * h, c + Vector2(float(b[0]), float(b[1])) * h, col, w, true)


static func _sword(cv: Control, c: Vector2, h: float, col: Color, w: float, flip := 1.0, rot := 0.0) -> void:
	# lâmina da ponta (topo) ao punho (base), rotacionada em torno do centro
	var f := func(x: float, y: float) -> Vector2:
		return c + Vector2(x * flip, y).rotated(rot) * h
	cv.draw_line(f.call(0.0, -0.95), f.call(0.0, 0.35), col, w * 1.3, true)
	cv.draw_line(f.call(-0.32, 0.35), f.call(0.32, 0.35), col, w, true)
	cv.draw_line(f.call(0.0, 0.35), f.call(0.0, 0.8), col, w, true)
	cv.draw_circle(f.call(0.0, 0.88), w * 0.9, col)


static func draw(cv: Control, name: String, c: Vector2, size: float, col: Color, w := 2.0) -> void:
	var h := size * 0.5
	match name:
		"sword":
			_sword(cv, c, h, col, w, 1.0, 0.5)
		"swords":
			_sword(cv, c, h, col, w, 1.0, 0.75)
			_sword(cv, c, h, col, w, 1.0, -0.75)
		"tower":
			cv.draw_polyline(_p([[-0.5, 0.9], [-0.5, -0.35], [-0.7, -0.35], [-0.7, -0.9], [-0.35, -0.9], [-0.35, -0.65], [-0.12, -0.65], [-0.12, -0.9], [0.12, -0.9], [0.12, -0.65], [0.35, -0.65], [0.35, -0.9], [0.7, -0.9], [0.7, -0.35], [0.5, -0.35], [0.5, 0.9], [-0.5, 0.9]], c, h), col, w, true)
			cv.draw_arc(c + Vector2(0, 0.9) * h, 0.22 * h, PI, TAU, 12, col, w, true)
			cv.draw_line(c + Vector2(-0.22, 0.9) * h, c + Vector2(-0.22, 0.55) * h, col, w, true)
			cv.draw_line(c + Vector2(0.22, 0.9) * h, c + Vector2(0.22, 0.55) * h, col, w, true)
			cv.draw_line(c + Vector2(-0.2, 0.55) * h, c + Vector2(0.2, 0.55) * h, col, w, true)
			cv.draw_line(c + Vector2(0, -0.2) * h, c + Vector2(0, 0.1) * h, col, w * 1.4, true)
		"book":
			cv.draw_polyline(_p([[0, -0.6], [-0.85, -0.75], [-0.85, 0.6], [0, 0.78], [0.85, 0.6], [0.85, -0.75], [0, -0.6], [0, 0.78]], c, h), col, w, true)
			for k in 3:
				_line(cv, [-0.6, -0.35 + k * 0.28], [-0.2, -0.28 + k * 0.28], c, h, Color(col, col.a * 0.6), w * 0.7)
				_line(cv, [0.6, -0.35 + k * 0.28], [0.2, -0.28 + k * 0.28], c, h, Color(col, col.a * 0.6), w * 0.7)
		"dummy":
			cv.draw_arc(c + Vector2(0, -0.62) * h, 0.26 * h, 0, TAU, 16, col, w, true)
			_line(cv, [0, -0.36], [0, 0.45], c, h, col, w)
			_line(cv, [-0.6, -0.12], [0.6, -0.12], c, h, col, w)
			_line(cv, [0, 0.45], [-0.3, 0.9], c, h, col, w)
			_line(cv, [0, 0.45], [0.3, 0.9], c, h, col, w)
			_line(cv, [-0.55, 0.9], [0.55, 0.9], c, h, Color(col, col.a * 0.7), w)
		"eye":
			var up := PackedVector2Array()
			var dn := PackedVector2Array()
			for i in 13:
				var t := float(i) / 12.0
				var x := lerpf(-0.95, 0.95, t)
				var y := 0.5 * (1.0 - x * x / 0.9025)
				up.append(c + Vector2(x, -y) * h)
				dn.append(c + Vector2(x, y) * h)
			cv.draw_polyline(up, col, w, true)
			cv.draw_polyline(dn, col, w, true)
			cv.draw_arc(c, 0.28 * h, 0, TAU, 16, col, w, true)
			cv.draw_circle(c, 0.1 * h, col)
		"frame":
			cv.draw_rect(Rect2(c - Vector2(0.85, 0.7) * h, Vector2(1.7, 1.4) * h), col, false, w)
			cv.draw_rect(Rect2(c - Vector2(0.65, 0.5) * h, Vector2(1.3, 1.0) * h), Color(col, col.a * 0.5), false, w * 0.6)
			cv.draw_polyline(_p([[-0.55, 0.4], [-0.15, -0.1], [0.1, 0.2], [0.3, -0.05], [0.55, 0.4]], c, h), col, w, true)
			cv.draw_circle(c + Vector2(0.3, -0.3) * h, 0.1 * h, col)
		"gear":
			cv.draw_arc(c, 0.5 * h, 0, TAU, 20, col, w, true)
			cv.draw_arc(c, 0.2 * h, 0, TAU, 12, col, w, true)
			for i in 8:
				var a := TAU * float(i) / 8.0
				cv.draw_line(c + Vector2(cos(a), sin(a)) * 0.5 * h, c + Vector2(cos(a), sin(a)) * 0.85 * h, col, w * 1.8, true)
		"door":
			cv.draw_polyline(_p([[-0.2, -0.85], [-0.8, -0.85], [-0.8, 0.85], [-0.2, 0.85]], c, h), col, w, true)
			_line(cv, [-0.1, 0.0], [0.85, 0.0], c, h, col, w)
			cv.draw_polyline(_p([[0.5, -0.35], [0.85, 0.0], [0.5, 0.35]], c, h), col, w, true)
		"shield":
			cv.draw_polyline(_p([[0, -0.9], [0.75, -0.6], [0.7, 0.15], [0, 0.95], [-0.7, 0.15], [-0.75, -0.6], [0, -0.9]], c, h), col, w, true)
			_line(cv, [0, -0.7], [0, 0.75], c, h, Color(col, col.a * 0.6), w * 0.7)
		"bolt":
			cv.draw_polyline(_p([[0.2, -0.95], [-0.55, 0.12], [-0.05, 0.12], [-0.25, 0.95], [0.6, -0.2], [0.05, -0.2], [0.2, -0.95]], c, h), col, w, true)
		"arrow":
			_line(cv, [-0.9, 0.0], [0.85, 0.0], c, h, col, w)
			cv.draw_polyline(_p([[0.4, -0.45], [0.9, 0.0], [0.4, 0.45]], c, h), col, w, true)
			_line(cv, [-0.9, 0.0], [-0.65, -0.3], c, h, col, w)
			_line(cv, [-0.9, 0.0], [-0.65, 0.3], c, h, col, w)
		"fist":
			cv.draw_polyline(_p([[-0.5, -0.1], [-0.5, -0.6], [0.5, -0.6], [0.55, 0.1], [0.4, 0.7], [-0.4, 0.7], [-0.5, -0.1]], c, h), col, w, true)
			for k in 3:
				_line(cv, [-0.17 + k * 0.33, -0.6], [-0.17 + k * 0.33, -0.1], c, h, Color(col, col.a * 0.7), w * 0.8)
		"boot":
			cv.draw_polyline(_p([[-0.4, -0.9], [0.1, -0.9], [0.1, 0.1], [0.85, 0.45], [0.85, 0.85], [-0.4, 0.85], [-0.4, -0.9]], c, h), col, w, true)
			_line(cv, [-0.4, 0.55], [0.85, 0.55], c, h, Color(col, col.a * 0.6), w * 0.7)
		"star":
			var pts := PackedVector2Array()
			for i in 11:
				var r := 0.95 if i % 2 == 0 else 0.42
				var a := -PI * 0.5 + TAU * float(i) / 10.0
				pts.append(c + Vector2(cos(a), sin(a)) * r * h)
			cv.draw_polyline(pts, col, w, true)
		"crown":
			cv.draw_polyline(_p([[-0.85, 0.6], [-0.85, -0.45], [-0.4, 0.0], [0, -0.7], [0.4, 0.0], [0.85, -0.45], [0.85, 0.6], [-0.85, 0.6]], c, h), col, w, true)
			_line(cv, [-0.85, 0.85], [0.85, 0.85], c, h, col, w)
		"skull":
			cv.draw_arc(c + Vector2(0, -0.15) * h, 0.7 * h, PI, TAU, 14, col, w, true)
			cv.draw_polyline(_p([[-0.7, -0.15], [-0.55, 0.45], [-0.3, 0.45], [-0.3, 0.8], [0.3, 0.8], [0.3, 0.45], [0.55, 0.45], [0.7, -0.15]], c, h), col, w, true)
			cv.draw_circle(c + Vector2(-0.28, -0.1) * h, 0.14 * h, col)
			cv.draw_circle(c + Vector2(0.28, -0.1) * h, 0.14 * h, col)
		"flame":
			cv.draw_polyline(_p([[0, -0.95], [0.4, -0.3], [0.65, 0.2], [0.45, 0.75], [0, 0.95], [-0.45, 0.75], [-0.65, 0.2], [-0.3, -0.2], [-0.15, -0.55], [0, -0.95]], c, h), col, w, true)
			cv.draw_arc(c + Vector2(0, 0.45) * h, 0.25 * h, PI, TAU, 8, Color(col, col.a * 0.7), w * 0.8, true)
		"wave":
			for k in 3:
				var pts2 := PackedVector2Array()
				for i in 13:
					var t := float(i) / 12.0
					pts2.append(c + Vector2(lerpf(-0.9, 0.9, t), -0.5 + k * 0.5 + sin(t * TAU) * 0.18) * h)
				cv.draw_polyline(pts2, Color(col, col.a * (1.0 - k * 0.22)), w, true)
		"play":
			cv.draw_polyline(_p([[-0.45, -0.7], [0.75, 0.0], [-0.45, 0.7], [-0.45, -0.7]], c, h), col, w, true)
		"flag":
			_line(cv, [-0.6, -0.9], [-0.6, 0.9], c, h, col, w)
			cv.draw_polyline(_p([[-0.6, -0.8], [0.8, -0.55], [-0.6, -0.1]], c, h), col, w, true)
		_:
			cv.draw_circle(c, h * 0.5, col)


## Medalhão: círculo escuro com aro dourado e o ícone dentro. k = foco 0..1.
static func medal(cv: Control, name: String, c: Vector2, r: float, k: float, accent: Color, a := 1.0) -> void:
	cv.draw_circle(c, r + 3.0, Color(0, 0, 0, 0.35 * a))
	cv.draw_circle(c, r, Color(0.06 + 0.10 * k, 0.04 + 0.03 * k, 0.09 + 0.05 * k, 0.92 * a))
	cv.draw_arc(c, r, 0, TAU, 32, Color(accent, (0.55 + 0.45 * k) * a), 1.5 + k, true)
	if k > 0.02:
		cv.draw_arc(c, r + 4.0, 0, TAU, 32, Color(accent, 0.25 * k * a), 1.0, true)
	draw(cv, name, c, r * 1.15, Color(1.0, 0.93, 0.72, (0.7 + 0.3 * k) * a) if k > 0.5 else Color(0.82, 0.76, 0.66, 0.85 * a), 1.8)
