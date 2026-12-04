extends RefCounted
## Modificadores de partida (Game/Data/Mutators.json): aplicados aos dois lutadores no início de cada round. Só mudam campos já existentes
## de FighterLogic (vida, dano causado, medidor, janela da esquiva perfeita, roubo de vida).
const PATH := "res://Game/Data/Mutators.json"


static func all() -> Array:
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return []
	var j = JSON.parse_string(f.get_as_text())
	return j.get("mutators", []) if j is Dictionary else []


static func find(id: String) -> Dictionary:
	for m in all():
		if String(m["id"]) == id:
			return m
	return {}


static func apply(sim, ids: Array) -> void:
	for id in ids:
		var m := find(String(id))
		if m.is_empty():
			continue
		for i in 2:
			var fl = sim.f[i]
			if m.has("hp_mult"):
				fl.max_hp = int(round(float(fl.max_hp) * float(m["hp_mult"])))
				fl.hp = fl.max_hp
			if m.has("dmg_mult"):
				fl.dmg_out_mult *= float(m["dmg_mult"])
			if m.has("lifesteal"):
				fl.lifesteal = float(m["lifesteal"])
			if m.has("meter_start"):
				fl.meter = float(m["meter_start"])
			if m.has("perfect_win"):
				fl.perfect_win = int(m["perfect_win"])


static func names(ids: Array) -> Array:
	var out := []
	for id in ids:
		var m := find(String(id))
		if not m.is_empty():
			out.append(String(m["name"]))
	return out
