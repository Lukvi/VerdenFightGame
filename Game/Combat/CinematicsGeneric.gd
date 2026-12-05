extends RefCounted
## Cinemática GENÉRICA de ultimate: usada quando o id de `cinematic` de um lutador novo não tem coreografia própria
## (Cinematics2..7). Dirigida só por dados: duração total, quadros dos golpes e paleta do lutador (CharIdentity.ult_pair).
## Estrutura: carga (aura + escurecer) -> golpes nos quadros dos hits (ataque alterna, câmera corta) -> final (flash e recuo).
## Registrada por FightScene3D no "ult_start" (register). Só apresentação; a simulação nunca depende disto.
const AnimLibrary = preload("res://Game/Characters/AnimLibrary.gd")
static var _reg: Dictionary = {}   # id -> {total, hits:[{f,fx}], c1, c2}


static func register(id: String, total: int, hits: Array, c1: Color, c2: Color) -> void:
	_reg[id] = {"total": maxi(total, 60), "hits": hits, "c1": c1, "c2": c2}


static func handles(id: String) -> bool:
	return _reg.has(id)


static func _r(f: float, a: float, b: float) -> float:
	return clampf((f - a) / maxf(b - a, 0.001), 0.0, 1.0)


static func _first(id: String) -> float:
	var h: Array = _reg[id]["hits"]
	return float(h[0]["f"]) if not h.is_empty() else float(_reg[id]["total"]) * 0.5


static func _last(id: String) -> float:
	var h: Array = _reg[id]["hits"]
	return float(h[h.size() - 1]["f"]) if not h.is_empty() else float(_reg[id]["total"]) * 0.7


## índice do golpe em curso (-1 antes do primeiro)
static func _idx(id: String, f: float) -> int:
	var n := -1
	var h: Array = _reg[id]["hits"]
	for i in h.size():
		if f >= float(h[i]["f"]) - 6.0:
			n = i
	return n


static func fighter(id: String, role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var off := Vector3.ZERO
	var pose: Dictionary
	var f0 := _first(id)
	var fl := _last(id)
	var n := _idx(id, f)
	if role == "attacker":
		if f < f0 - 24.0:
			pose = A.sample("sp_aura_read", 0.5, t, style, {"s": 0.4, "a": 0.3})
		elif f <= fl + 22.0:
			var clips := ["heavy", "light", "medium"]
			pose = A.sample(clips[maxi(n, 0) % 3], 0.72, 0.0, style, {"s": 0.4, "a": 0.3})
			off.x = dir * (0.25 + 0.12 * float(maxi(n, 0) % 3))
		else:
			pose = A.sample("idle", 0.0, t, style)
	else:
		if f < f0 - 6.0:
			pose = A.sample("block_stand", 0.5, 0.0, style)
		else:
			var k := _r(f, f0 - 6.0, fl + 30.0)
			pose = A.sample("hit_heavy", lerpf(0.3, 0.95, k), t, style)
			off.x = dir * 0.7 * k
			off.y = sin(k * PI) * 0.25
	return {"pose": pose, "off": off, "face": 0}


static func camera(id: String, f: float, a_x: float, d_x: float, dir: int) -> Dictionary:
	var mid := (a_x + d_x) * 0.5
	var T := float(_reg[id]["total"])
	var f0 := _first(id)
	var fl := _last(id)
	if f < f0 - 24.0:
		var k := _r(f, 0.0, f0 - 24.0)
		return {"pos": Vector3(a_x + dir * (1.3 - 0.3 * k), 1.5, 4.2 - 0.4 * k), "look": Vector3(a_x + dir * 0.1, 1.5, 0), "fov": 24.0 - 6.0 * k, "roll": 0.0}
	if f <= fl + 20.0:
		var n := maxi(_idx(id, f), 0)
		var sgn := 1.0 if n % 2 == 0 else -1.0
		return {"pos": Vector3(mid - dir * 1.6 * sgn, 1.3, 3.8), "look": Vector3(mid, 1.35, 0), "fov": 28.0, "roll": 2.5 * sgn}
	var k2 := _r(f, fl + 20.0, T)
	return {"pos": Vector3(mid, 1.4 + 0.3 * k2, 6.0 + 5.0 * k2), "look": Vector3(mid, 1.5, 0), "fov": 26.0, "roll": 0.0}


static func world(id: String, f: float) -> Dictionary:
	var T := float(_reg[id]["total"])
	var f0 := _first(id)
	var fl := _last(id)
	var dark := 0.55 * _r(f, 0.0, 30.0) * (1.0 - _r(f, fl + 10.0, fl + 40.0))
	var flash := 0.0
	if f >= fl and f < fl + 8.0:
		flash = 0.9 * (1.0 - _r(f, fl, fl + 8.0))
	return {"dark": dark, "flash": flash, "gold": 0.0, "sky": 0.0}


static func run_fx(id: String, f: int, vfx, a_x: float, d_x: float, dir: int, _vic_off: Vector3) -> void:
	var c1: Color = _reg[id]["c1"]
	var c2: Color = _reg[id]["c2"]
	var f0 := _first(id)
	if f < int(f0) - 20 and f % 6 == 0:
		vfx.burst(Vector3(a_x + randf_range(-0.5, 0.5), 0.1, randf_range(-0.3, 0.3)), c1, 2, 0.0, 34, 0.05, -0.002, Vector3(0, 0.03, 0))
	if f > 0 and f < int(f0) - 20 and f % 22 == 0:
		vfx.ring(Vector3(a_x + dir * 0.3, 1.3, 0.2), c1, 0.2, 1.6, 24, true)
	if f == int(_last(id)) + 1:
		vfx.ring(Vector3(d_x, 1.2, 0.3), c2, 0.3, 7.0, 26, true)


static func on_hit(id: String, fx: String, _f: int, vfx, v_x: float, _a_x: float, dir: int, vic_y: float) -> void:
	var c1: Color = _reg[id]["c1"] if _reg.has(id) else Color(0.8, 0.8, 1.0)
	var c2: Color = _reg[id]["c2"] if _reg.has(id) else Color.WHITE
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	var fin := fx == "final"
	vfx.impact(p, "heavy" if fin else "hit", dir, fin)
	vfx.burst(p, c1, 24 if fin else 8, 0.1, 24, 0.06, 0.003)
	if fin:
		vfx.ring(p, c2, 0.3, 7.0, 24, true)
