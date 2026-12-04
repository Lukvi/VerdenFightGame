extends RefCounted
## Coreografia de introdução e vitória por lutador (Game/Data/IntroSeq.json): sequências de clipes já existentes.
const FILE := "res://Game/Data/IntroSeq.json"
static var _d := {}

static func data() -> Dictionary:
	if _d.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if j is Dictionary:
			_d = j.get("chars", {})
	return _d

static func _pick(beats: Array, t: float) -> String:
	for b in beats:
		if t <= float(b[1]):
			return String(b[0])
	return String((beats[beats.size() - 1] as Array)[0]) if not beats.is_empty() else ""

## Clipe da introdução na fração `t` (0..1) do cartão; "" se o personagem não tem coreografia.
static func intro(cid: String, variant: int, t: float) -> String:
	var v: Array = (data().get(cid, {}) as Dictionary).get("intro", [])
	if v.is_empty():
		return ""
	return _pick(v[variant % v.size()], t)

## Clipe da vitória `sec` segundos depois do fim da luta; "" se não houver coreografia.
static func win(cid: String, sec: float) -> String:
	var v: Array = (data().get(cid, {}) as Dictionary).get("win", [])
	return _pick(v, sec) if not v.is_empty() else ""
