extends RefCounted
## Falas de personalidade: texto (legenda) + dublagem opcional.
## Para dublar sem mexer em scripts: res://Audio/Voice/<personagem>/<evento>_<n>.ogg (n = 0,1,...).
## Eventos: taunt, low_hp, ult, dodge, combo, round_win.
const FILE := "res://Game/Data/Personality.json"
const DIR := "res://Audio/Voice"
static var _cache := {}

static func lines() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(FILE, FileAccess.READ)
		if f != null:
			var j = JSON.parse_string(f.get_as_text())
			if j is Dictionary:
				_cache = j.get("lines", {})
	return _cache

static func count(char_id: String, ev: String) -> int:
	var c: Dictionary = lines().get(char_id, {})
	return (c.get(ev, []) as Array).size()

## Escolhe uma fala; `seed` torna a escolha determinística (replays/testes).
static func pick(char_id: String, ev: String, seed: int) -> Dictionary:
	var arr: Array = (lines().get(char_id, {}) as Dictionary).get(ev, [])
	if arr.is_empty():
		return {}
	var i: int = absi(seed) % arr.size()
	return {"char": char_id, "event": ev, "idx": i, "text": String(arr[i]), "stream": stream_for(char_id, ev, i)}

## Arquivo de dublagem, se existir (ogg/wav/mp3); senão null.
static func stream_for(char_id: String, ev: String, idx: int) -> AudioStream:
	for ext in ["ogg", "wav", "mp3"]:
		var p := "%s/%s/%s_%d.%s" % [DIR, char_id, ev, idx, ext]
		if ResourceLoader.exists(p):
			return load(p) as AudioStream
	return null
