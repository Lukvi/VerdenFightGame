extends Node
## Ferimentos SÓ VISUAIS (corte, hematoma, arranhões, ralado, respingos) pintados na textura do próprio personagem (toon.gdshader:
## wound_apply). Ficam presos à pele e à roupa, acompanham o movimento e nunca caem no rosto. Não afetam a simulação.
## Ponto do corpo: escolhido entre os vértices do modelo (pose de repouso) na altura do golpe, no lado voltado para a câmera,
## preferindo o tronco/pernas (perto do eixo), e traduzido para a coordenada UV daquele vértice.
const MAX_MARKS := 12
const GROW_TIME := 0.18
var cm
var marks: Array = []     # {u, v, size, ang, kind, g, seed}
var mats: Array = []
var _verts: Array = []    # {mi, pos: PackedVector3Array, nrm: PackedVector3Array, uv: PackedVector2Array, col: PackedColorArray}
var _ymin := 0.0
var _ymax := 1.0
var _ready_mesh := false
var _dirty := false
var rng := RandomNumberGenerator.new()
var flash_k := 0.0


func setup(char_model) -> void:
	cm = char_model
	rng.seed = hash(str(char_model.get_instance_id()))
	mats.clear()
	for mi in cm.model.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("Outline_") or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m = mi.get_surface_override_material(s)
			if m == null:
				m = mi.mesh.surface_get_material(s)
			if m is ShaderMaterial and not mats.has(m):
				mats.append(m)


func _collect() -> void:
	_ready_mesh = true
	_verts.clear()
	_ymin = 1e9
	_ymax = -1e9
	for mi in cm.model.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("Outline_") or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(s)
			if arr.size() <= Mesh.ARRAY_TEX_UV or arr[Mesh.ARRAY_VERTEX] == null or arr[Mesh.ARRAY_TEX_UV] == null or arr[Mesh.ARRAY_NORMAL] == null:
				continue
			var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for p in pos:
				_ymin = minf(_ymin, p.y)
				_ymax = maxf(_ymax, p.y)
			var col = arr[Mesh.ARRAY_COLOR] if arr.size() > Mesh.ARRAY_COLOR else null
			_verts.append({"mi": mi, "pos": pos, "nrm": arr[Mesh.ARRAY_NORMAL], "uv": arr[Mesh.ARRAY_TEX_UV], "col": col})


## Escolhe (u, v) no corpo: altura relativa `frac` (0 pés .. 1 cabeça), lado voltado para a câmera. Vazio = nenhum ponto bom.
func _pick(frac: float, torso_bias: bool) -> Vector2:
	if not _ready_mesh:
		_collect()
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var best: Array = []
	var span := maxf(0.001, _ymax - _ymin)
	for e in _verts:
		var mi: MeshInstance3D = e["mi"]
		var to_cam: Vector3 = (mi.global_transform.basis.inverse() * (cam.global_position - mi.global_position)).normalized() if cam != null else Vector3(0, 0, 1)
		var pos: PackedVector3Array = e["pos"]
		var nrm: PackedVector3Array = e["nrm"]
		var uvs: PackedVector2Array = e["uv"]
		var col = e["col"]
		for i in pos.size():
			var fy := (pos[i].y - _ymin) / span
			if absf(fy - frac) > 0.045:
				continue
			if col != null and col[i].r > 0.5:
				continue   # remendo do rosto
			if nrm[i].dot(to_cam) < 0.45:
				continue
			best.append([pos[i], uvs[i]])
	if best.is_empty():
		return Vector2(-1, -1)
	if torso_bias and best.size() > 8:
		best.sort_custom(func(a, b): return Vector2(a[0].x, a[0].z).length() < Vector2(b[0].x, b[0].z).length())
		best = best.slice(0, maxi(8, int(best.size() * 0.4)))
	var pick: Array = best[rng.randi() % best.size()]
	return pick[1]


## frac = altura relativa do golpe (0 pés .. 1 cabeça).
func hit(frac: float, damage: int, heavy: bool, low_hp: bool, move: String) -> void:
	if cm == null or mats.is_empty():
		return
	if frac > 0.74:
		frac = 0.64   # cabeça: o ferimento vai para o pescoço/ombro, nunca para o rosto
	var kind := 2
	var r := rng.randf()
	if frac < 0.24:
		kind = 1 if r < 0.5 else 3
	elif damage >= 90 or heavy:
		kind = 1 if r < 0.38 else 0
	elif damage >= 45:
		kind = 0 if r < 0.45 else (1 if r < 0.8 else 2)
	else:
		kind = 2 if r < 0.6 else 3
	_add(frac, kind, damage, true)
	if (heavy or damage >= 90) and kind != 1:
		_add(frac, 1, damage, true)   # hematoma ao redor do corte
	if low_hp and rng.randf() < 0.5:
		_add(frac, 4, damage, true)


func _add(frac: float, kind: int, damage: int, torso: bool) -> void:
	var uv := _pick(frac, torso and rng.randf() < 0.8)
	if uv.x < 0.0:
		return
	var size := 0.0
	match kind:
		0: size = rng.randf_range(62.0, 92.0)
		1: size = rng.randf_range(70.0, 108.0) + float(damage) * 0.15
		2: size = rng.randf_range(50.0, 70.0)
		3: size = rng.randf_range(58.0, 88.0)
		_: size = rng.randf_range(56.0, 80.0)
	marks.append({"u": uv.x, "v": uv.y, "size": size, "ang": rng.randf_range(-0.9, 0.9) if kind == 0 else rng.randf() * TAU, "kind": kind, "g": 0.0, "seed": rng.randf() * 20.0})
	while marks.size() > MAX_MARKS:
		marks.pop_front()
	_dirty = true


func flash(k: float) -> void:
	flash_k = maxf(flash_k, k)
	_set_flash()


func _set_flash() -> void:
	for mt in mats:
		(mt as ShaderMaterial).set_shader_parameter("hit_flash", flash_k)


func _process(dt: float) -> void:
	if flash_k > 0.0:
		flash_k = maxf(0.0, flash_k - dt * 7.0)
		_set_flash()
	for m in marks:
		if float(m["g"]) < 1.0:
			m["g"] = minf(1.0, float(m["g"]) + dt / GROW_TIME)
			_dirty = true
	if _dirty:
		_dirty = false
		_push()


func _push() -> void:
	var a: Array = []
	var b: Array = []
	for i in MAX_MARKS:
		if i < marks.size():
			var m: Dictionary = marks[i]
			a.append(Vector4(float(m["u"]), float(m["v"]), float(m["size"]), float(m["ang"])))
			b.append(Vector4(float(m["kind"]), float(m["g"]), float(m["seed"]), 0.0))
		else:
			a.append(Vector4.ZERO)
			b.append(Vector4.ZERO)
	for mt in mats:
		(mt as ShaderMaterial).set_shader_parameter("wound_n", marks.size())
		(mt as ShaderMaterial).set_shader_parameter("wound_a", a)
		(mt as ShaderMaterial).set_shader_parameter("wound_b", b)


func clear() -> void:
	marks.clear()
	_dirty = true
