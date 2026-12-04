extends RefCounted
## Carrega texturas tanto importadas (editor/exportado) quanto PNG/JPG soltos em res://.

static func load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var r = load(path)
		if r is Texture2D:
			return r
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


## Lista PNGs de uma pasta, ordenados por nome (frames de animação).
static func list_frames(dir_path: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	var names: Array = []
	for f in d.get_files():
		if f.get_extension().to_lower() == "png":
			names.append(f)
	names.sort()
	for n in names:
		var t := load_tex(dir_path + "/" + n)
		if t != null:
			out.append(t)
	return out
