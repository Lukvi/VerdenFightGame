extends RefCounted
## Fontes do projeto (SIL OFL, ver Assets/Fonts/FONTS.md). Carrega direto do disco.
static var _cache := {}

static func _load(path: String) -> FontFile:
	if _cache.has(path):
		return _cache[path]
	var f := FontFile.new()
	var b := FileAccess.get_file_as_bytes(path)
	if b.is_empty():
		return null
	f.data = b
	_cache[path] = f
	return f


## Títulos/menus (Cinzel). weight 400..900
static func title(weight := 700) -> Font:
	var key := "title%d" % weight
	if _cache.has(key):
		return _cache[key]
	var base := _load("res://Assets/Fonts/Cinzel/Cinzel[wght].ttf")
	if base == null:
		return ThemeDB.fallback_font
	var v := FontVariation.new()
	v.base_font = base
	v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	_cache[key] = v
	return v


## Números e rótulos (Barlow Condensed)
static func label(bold := false) -> Font:
	var f := _load("res://Assets/Fonts/BarlowCondensed/BarlowCondensed-%s.ttf" % ("SemiBold" if bold else "Medium"))
	return f if f != null else ThemeDB.fallback_font
