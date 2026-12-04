extends RefCounted
## Carrega dados de personagem (JSON) da pasta Game/Data/Characters.

const DIR := "res://Game/Data/Characters/"

static func load_character(id: String) -> Dictionary:
	var path := DIR + id + ".json"
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Personagem não encontrado: " + path)
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("JSON inválido: " + path)
		return {}
	return parsed
