extends RefCounted
## Identidade visual de um lutador, lida de Game/Data/Identity.json. Ordem de consulta no código: Identity.json -> tabelas
## fixas antigas (os 8 primeiros lutadores) -> padrão neutro. Assim, incluir um lutador novo NÃO exige editar código: basta
## uma entrada em Identity.json (Tools/Roster/new_character.py cria o esqueleto). Só apresentação; nunca toca a simulação.
## Formato de cada entrada (todas as chaves são opcionais):
##   "accent": [r,g,b]            cor de destaque (menus, intro, vitória)
##   "ult": [[r,g,b],[r,g,b]]     paleta das ultimates: principal e secundária
##   "eye_up": 0.05               altura do olho acima do osso da cabeça nos closes
##   "height_scale": 1.0          escala de altura do modelo; "bulk": [largura, profundidade]
##   "hit": {"style": "arcane|slash|shadow|threads", "main": [r,g,b], "glow": [r,g,b], "slash": "gold|blue|orange", "tint": [r,g,b]}
##   "intro_fx": {"sp": [[r,g,b], qtd, [vmin,vmax], gravidade], "fog": [[r,g,b,a], qtd, [min,max], subida], "fy": -0.3}
const PATH := "res://Game/Data/Identity.json"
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


static func reload() -> void:
	_loaded = false
	_d = {}


static func entry(id: String) -> Dictionary:
	_load()
	return _d.get(id, {})


static func has(id: String) -> bool:
	return not entry(id).is_empty()


static func col(a, fb: Color) -> Color:
	if a is Array and (a as Array).size() >= 3:
		return Color(float(a[0]), float(a[1]), float(a[2]), float(a[3]) if (a as Array).size() > 3 else 1.0)
	return fb


static func accent(id: String, fb: Color) -> Color:
	return col(entry(id).get("accent"), fb)


static func ult_pair(id: String, fb: Array) -> Array:
	var u = entry(id).get("ult")
	if u is Array and (u as Array).size() >= 2:
		return [col(u[0], Color.WHITE), col(u[1], Color.WHITE)]
	return fb


static func eye_up(id: String, fb: float) -> float:
	return float(entry(id).get("eye_up", fb))


static func height_scale(id: String, fb: float) -> float:
	return float(entry(id).get("height_scale", fb))


static func bulk(id: String, fb: Vector2) -> Vector2:
	var b = entry(id).get("bulk")
	if b is Array and (b as Array).size() >= 2:
		return Vector2(float(b[0]), float(b[1]))
	return fb


## Paleta de golpe (para NewCharFx.id_pal). Vazio se o lutador não declara "hit".
static func hit(id: String) -> Dictionary:
	var h = entry(id).get("hit")
	if not (h is Dictionary):
		return {}
	var m := col(h.get("main"), Color(1, 1, 1))
	return {"main": m, "glow": col(h.get("glow"), m.lightened(0.4)), "slash": String(h.get("slash", "blue")),
		"tint": col(h.get("tint"), m), "style": String(h.get("style", "arcane"))}


## Efeito de corpo nos closes no mesmo formato de IntroCut.FX (cores convertidas para arrays, como lá).
static func intro_fx(id: String) -> Dictionary:
	var f = entry(id).get("intro_fx")
	return f if f is Dictionary else {}
