extends RefCounted
## Adaptação a qualquer proporção de janela. A UI é desenhada numa área de projeto 1280x720 CENTRALIZADA na janela
## (com stretch "canvas_items" + aspect "expand" a janela virtual nunca é menor que isso, então nada é cortado nem
## distorcido); fundos/faixas usam FULL/overfill para cobrir as sobras. A câmera 3D mantém o enquadramento horizontal.
const DESIGN := Vector2(1280, 720)
const FULL := Rect2(-4000, -4000, 9280, 8720)   ## preenche qualquer janela


static func offset(vp: Vector2) -> Vector2:
	return ((vp - DESIGN) * 0.5).floor()


## Mantém um Control de 1280x720 centralizado quando a janela muda de proporção.
static func attach(c: Control) -> void:
	c.size = DESIGN
	var f := func() -> void:
		if is_instance_valid(c) and c.is_inside_tree():
			c.position = offset(c.get_viewport_rect().size)
	if c.is_inside_tree():
		f.call()
		c.get_viewport().size_changed.connect(f)
	else:
		c.tree_entered.connect(func():
			f.call()
			c.get_viewport().size_changed.connect(f), CONNECT_ONE_SHOT)


## FOV vertical de projeto (válido em 16:9) -> FOV vertical que preserva a largura visível em telas mais estreitas.
## Em telas mais largas mantém o vertical (mostra mais cenário dos lados).
static func fit_fov(design_fov: float, vp: Vector2) -> float:
	var asp := vp.x / maxf(vp.y, 1.0)
	var base := 16.0 / 9.0
	if asp >= base:
		return design_fov
	var half := tan(deg_to_rad(design_fov) * 0.5) * base / asp
	return rad_to_deg(2.0 * atan(half))
