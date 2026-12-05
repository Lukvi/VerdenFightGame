extends RefCounted
## Fundo 2D procedural do menu (sem personagens): lua-eclipse com anel rúnico e o emblema da categoria gravado nela,
## três camadas de torres góticas em paralaxe, lago negro que reflete tudo, névoa carmesim, penas e cinzas caindo.
## Uso: MenuBackdrop.draw(ui, tt, accent, icon, change_k, ctr, scale)  (change_k: 0..1, 1 = acabou de trocar de categoria)
const MenuIcons = preload("res://Game/UI/MenuIcons.gd")
const FULLR := Rect2(-4000, -4000, 9280, 8720)
const HORIZON := 560.0


static func _h(i: float) -> float:
	return absf(fmod(sin(i * 12.9898 + 78.233) * 43758.5453, 1.0))


static func _poly(c: Control, pts: Array, col: Color, y0: float, flip: float) -> void:
	var v := PackedVector2Array()
	for p in pts:
		v.append(Vector2(p.x, y0 + (p.y - y0) * flip))
	c.draw_colored_polygon(v, col)


## Uma camada de torres. flip = -1 desenha o reflexo no lago.
static func _skyline(c: Control, tt: float, layer: int, col: Color, flip: float, acc: Color) -> void:
	var seed := float(layer) * 101.0 + 7.0
	var x := -160.0 + sin(tt * 0.05 + layer) * (8.0 + 6.0 * layer)
	var i := 0
	while x < 1460.0:
		var r1 := _h(seed + i * 1.7)
		var r2 := _h(seed + i * 2.9 + 3.0)
		var r3 := _h(seed + i * 4.3 + 5.0)
		var w := 36.0 + r1 * 54.0 + layer * 6.0
		var hh: float = [70.0 + r2 * 90.0, 55.0 + r2 * 80.0, 28.0 + r2 * 56.0][layer]
		var top := HORIZON - hh
		_poly(c, [Vector2(x, HORIZON), Vector2(x, top), Vector2(x + w, top), Vector2(x + w, HORIZON)], col, HORIZON, flip)
		if r3 < 0.55:   # telhado pontudo + agulha
			var ap := top - w * (0.7 + r1 * 0.6)
			_poly(c, [Vector2(x - 4, top), Vector2(x + w * 0.5, ap), Vector2(x + w + 4, top)], col, HORIZON, flip)
			_poly(c, [Vector2(x + w * 0.5 - 1.5, ap), Vector2(x + w * 0.5, ap - 26.0 - r2 * 22.0), Vector2(x + w * 0.5 + 1.5, ap)], col, HORIZON, flip)
		elif r3 < 0.8:   # ameias
			var n := int(w / 12.0)
			for k in n:
				if k % 2 == 0:
					_poly(c, [Vector2(x + k * 12.0, top), Vector2(x + k * 12.0, top - 9.0), Vector2(x + k * 12.0 + 10.0, top - 9.0), Vector2(x + k * 12.0 + 10.0, top)], col, HORIZON, flip)
		else:   # contraforte inclinado
			_poly(c, [Vector2(x, top), Vector2(x + w * 0.5, top - 34.0 - r2 * 30.0), Vector2(x + w, top + 18.0)], col, HORIZON, flip)
		# janelas acesas (poucas, piscando devagar) nas camadas próximas
		if layer >= 1 and r1 > 0.55 and flip > 0.0:
			var wy := top + 22.0 + r2 * 40.0
			var fl := 0.55 + 0.45 * sin(tt * (0.9 + r3) + i)
			var wc := Color(1.0, 0.62, 0.28, 0.55 * fl).lerp(Color(acc, 0.55 * fl), 0.25)
			c.draw_rect(Rect2(x + w * 0.5 - 3.0, wy, 6.0, 11.0), wc)
			c.draw_circle(Vector2(x + w * 0.5, wy + 5.0), 10.0, Color(wc.r, wc.g, wc.b, 0.05 * fl))
		x += w + 6.0 + _h(seed + i * 5.1) * 36.0
		i += 1


static func _mist(c: Control, tt: float, y: float, acc: Color, a: float, spd: float, seed: float) -> void:
	var tint := Color(0.46, 0.10, 0.20).lerp(acc, 0.22)
	for i in 14:
		var bx := fmod(_h(seed + i) * 1500.0 + tt * spd * (0.6 + _h(seed + i + 9.0)), 1560.0) - 140.0
		var by := y + sin(tt * 0.2 + i * 1.3) * 10.0 + (_h(seed + i + 4.0) - 0.5) * 36.0
		var rr := 110.0 + _h(seed + i + 2.0) * 130.0
		for k in 4:
			c.draw_circle(Vector2(bx, by), rr * (1.0 - k * 0.22), Color(tint.r, tint.g, tint.b, a * 0.35))


static func _ring(c: Control, tt: float, ctr: Vector2, sc: float, acc: Color, kick: float) -> void:
	var a := 0.55
	var col := Color(acc.r, acc.g, acc.b, a)
	for r in [196.0, 236.0, 300.0]:
		c.draw_arc(ctr, r * sc, 0.0, TAU, 96, Color(col, 0.22), 1.0, true)
	# arcos com folgas, girando em sentidos opostos
	for i in 6:
		var a0 := tt * 0.08 + i * TAU / 6.0
		c.draw_arc(ctr, 216.0 * sc, a0, a0 + 0.62, 24, Color(col, 0.75), 2.0 + kick * 2.0, true)
	for i in 4:
		var a0 := -tt * 0.05 + i * TAU / 4.0
		c.draw_arc(ctr, 268.0 * sc, a0, a0 + 0.9, 32, Color(col, 0.5), 1.5, true)
	# régua de marcas (como um relógio rúnico)
	for i in 72:
		var ang := tt * 0.02 + i * TAU / 72.0
		var big := i % 6 == 0
		var r0 := 300.0 * sc
		var r1 := r0 + (14.0 if big else 6.0) * sc
		c.draw_line(ctr + Vector2(cos(ang), sin(ang)) * r0, ctr + Vector2(cos(ang), sin(ang)) * r1, Color(col, 0.6 if big else 0.28), 1.5 if big else 1.0)
	# glifos: pequenos traços e losangos nos pontos cardeais
	for i in 12:
		var ang := -tt * 0.03 + i * TAU / 12.0
		var p := ctr + Vector2(cos(ang), sin(ang)) * 252.0 * sc
		var d := Vector2(cos(ang), sin(ang))
		var n := Vector2(-d.y, d.x)
		if i % 3 == 0:
			c.draw_colored_polygon(PackedVector2Array([p + d * 7.0, p + n * 5.0, p - d * 7.0, p - n * 5.0]), Color(col, 0.9))
		else:
			var l := 5.0 + _h(float(i) * 3.1) * 9.0
			c.draw_line(p - d * l * 0.5, p + d * l * 0.5, Color(col, 0.55), 2.0)
			c.draw_line(p - n * 4.0, p + n * 4.0, Color(col, 0.35), 1.0)


static func _feather(c: Control, p: Vector2, ang: float, s: float, col: Color) -> void:
	var d := Vector2(cos(ang), sin(ang))
	var n := Vector2(-d.y, d.x)
	c.draw_colored_polygon(PackedVector2Array([p - d * s, p - d * s * 0.2 + n * s * 0.32, p + d * s * 0.7 + n * s * 0.18, p + d * s, p + d * s * 0.7 - n * s * 0.18, p - d * s * 0.2 - n * s * 0.32]), col)
	c.draw_line(p - d * s, p + d * s, Color(col.r * 0.7, col.g * 0.7, col.b * 0.8, col.a), 1.0)


static func draw(c: Control, tt: float, acc: Color, icon: String, change_k: float, ctr := Vector2(930, 290), sc := 1.0, moon_dark := 0.0) -> void:
	# céu: do índigo profundo ao carmesim do horizonte
	var top := Color(0.015, 0.01, 0.04)
	var mid := Color(0.09, 0.04, 0.17)
	var hz := Color(0.30, 0.07, 0.16).lerp(acc * 0.6, 0.12)
	c.draw_polygon(PackedVector2Array([Vector2(-4000, -4000), Vector2(5280, -4000), Vector2(5280, 300), Vector2(-4000, 300)]), PackedColorArray([top, top, mid, mid]))
	c.draw_polygon(PackedVector2Array([Vector2(-4000, 300), Vector2(5280, 300), Vector2(5280, HORIZON), Vector2(-4000, HORIZON)]), PackedColorArray([mid, mid, hz, hz]))
	# estrelas discretas
	for i in 70:
		var sx := _h(i * 2.3) * 1280.0
		var sy := _h(i * 5.7 + 1.0) * 330.0
		var tw := 0.35 + 0.65 * (0.5 + 0.5 * sin(tt * (0.6 + _h(i * 1.1)) + i))
		c.draw_circle(Vector2(sx, sy), 0.8 + _h(i * 9.1) * 0.9, Color(0.9, 0.88, 1.0, 0.45 * tw))
	# halo e lua
	var kick := clampf(change_k, 0.0, 1.0)
	for i in 10:
		c.draw_circle(ctr, (150.0 + i * 34.0 + kick * 20.0) * sc, Color(acc.r * 0.7 + 0.3, acc.g * 0.5 + 0.2, acc.b * 0.7 + 0.3, 0.028 * (1.0 - i / 12.0)))
	# feixes de luz da lua para o chão
	for i in 4:
		var sw := 0.03 + 0.02 * sin(tt * 0.5 + i * 1.7)
		var dx := -520.0 + i * 260.0
		c.draw_colored_polygon(PackedVector2Array([ctr + Vector2(-30, 0), ctr + Vector2(30, 0), Vector2(ctr.x + dx + 120.0, HORIZON), Vector2(ctr.x + dx - 120.0, HORIZON)]), Color(0.9, 0.85, 1.0, sw))
	var moon := Color(0.93, 0.90, 0.97).lerp(acc, 0.18).lerp(Color(0.30, 0.07, 0.14), moon_dark)
	c.draw_circle(ctr, 150.0 * sc, moon)
	c.draw_circle(ctr + Vector2(-38, -30) * sc, 34.0 * sc, Color(0.78, 0.74, 0.86, 0.45))
	c.draw_circle(ctr + Vector2(46, 30) * sc, 22.0 * sc, Color(0.78, 0.74, 0.86, 0.4))
	c.draw_circle(ctr + Vector2(8, 62) * sc, 14.0 * sc, Color(0.78, 0.74, 0.86, 0.35))
	c.draw_arc(ctr, 150.0 * sc, 0.0, TAU, 80, Color(1, 1, 1, 0.5), 2.0, true)
	# emblema da categoria gravado na lua
	if icon != "":
		MenuIcons.draw(c, icon, ctr, 170.0 * sc, Color(0.10, 0.04, 0.16, 0.55 + 0.2 * kick), 4.0 * sc)
	_ring(c, tt, ctr, sc, acc, kick)
	# camadas de cidade em ruínas + névoa entre elas
	_skyline(c, tt, 0, Color(0.17, 0.08, 0.25), 1.0, acc)
	_mist(c, tt, 500.0, acc, 0.10, 6.0, 3.0)
	_skyline(c, tt, 1, Color(0.09, 0.04, 0.15), 1.0, acc)
	_mist(c, tt, 535.0, acc, 0.13, 10.0, 11.0)
	_skyline(c, tt, 2, Color(0.035, 0.018, 0.06), 1.0, acc)
	# lago negro: reflexo apagado + marolas + brilho da lua
	c.draw_rect(Rect2(-4000, HORIZON, 9280, 400), Color(0.02, 0.012, 0.04))
	_skyline(c, tt, 0, Color(0.17, 0.08, 0.25, 0.30), -1.0, acc)
	_skyline(c, tt, 2, Color(0.035, 0.018, 0.06, 0.35), -1.0, acc)
	for i in 26:
		var ry := HORIZON + 6.0 + pow(float(i) / 26.0, 1.6) * 150.0
		var rx := _h(i * 4.1) * 1280.0 + sin(tt * 0.6 + i) * 24.0
		var rw := 40.0 + _h(i * 1.9) * 160.0
		c.draw_line(Vector2(rx, ry), Vector2(rx + rw, ry), Color(0.7, 0.6, 0.95, 0.07 * (1.0 - float(i) / 30.0)), 1.0)
	for i in 10:   # coluna de luz da lua na água
		var wy := HORIZON + 8.0 + i * 15.0
		var ww := (60.0 - i * 3.0) * sc * (0.8 + 0.2 * sin(tt * 1.3 + i))
		c.draw_rect(Rect2(ctr.x - ww * 0.5, wy, ww, 3.0), Color(0.9, 0.85, 1.0, 0.16 * (1.0 - i / 12.0)))
	c.draw_polygon(PackedVector2Array([Vector2(-4000, HORIZON), Vector2(5280, HORIZON), Vector2(5280, 800), Vector2(-4000, 800)]), PackedColorArray([Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0), Color(0.01, 0.005, 0.02, 0.92), Color(0.01, 0.005, 0.02, 0.92)]))
	_mist(c, tt, 575.0, acc, 0.07, 14.0, 21.0)
	# linha do horizonte com brilho carmesim
	c.draw_rect(Rect2(-4000, HORIZON - 1.0, 9280, 2.0), Color(0.8, 0.2, 0.25, 0.28))
	# cinzas e penas caindo
	for i in 70:
		var ax := fmod(_h(i * 3.3) * 1500.0 - tt * (4.0 + _h(i) * 10.0) + 1500.0 * 4.0, 1500.0) - 100.0
		var ay := fmod(_h(i * 7.7) * 800.0 + tt * (10.0 + _h(i * 2.0) * 22.0), 800.0) - 40.0
		c.draw_circle(Vector2(ax, ay), 0.9 + _h(i * 1.3) * 1.3, Color(0.95, 0.9, 1.0, 0.16 + 0.14 * _h(i * 4.4)))
	for i in 16:
		var fx := fmod(_h(i * 6.1) * 1500.0 - tt * (7.0 + _h(i * 2.2) * 8.0) + 1500.0 * 4.0, 1500.0) - 100.0 + sin(tt * 0.8 + i) * 28.0
		var fy := fmod(_h(i * 8.3) * 800.0 + tt * (13.0 + _h(i * 3.3) * 14.0), 800.0) - 50.0
		_feather(c, Vector2(fx, fy), sin(tt * 0.9 + i * 1.7) * 1.1 + 0.4, 6.0 + _h(i * 5.5) * 8.0, Color(0.96, 0.94, 1.0, 0.55 * (0.5 + 0.5 * _h(i * 1.7))))
	# onda de acento ao trocar de categoria: faixa diagonal varrendo + anel que cresce
	if kick > 0.0:
		var sx := lerpf(1500.0, -300.0, 1.0 - kick)
		c.draw_colored_polygon(PackedVector2Array([Vector2(sx, -40), Vector2(sx + 150.0, -40), Vector2(sx - 130.0, 760), Vector2(sx - 280.0, 760)]), Color(acc.r, acc.g, acc.b, 0.20 * kick))
		c.draw_arc(ctr, (180.0 + (1.0 - kick) * 260.0) * sc, 0.0, TAU, 96, Color(1, 1, 1, 0.35 * kick), 2.0, true)
