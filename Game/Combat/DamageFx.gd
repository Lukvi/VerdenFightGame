extends RefCounted
## Dano visual progressivo: abaixo de 70% de vida o corpo ganha manchas, arranhões e sujeira (material_overlay com shader).
## Só apresentação: lê a vida, não altera a sim. Nível em degraus de 1/16 para não reatribuir material a cada quadro.
const SHADER := preload("res://Game/Shaders/damage_overlay.gdshader")
const START := 0.70


static func level_for(frac: float) -> float:
	return clampf((START - frac) / START, 0.0, 1.0)


static func _meshes(root: Node, out: Array) -> void:
	for c in root.get_children():
		if c is MeshInstance3D:
			out.append(c)
		_meshes(c, out)


## view: nó do lutador. frac: hp/max_hp. Retorna o nível aplicado.
static func update(view: Node, frac: float) -> float:
	var lv := roundf(level_for(frac) * 16.0) / 16.0
	if view.has_meta("dmg_level") and is_equal_approx(float(view.get_meta("dmg_level")), lv):
		return lv
	view.set_meta("dmg_level", lv)
	if not view.has_meta("dmg_meshes"):
		var arr: Array = []
		_meshes(view, arr)
		view.set_meta("dmg_meshes", arr)
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		view.set_meta("dmg_mat", mat)
	var mat2: ShaderMaterial = view.get_meta("dmg_mat")
	mat2.set_shader_parameter("level", lv)
	for m in view.get_meta("dmg_meshes"):
		if is_instance_valid(m):
			m.material_overlay = mat2 if lv > 0.0 else null
	return lv
