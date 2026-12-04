extends RefCounted
## Textura de cor dos personagens, independente do GLTFDocument (o Godot 4.7 não decodifica os JPEGs embutidos nos .glb).
## Fonte: Assets/Characters/<id>/Model/<id>_albedo.png (importado pelo editor => load() funciona também em build exportado).
## Cadeia: load() importado -> Image.load_from_file (PNG, depois JPG) no disco -> bytes do PNG/JPG via FileAccess -> null (erro alto no log).
static var _cache := {}


static func albedo(id: String) -> Texture2D:
	return albedo_at(id, "res://Assets/Characters/%s/Model/%s_albedo" % [id, id])


## base = caminho res:// sem extensão (…_albedo); id só serve de chave de cache/log.
static func albedo_at(id: String, base: String) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	var tex: Texture2D = null
	for ext in ["png", "jpg"]:
		var p: String = base + "." + ext
		if ResourceLoader.exists(p):
			var r = load(p)
			if r is Texture2D:
				tex = r
				break
	if tex == null:
		for ext in ["png", "jpg"]:
			var p2: String = base + "." + ext
			var img := Image.new()
			var ok := false
			var f := FileAccess.open(p2, FileAccess.READ)
			if f != null:
				var b := f.get_buffer(f.get_length())
				f.close()
				ok = (img.load_png_from_buffer(b) if ext == "png" else img.load_jpg_from_buffer(b)) == OK
			if not ok and FileAccess.file_exists(ProjectSettings.globalize_path(p2)):
				ok = img.load(ProjectSettings.globalize_path(p2)) == OK
			if ok:
				img.generate_mipmaps()
				tex = ImageTexture.create_from_image(img)
				break
	if tex == null:
		push_error("[TEXTURA] FALHOU para '%s': nenhum %s_albedo.png/jpg utilizável (importe o projeto e confira os arquivos)." % [id, id])
	else:
		print("[TEXTURA] ", id, " ok ", tex.get_size(), " (", tex.get_class(), ")")
	_cache[id] = tex
	return tex


## Aplica a textura em toda superfície toon/contorno da cena do modelo (incondicional).
static func apply(model: Node, id: String, base := "") -> int:
	var tex := albedo(id) if base == "" else albedo_at(id, base)
	if tex == null:
		return 0
	var n := 0
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m == null:
			continue
		for si in m.get_surface_count():
			var mat = (mi as MeshInstance3D).get_surface_override_material(si)
			if not (mat is ShaderMaterial) or (mat as ShaderMaterial).shader == null:
				continue
			var rp: String = (mat as ShaderMaterial).shader.resource_path
			var sm := mat as ShaderMaterial
			if rp.ends_with("toon.gdshader"):
				sm.set_shader_parameter("albedo_tex", tex)
				sm.set_shader_parameter("use_tex", true)
				sm.set_shader_parameter("albedo", Color(1, 1, 1))
				sm.set_shader_parameter("shadow_tint", Color(0.62, 0.55, 0.80))
				sm.set_shader_parameter("rim_strength", 0.22)
				n += 1
			elif rp.ends_with("outline.gdshader") and String(mi.name).begins_with("Outline_"):
				sm.set_shader_parameter("tex", tex)
				sm.set_shader_parameter("use_tex", true)
				n += 1
	if n == 0:
		push_error("[TEXTURA] nenhum material toon encontrado em '%s'" % id)
	return n
