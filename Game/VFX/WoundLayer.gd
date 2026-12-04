extends Node3D
## Marcas de ferimento SÓ VISUAIS (cortes, arranhões, hematomas, sangue, sujeira) que aparecem onde o golpe acertou
## e vão se acumulando durante a luta. Não afetam a simulação. Resetam com clear() (nova partida = novas views).
## Cada marca é um quadro "billboard" (a câmera é lateral) preso ao osso da região atingida (BoneAttachment3D), então
## acompanha o corpo. Texturas procedurais pequenas, geradas uma vez.
const MAX_MARKS := 18
static var _tex := {}
var cm
var marks: Array = []   # {node, kind}
var _attach := {}
var height := 1.8


func setup(char_model) -> void:
	cm = char_model


static func _make(kind: String) -> ImageTexture:
	if _tex.has(kind):
		return _tex[kind]
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	match kind:
		"cut":   # corte fino curvo, vermelho com borda escura
			for i in 120:
				var t := float(i) / 119.0
				var x := 6.0 + t * 52.0
				var y := 32.0 + sin(t * 3.0) * 7.0 + (t - 0.5) * 14.0
				_dot(img, x, y, 1.8, Color(0.55, 0.02, 0.05, 1.0))
				_dot(img, x, y, 1.0, Color(0.85, 0.08, 0.10, 1.0))
		"scratch":
			for k in 3:
				for i in 80:
					var t := float(i) / 79.0
					_dot(img, 8.0 + t * 48.0, 18.0 + k * 11.0 + t * 8.0 + sin(t * 5.0 + k) * 1.5, 0.9, Color(0.85, 0.35, 0.3, 0.9))
		"bruise":
			for y in n:
				for x in n:
					var d := Vector2(x - 32.0, y - 32.0).length() / 28.0
					var nz := rng.randf() * 0.25
					var a := clampf(1.0 - d - nz * d, 0.0, 1.0)
					img.set_pixel(x, y, Color(0.38, 0.12, 0.30, a * 0.62))
		"blood":
			for i in 34:
				var ang := rng.randf() * TAU
				var r := rng.randf() * 22.0
				_dot(img, 32.0 + cos(ang) * r, 32.0 + sin(ang) * r, 1.5 + rng.randf() * 4.0 * (1.0 - r / 26.0), Color(0.55, 0.03, 0.06, 0.8))
			for i in 7:   # escorrido
				var x := 24.0 + rng.randf() * 16.0
				for yy in int(rng.randf() * 18.0):
					_dot(img, x, 32.0 + yy, 1.3, Color(0.5, 0.02, 0.05, 0.85))
		"dirt":
			for y in n:
				for x in n:
					var d := Vector2(x - 32.0, y - 32.0).length() / 30.0
					var a := clampf(1.0 - d, 0.0, 1.0) * (0.4 + rng.randf() * 0.5)
					img.set_pixel(x, y, Color(0.22, 0.16, 0.10, a * 0.7))
	var t := ImageTexture.create_from_image(img)
	_tex[kind] = t
	return t


static func _dot(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	for y in range(int(cy - r - 1), int(cy + r + 2)):
		for x in range(int(cx - r - 1), int(cx + r + 2)):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			if Vector2(x - cx, y - cy).length() <= r:
				var old := img.get_pixel(x, y)
				if col.a >= old.a:
					img.set_pixel(x, y, col)


func _bone_node(bname: String) -> BoneAttachment3D:
	if _attach.has(bname):
		return _attach[bname]
	var sk: Skeleton3D = cm.skeleton
	if sk == null or sk.find_bone(bname) < 0:
		return null
	var ba := BoneAttachment3D.new()
	ba.bone_name = bname
	sk.add_child(ba)
	_attach[bname] = ba
	return ba


## frac = altura relativa do golpe (0 pés .. 1 cabeça); side = lado de impacto (+1/-1 em z, só variação visual)
func hit(frac: float, damage: int, heavy: bool, low_hp: bool, move: String) -> void:
	if cm == null or cm.skeleton == null:
		return
	var bname := "Chest"
	if frac > 0.82:
		bname = "Head"
	elif frac > 0.56:
		bname = "Chest"
	elif frac > 0.40:
		bname = "Spine"
	elif frac > 0.24:
		bname = "Hips"
	else:
		bname = "LeftUpperLeg" if randf() < 0.5 else "RightUpperLeg"
	var kinds: Array = ["scratch"]
	if damage >= 90 or heavy:
		kinds = ["bruise", "cut", "blood"]
	elif damage >= 45:
		kinds = ["cut", "bruise", "scratch"]
	if low_hp:
		kinds.append("blood")
	if frac < 0.24:
		kinds = ["bruise", "dirt"]
	var kind: String = kinds[randi() % kinds.size()]
	_add(bname, kind, clampf(0.06 + float(damage) / 900.0, 0.07, 0.16))
	if heavy and kind != "bruise":
		_add(bname, "bruise", 0.15)


func _add(bname: String, kind: String, size: float) -> void:
	var ba := _bone_node(bname)
	if ba == null:
		return
	var sk: Skeleton3D = cm.skeleton
	var bi := sk.find_bone(bname)
	# ponto no meio do osso (em direção ao primeiro filho), espalhado um pouco
	var off := Vector3.ZERO
	for i in sk.get_bone_count():
		if sk.get_bone_parent(i) == bi and not sk.get_bone_name(i).begins_with("Cape") and not sk.get_bone_name(i).begins_with("Garm"):
			off = sk.get_bone_rest(i).origin * 0.45
			break
	var inv_scale := 1.0
	off += Vector3(randf_range(-0.05, 0.05), randf_range(-0.04, 0.04), randf_range(-0.04, 0.04)) * inv_scale
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size) * (1.0 / maxf(cm.scale.x, 0.5))
	mi.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = _make(kind)
	mat.no_depth_test = true
	mat.render_priority = 3
	mi.material_override = mat
	mi.position = off
	mi.rotation.z = randf() * TAU if kind != "cut" else randf_range(-0.8, 0.8)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ba.add_child(mi)
	marks.append({"node": mi, "kind": kind})
	while marks.size() > MAX_MARKS:
		var old = marks.pop_front()
		if is_instance_valid(old["node"]):
			old["node"].queue_free()


func clear() -> void:
	for m in marks:
		if is_instance_valid(m["node"]):
			m["node"].queue_free()
	marks.clear()
