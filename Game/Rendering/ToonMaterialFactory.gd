extends RefCounted
## Troca os materiais de um modelo (glTF) por materiais toon. Contrato (Documentation/Contrato-Modelo.md):
##   - cor base do material glTF = cor do toon;
##   - nome começando com "nooutline_" = sem contorno e sem sombreamento (olhos);
##   - nome começando com "metal_" = brilho metálico em degrau;
##   - nome começando com "lens_" ou "gem_" = emissivo leve.
## Qualquer modelo externo que siga o nome dos materiais recebe o mesmo visual.

const TOON := preload("res://Game/Rendering/toon.gdshader")
const OUTLINE := preload("res://Game/Rendering/outline.gdshader")
const FLAT := preload("res://Game/Rendering/unlit_flat.gdshader")


static func apply(root: Node, outline_width := 0.011) -> void:
	## Contorno: um casco invertido SEPARADO (mesmo esqueleto) com normais suavizadas por posição. Com as normais originais
	## (cortes duros nas costuras de UV/arestas) o casco se rasga em pontos e riscos pretos; com normais soldadas o traço é contínuo.
	var cache := {}
	var ocache := {}
	for mi in _meshes(root):
		if String(mi.name).begins_with("Outline_"):
			continue
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		var keep: Array = []
		for s in mesh.get_surface_count():
			var src = mesh.surface_get_material(s)
			var key = src
			if not cache.has(key):
				cache[key] = _make(src, outline_width)
			mi.set_surface_override_material(s, cache[key])
			if not (src is BaseMaterial3D and String(src.resource_name).begins_with("nooutline_")):
				keep.append(s)
		if mesh is ArrayMesh and not keep.is_empty() and mi.get_parent() != null:
			var sm: ArrayMesh = ocache.get(mesh)
			if sm == null:
				sm = _smooth_hull(mesh, keep)
				ocache[mesh] = sm
			if sm != null and sm.get_surface_count() > 0:
				var oi := MeshInstance3D.new()
				oi.name = "Outline_" + String(mi.name)
				oi.mesh = sm
				oi.skin = mi.skin
				oi.skeleton = mi.skeleton
				oi.transform = mi.transform
				oi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.get_parent().add_child(oi)
				for j in keep.size():
					var src2 = mesh.surface_get_material(keep[j])
					oi.set_surface_override_material(j, _outline_mat(src2, outline_width))


static func _outline_mat(src, outline_width: float) -> Material:
	var col := Color(0.8, 0.8, 0.8)
	var textured := false
	if src is BaseMaterial3D:
		col = src.albedo_color
		textured = src.albedo_texture != null
	var o := ShaderMaterial.new()
	o.shader = OUTLINE
	o.set_shader_parameter("width", outline_width * (0.5 if textured else 1.0))   # malhas texturizadas têm muitos detalhes/dobras: traço mais fino
	o.set_shader_parameter("line_color", Color(0.09, 0.06, 0.08) if textured else Color(col.r * 0.22, col.g * 0.18, col.b * 0.24))
	if textured:
		o.set_shader_parameter("tex", src.albedo_texture)
		o.set_shader_parameter("use_tex", true)
	return o


static func _smooth_hull(mesh: ArrayMesh, surfaces: Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	for si in surfaces:
		var arr: Array = mesh.surface_get_arrays(si)
		var vs = arr[Mesh.ARRAY_VERTEX]
		if vs == null or (vs as PackedVector3Array).is_empty():
			continue
		var verts: PackedVector3Array = vs
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		if norms.size() != verts.size():
			continue
		var acc := {}
		var keys := PackedInt64Array()
		keys.resize(verts.size())
		for i in verts.size():
			var v := verts[i]
			var k: int = (int(roundf(v.x * 2000.0)) * 73856093) ^ (int(roundf(v.y * 2000.0)) * 19349663) ^ (int(roundf(v.z * 2000.0)) * 83492791)
			keys[i] = k
			acc[k] = (acc[k] as Vector3 if acc.has(k) else Vector3.ZERO) + norms[i]
		var sn := PackedVector3Array()
		sn.resize(verts.size())
		for i in verts.size():
			sn[i] = (acc[keys[i]] as Vector3).normalized()
		arr[Mesh.ARRAY_NORMAL] = sn
		arr[Mesh.ARRAY_TANGENT] = null
		arr[Mesh.ARRAY_TEX_UV2] = null
		arr[Mesh.ARRAY_COLOR] = null
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(si), arr)
	return out


static func _make(src, outline_width: float) -> Material:
	var col := Color(0.8, 0.8, 0.8)
	var nm := ""
	if src is BaseMaterial3D:
		col = src.albedo_color
		nm = String(src.resource_name)
	if nm.begins_with("nooutline_"):
		var f := ShaderMaterial.new()
		f.shader = FLAT
		f.set_shader_parameter("albedo", col)
		return f
	var m := ShaderMaterial.new()
	m.shader = TOON
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("shadow_tint", Color(col.r * 0.55 + 0.20, col.g * 0.50 + 0.17, col.b * 0.62 + 0.30).clamp())
	if nm.begins_with("metal_"):
		m.set_shader_parameter("metal", 1.0)
	if nm.begins_with("lens_") or nm.begins_with("gem_"):
		m.set_shader_parameter("emission_amount", 0.6)
	var textured := false
	if src is BaseMaterial3D and src.albedo_texture != null:
		textured = true
		m.set_shader_parameter("albedo_tex", src.albedo_texture)
		m.set_shader_parameter("use_tex", true)
		m.set_shader_parameter("shadow_tint", Color(0.62, 0.55, 0.80))
		m.set_shader_parameter("rim_strength", 0.22)
	return m


static func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out += _meshes(c)
	return out
