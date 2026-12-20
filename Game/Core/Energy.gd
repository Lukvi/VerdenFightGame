extends RefCounted
## Nome e cor da barra de energia de cada lutador (Game/Data/Energy.json). Só apresentação; a energia em si é `FighterLogic.meter`.
const PATH := "res://Game/Data/Energy.json"
const DEFAULT_NAME := "ENERGIA"
static var _d: Dictionary = {}
static var _loaded := false


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(PATH):
		var j = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if j is Dictionary:
			_d = (j as Dictionary).get("fighters", {})


static func entry(id: String) -> Dictionary:
	_load()
	return _d.get(id, {})


static func label(id: String) -> String:
	return String(entry(id).get("nome", DEFAULT_NAME))


static func color(id: String) -> Color:
	var c = entry(id).get("cor", null)
	if c is Array and (c as Array).size() >= 3:
		return Color(float(c[0]), float(c[1]), float(c[2]))
	return Color(0.55, 0.9, 1.0)
