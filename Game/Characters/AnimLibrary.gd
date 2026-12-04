extends RefCounted
## Animações v1 por código (Etapa 3). Cada clipe canônico (PresentationMap.CLIPS) vira uma pose
## de ossos em ângulos de Euler GLOBAIS (graus; X negativo leva membros para frente; modelo olha +Z).
## Ataques são amostrados pelo progresso do golpe (startup/ativo/recuperação), então o golpe
## "acerta" exatamente nos quadros ativos da simulação. Veja Documentation/Contrato-Animacao.md.
const PoseUtil = preload("res://Game/Characters/PoseUtil.gd")
const AnimKits = preload("res://Game/Characters/AnimKits.gd")

const Z := Vector3.ZERO
const STD := ["Hips", "Spine", "Chest", "Neck", "Head", "LeftShoulder", "RightShoulder", "LeftUpperArm", "RightUpperArm",
	"LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg",
	"LeftFoot", "RightFoot", "LeftToes", "RightToes"]


static func V(x: float, y := 0.0, z := 0.0) -> Vector3:
	return Vector3(x, y, z)


## Guarda de luta. "_off" = deslocamento do quadril em espaço do modelo.
static func stance(style: String) -> Dictionary:
	var d := {
		"Hips": V(-6, -28, 0), "Spine": V(-4, -6, 0), "Chest": V(-4, -10, 0), "Head": V(2, 24, 0),
		"LeftUpperLeg": V(-22, 10, -8), "LeftLowerLeg": V(8, 10, -4), "LeftFoot": V(-12, 10, 0),
		"RightUpperLeg": V(16, -14, 8), "RightLowerLeg": V(40, -14, 4), "RightFoot": V(-10, -10, 0),
		"_off": V(0, -0.13, 0.04),
	}
	if style == "sword":
		d.merge({"RightUpperArm": V(-42, -8, 14), "RightLowerArm": V(-108, -4, 4), "RightHand": V(-24, 0, 0),
			"LeftUpperArm": V(-30, 10, -22), "LeftLowerArm": V(-132, 10, -8), "LeftHand": V(-60, 0, 0)}, true)
	else:
		d.merge({"RightUpperArm": V(-34, 0, 16), "RightLowerArm": V(-150, 0, 22), "RightHand": V(-90, 0, 0),
			"LeftUpperArm": V(-36, 10, -20), "LeftLowerArm": V(-146, 10, -22), "LeftHand": V(-90, 0, 0)}, true)
	return d


static func _with(base: Dictionary, o: Dictionary) -> Dictionary:
	var r := base.duplicate()
	r.merge(o, true)
	return r


static func _lerp_pose(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var r := {}
	for key in a:
		r[key] = (a[key] as Vector3).lerp(b.get(key, a[key]), k)
	for key in b:
		if not r.has(key):
			r[key] = (a.get(key, Z) as Vector3).lerp(b[key], k)
	return r


static func _smooth(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## keys: Array de [tempo, pose_completa]; interpola com suavização.
static func _sample_keys(keys: Array, p: float) -> Dictionary:
	if p <= keys[0][0]:
		return keys[0][1]
	for i in range(1, keys.size()):
		if p <= keys[i][0]:
			var t0: float = keys[i - 1][0]
			var t1: float = keys[i][0]
			return _lerp_pose(keys[i - 1][1], keys[i][1], _smooth((p - t0) / maxf(0.0001, t1 - t0)))
	return keys[keys.size() - 1][1]


# ----------------------------------------------------------------- ataques
## Retorna {wind, strike} (poses completas) para o golpe.
static func _attack_poses(name: String, style: String) -> Dictionary:
	var st := stance(style)
	var sw := style == "sword"
	match name:
		"light":
			if sw:
				return {
					"wind": _with(st, {"Hips": V(-6, -50, 0), "Chest": V(-4, -34, 0), "Head": V(2, 30, 0),
						"RightUpperArm": V(18, -10, 14), "RightLowerArm": V(-96, -6, 4), "RightHand": V(-62, 0, 0),
						"LeftUpperLeg": V(-26, 10, -8), "RightUpperLeg": V(22, -14, 8), "_off": V(0, -0.15, -0.06)}),
					"strike": _with(st, {"Hips": V(-4, -12, 0), "Chest": V(2, 8, 0), "Head": V(0, 12, 0),
						"RightUpperArm": V(-84, -4, 10), "RightLowerArm": V(-14, 0, 2), "RightHand": V(-4, 0, 0),
						"LeftUpperArm": V(-10, 10, -30), "LeftLowerArm": V(-70, 10, -8),
						"LeftUpperLeg": V(-42, 6, -6), "LeftLowerLeg": V(30, 6, -4), "RightUpperLeg": V(26, -14, 8),
						"_off": V(0, -0.22, 0.26)}),
				}
			return {
				"wind": _with(st, {"Hips": V(-6, -52, 0), "Chest": V(-4, -32, 0),
					"RightUpperArm": V(-8, 0, 16), "RightLowerArm": V(-130, 0, 20), "RightHand": V(-90, 0, 0),
					"_off": V(0, -0.14, -0.06)}),
				"strike": _with(st, {"Hips": V(-4, -14, 0), "Chest": V(2, 6, 0),
					"RightUpperArm": V(-86, 0, 8), "RightLowerArm": V(-4, 0, 0), "RightHand": V(-90, 0, 0),
					"LeftUpperLeg": V(-40, 6, -6), "LeftLowerLeg": V(28, 6, -4), "RightUpperLeg": V(24, -14, 8),
					"_off": V(0, -0.2, 0.24)}),
			}
		"heavy":
			if sw:
				return {
					"wind": _with(st, {"Hips": V(-10, -40, 0), "Spine": V(-12, -6, 0), "Chest": V(-18, -24, 0), "Head": V(-4, 24, 0),
						"RightUpperArm": V(-168, -6, 14), "RightLowerArm": V(-34, -6, 4), "RightHand": V(-78, 0, 0),
						"LeftUpperArm": V(-150, 10, -26), "LeftLowerArm": V(-60, 10, -8), "LeftHand": V(-70, 0, 0),
						"_off": V(0, -0.10, -0.10)}),
					"strike": _with(st, {"Hips": V(8, -14, 0), "Spine": V(8, 0, 0), "Chest": V(26, 6, 0), "Head": V(8, 14, 0),
						"RightUpperArm": V(-70, -4, 10), "RightLowerArm": V(-6, 0, 2), "RightHand": V(34, 0, 0),
						"LeftUpperArm": V(-62, 10, -20), "LeftLowerArm": V(-20, 10, -8), "LeftHand": V(20, 0, 0),
						"LeftUpperLeg": V(-62, 6, -6), "LeftLowerLeg": V(70, 6, -4), "LeftFoot": V(-6, 6, 0),
						"RightUpperLeg": V(30, -14, 8), "RightLowerLeg": V(20, -14, 4), "_off": V(0, -0.34, 0.36)}),
				}
			return {
				"wind": _with(st, {"Hips": V(-10, -32, 0), "Spine": V(-12, -6, 0), "Chest": V(-18, -20, 0),
					"RightUpperArm": V(-166, -6, 16), "RightLowerArm": V(-50, 0, 14), "RightHand": V(-90, 0, 0),
					"LeftUpperArm": V(-160, 10, -22), "LeftLowerArm": V(-50, 10, -14), "LeftHand": V(-90, 0, 0),
					"_off": V(0, -0.10, -0.10)}),
				"strike": _with(st, {"Hips": V(8, -14, 0), "Spine": V(8, 0, 0), "Chest": V(28, 4, 0), "Head": V(8, 14, 0),
					"RightUpperArm": V(-62, -4, 10), "RightLowerArm": V(-14, 0, 2), "RightHand": V(-90, 0, 0),
					"LeftUpperArm": V(-66, 10, -18), "LeftLowerArm": V(-16, 10, -12), "LeftHand": V(-90, 0, 0),
					"LeftUpperLeg": V(-60, 6, -6), "LeftLowerLeg": V(66, 6, -4), "RightUpperLeg": V(30, -14, 8),
					"RightLowerLeg": V(20, -14, 4), "_off": V(0, -0.34, 0.34)}),
			}
		"low":
			if sw:
				return {
					"wind": _with(st, {"Hips": V(8, -40, 0), "Chest": V(14, -24, 0),
						"RightUpperArm": V(14, -8, 14), "RightLowerArm": V(-80, 0, 4), "RightHand": V(-20, 0, 0),
						"LeftUpperLeg": V(-80, 10, -8), "LeftLowerLeg": V(100, 10, -4), "RightUpperLeg": V(-20, -14, 8),
						"RightLowerLeg": V(110, -14, 4), "_off": V(0, -0.52, 0.0)}),
					"strike": _with(st, {"Hips": V(8, -16, 0), "Chest": V(22, 0, 0),
						"RightUpperArm": V(-62, -4, 10), "RightLowerArm": V(-8, 0, 2), "RightHand": V(26, 0, 0),
						"LeftUpperLeg": V(-88, 6, -8), "LeftLowerLeg": V(96, 6, -4), "RightUpperLeg": V(30, -14, 8),
						"RightLowerLeg": V(70, -14, 4), "_off": V(0, -0.54, 0.22)}),
				}
			return {
				"wind": _with(st, {"Hips": V(0, -30, 0), "Chest": V(-10, -16, 0),
					"RightUpperLeg": V(36, -14, 8), "RightLowerLeg": V(96, -14, 4),
					"LeftUpperLeg": V(-80, 10, -8), "LeftLowerLeg": V(100, 10, -4), "_off": V(0, -0.50, -0.04)}),
				"strike": _with(st, {"Hips": V(0, -22, 0), "Chest": V(-16, -10, 0),
					"RightUpperLeg": V(-74, -10, 8), "RightLowerLeg": V(8, -10, 4), "RightFoot": V(-20, -10, 0),
					"LeftUpperLeg": V(-86, 10, -8), "LeftLowerLeg": V(104, 10, -4), "_off": V(0, -0.50, 0.06)}),
			}
		"air":
			if sw:
				return {
					"wind": _with(st, {"Hips": V(-8, -34, 0), "Chest": V(-10, -20, 0),
						"RightUpperArm": V(-150, -6, 14), "RightLowerArm": V(-40, 0, 4), "RightHand": V(-70, 0, 0),
						"LeftUpperLeg": V(-54, 10, -8), "LeftLowerLeg": V(76, 10, -4), "RightUpperLeg": V(-18, -14, 8),
						"RightLowerLeg": V(66, -14, 4), "_off": V(0, -0.10, -0.02)}),
					"strike": _with(st, {"Hips": V(4, -16, 0), "Chest": V(18, 4, 0),
						"RightUpperArm": V(-62, -4, 10), "RightLowerArm": V(-10, 0, 2), "RightHand": V(30, 0, 0),
						"LeftUpperLeg": V(-40, 10, -8), "LeftLowerLeg": V(60, 10, -4), "RightUpperLeg": V(-10, -14, 8),
						"RightLowerLeg": V(70, -14, 4), "_off": V(0, -0.10, 0.12)}),
				}
			return {
				"wind": _with(st, {"Hips": V(-6, -34, 0), "Chest": V(-6, -20, 0),
					"LeftUpperLeg": V(-60, 10, -8), "LeftLowerLeg": V(90, 10, -4), "RightUpperLeg": V(-40, -14, 8),
					"RightLowerLeg": V(100, -14, 4), "_off": V(0, -0.12, -0.04)}),
				"strike": _with(st, {"Hips": V(-14, -22, 0), "Chest": V(-18, -10, 0),
					"RightUpperLeg": V(-82, -10, 8), "RightLowerLeg": V(6, -10, 4), "RightFoot": V(-20, -10, 0),
					"LeftUpperLeg": V(-14, 10, -8), "LeftLowerLeg": V(70, 10, -4),
					"RightUpperArm": V(-20, 0, 40), "LeftUpperArm": V(-20, 10, -50), "_off": V(0, -0.12, 0.10)}),
			}
		"grab":
			return {
				"wind": _with(st, {"Hips": V(-4, -24, 0), "Chest": V(2, -10, 0),
					"RightUpperArm": V(-40, 0, 30), "RightLowerArm": V(-70, 0, 20), "RightHand": V(-20, 0, 0),
					"LeftUpperArm": V(-40, 10, -34), "LeftLowerArm": V(-70, 10, -20), "LeftHand": V(-20, 0, 0),
					"_off": V(0, -0.15, 0.06)}),
				"strike": _with(st, {"Hips": V(8, -10, 0), "Spine": V(6, 0, 0), "Chest": V(20, 0, 0), "Head": V(6, 10, 0),
					"RightUpperArm": V(-88, 0, 12), "RightLowerArm": V(-8, 0, 8), "RightHand": V(-10, 0, 0),
					"LeftUpperArm": V(-88, 10, -14), "LeftLowerArm": V(-8, 10, -8), "LeftHand": V(-10, 0, 0),
					"LeftUpperLeg": V(-46, 6, -6), "LeftLowerLeg": V(36, 6, -4), "RightUpperLeg": V(26, -14, 8),
					"_off": V(0, -0.26, 0.30)}),
			}
	if name in AnimKits.NAMES:
		return AnimKits.poses(name, style)
	return {"wind": st, "strike": st}


## info = {s: fração do startup, a: fração do ativo}
static func _attack(name: String, p: float, style: String, info: Dictionary) -> Dictionary:
	var st := stance(style)
	var ap := _attack_poses(name, style)
	var s: float = clampf(float(info.get("s", 0.3)), 0.05, 0.8)
	var a: float = clampf(float(info.get("a", 0.2)), 0.04, 0.5)
	var follow: float = minf(0.98, s + a + (1.0 - s - a) * 0.30)
	var keys := [
		[0.0, st],
		[s * 0.9, ap["wind"]],
		[s + a * 0.45, ap["strike"]],
		[s + a, ap["strike"]],
		[follow, _lerp_pose(ap["strike"], st, 0.55)],
		[1.0, st],
	]
	return _sample_keys(keys, p)


# ----------------------------------------------------------------- demais clipes
static func _crouch(st: Dictionary) -> Dictionary:
	return _with(st, {"Hips": V(8, -24, 0), "Spine": V(10, -4, 0), "Chest": V(6, -8, 0),
		"LeftUpperLeg": V(-82, 8, -8), "LeftLowerLeg": V(102, 8, -4), "LeftFoot": V(-16, 8, 0),
		"RightUpperLeg": V(-40, -10, 8), "RightLowerLeg": V(110, -10, 4), "RightFoot": V(-10, -10, 0),
		"_off": V(0, -0.50, 0.0)})


static func _block(st: Dictionary, style: String) -> Dictionary:
	var d := _with(st, {"Hips": V(-4, -36, 0), "Chest": V(6, -20, 0), "Head": V(10, 26, 0),
		"RightUpperArm": V(-70, -10, 18), "RightLowerArm": V(-130, -4, 14), "RightHand": V(-60, 0, 0),
		"LeftUpperArm": V(-66, 10, -26), "LeftLowerArm": V(-136, 10, -12), "LeftHand": V(-70, 0, 0),
		"_off": V(0, -0.14, -0.04)})
	if style == "sword":
		d["RightHand"] = V(-20, 0, 0)
	return d


static func sample(clip: String, progress: float, t: float, style: String, info := {}) -> Dictionary:
	var st := stance(style)
	match clip:
		"idle", "intro":
			var b := sin(t * 2.6)
			var d := _with(st, {"Chest": st["Chest"] + V(b * 1.5, 0, 0), "Head": st["Head"] + V(-b * 1.0, 0, 0),
				"_off": V(0, -0.13 + b * 0.012, 0.04)})
			d["RightUpperArm"] = st["RightUpperArm"] + V(b * 2.0, 0, 0)
			d["LeftUpperArm"] = st["LeftUpperArm"] + V(-b * 2.0, 0, 0)
			if clip == "intro":
				var k := 0.5 + 0.5 * sin(t * 1.6)
				d["RightUpperArm"] = (d["RightUpperArm"] as Vector3).lerp(V(-60, -8, 20), k * 0.5)
			return d
		"walk_fwd", "walk_back":
			var dir := 1.0 if clip == "walk_fwd" else -1.0
			var ph := t * 9.0 * dir
			var sw_ := sin(ph)
			var d := _with(st, {})
			d["LeftUpperLeg"] = st["LeftUpperLeg"] + V(sw_ * 24, 0, 0)
			d["RightUpperLeg"] = st["RightUpperLeg"] + V(-sw_ * 24, 0, 0)
			d["LeftLowerLeg"] = st["LeftLowerLeg"] + V(maxf(0.0, -sw_) * 40, 0, 0)
			d["RightLowerLeg"] = st["RightLowerLeg"] + V(maxf(0.0, sw_) * 40 - 20, 0, 0)
			d["Hips"] = st["Hips"] + V(dir * 3.0, 0, 0)
			d["_off"] = V(0, -0.13 + absf(cos(ph)) * 0.02, 0.04)
			return d
		"crouch":
			var c := _crouch(st)
			c["Chest"] = (c["Chest"] as Vector3) + V(sin(t * 2.6) * 1.0, 0, 0)
			return c
		"jump_rise":
			return _with(st, {"Hips": V(-4, -28, 0), "LeftUpperLeg": V(-46, 10, -8), "LeftLowerLeg": V(70, 10, -4),
				"RightUpperLeg": V(-14, -14, 8), "RightLowerLeg": V(70, -14, 4),
				"RightUpperArm": st["RightUpperArm"] + V(-24, 0, 0), "LeftUpperArm": st["LeftUpperArm"] + V(-24, 0, 0),
				"_off": V(0, -0.08, 0.04)})
		"jump_fall":
			return _with(st, {"Hips": V(-4, -28, 0), "LeftUpperLeg": V(-30, 10, -8), "LeftLowerLeg": V(30, 10, -4),
				"RightUpperLeg": V(8, -14, 12), "RightLowerLeg": V(40, -14, 4),
				"RightUpperArm": st["RightUpperArm"] + V(0, 0, 24), "LeftUpperArm": st["LeftUpperArm"] + V(0, 0, -24),
				"_off": V(0, -0.06, 0.04)})
		"dash_fwd":
			var f := _with(st, {"Hips": V(14, -22, 0), "Spine": V(12, -4, 0), "Chest": V(14, -8, 0), "Head": V(-4, 24, 0),
				"LeftUpperLeg": V(-58, 10, -8), "LeftLowerLeg": V(60, 10, -4), "LeftFoot": V(-6, 10, 0),
				"RightUpperLeg": V(36, -14, 8), "RightLowerLeg": V(60, -14, 4),
				"_off": V(0, -0.20, 0.14)})
			return _sample_keys([[0.0, st], [0.25, f], [0.8, f], [1.0, st]], progress)
		"dash_back":
			var bk := _with(st, {"Hips": V(-14, -30, 0), "Spine": V(-8, -6, 0), "Chest": V(-10, -12, 0), "Head": V(4, 24, 0),
				"LeftUpperLeg": V(6, 10, -8), "LeftLowerLeg": V(70, 10, -4), "RightUpperLeg": V(-20, -14, 8),
				"RightLowerLeg": V(70, -14, 4), "_off": V(0, -0.20, -0.12)})
			return _sample_keys([[0.0, st], [0.25, bk], [0.8, bk], [1.0, st]], progress)
		"light", "heavy", "low", "air", "grab", "medium", "low_m", "sp_vindheed", "sp_lunge", "sp_aura_read", "sp_riposte", "sp_blade_zone", "sp_water_air", "ult_t3", "sp_darts", "sp_wing_dash", "sp_hold", "sp_steam", "sp_dive", "ult_d1", "cine", "ult_t1", "ult_t2", "ult_d2", "ult_d3":
			return _attack(clip, progress, style, info)
		"block_stand":
			var bs := _block(st, style)
			var push := _with(bs, {"_off": V(0, -0.14, -0.12), "Chest": V(10, -20, 0)})
			return _sample_keys([[0.0, bs], [0.15, push], [1.0, bs]], progress)
		"block_crouch":
			var bc := _with(_block(st, style), {"LeftUpperLeg": V(-82, 8, -8), "LeftLowerLeg": V(102, 8, -4), "LeftFoot": V(-16, 8, 0),
				"RightUpperLeg": V(-40, -10, 8), "RightLowerLeg": V(110, -10, 4), "_off": V(0, -0.50, -0.06)})
			var bcp := _with(bc, {"_off": V(0, -0.50, -0.16)})
			return _sample_keys([[0.0, bc], [0.15, bcp], [1.0, bc]], progress)
		"hit_light":
			var h := _with(st, {"Hips": V(-8, -22, 0), "Spine": V(-8, -4, 0), "Chest": V(-18, -4, 0), "Head": V(-22, 20, 0),
				"RightUpperArm": V(-12, 0, 26), "RightLowerArm": V(-40, 0, 10), "LeftUpperArm": V(-8, 10, -34),
				"LeftLowerArm": V(-50, 10, -8), "_off": V(0, -0.14, -0.14)})
			return _sample_keys([[0.0, st], [0.18, h], [0.7, h], [1.0, st]], progress)
		"hit_heavy":
			var hh := _with(st, {"Hips": V(-14, -10, 0), "Spine": V(-12, 0, 0), "Chest": V(-32, 0, 0), "Head": V(-30, 10, 0),
				"RightUpperArm": V(-4, 0, 40), "RightLowerArm": V(-20, 0, 10), "LeftUpperArm": V(-4, 10, -44),
				"LeftLowerArm": V(-26, 10, -8), "LeftUpperLeg": V(-34, 10, -8), "LeftLowerLeg": V(50, 10, -4),
				"RightUpperLeg": V(24, -14, 8), "RightLowerLeg": V(60, -14, 4), "_off": V(0, -0.24, -0.26)})
			return _sample_keys([[0.0, st], [0.2, hh], [0.75, hh], [1.0, st]], progress)
		"grabbed":
			var g := _with(st, {"Hips": V(-30, -10, 0), "Spine": V(-10, 0, 0), "Chest": V(-24, 0, 0), "Head": V(-14, 12, 0),
				"RightUpperArm": V(-120, 0, 40), "RightLowerArm": V(-30, 0, 10), "LeftUpperArm": V(-120, 10, -40),
				"LeftLowerArm": V(-30, 10, -10), "LeftUpperLeg": V(-34, 10, -8), "LeftLowerLeg": V(50, 10, -4),
				"RightUpperLeg": V(-10, -14, 8), "RightLowerLeg": V(60, -14, 4), "_root": V(-20, 0, 0), "_off": V(0, 0.02, -0.28)})
			var g2 := _with(g, {"_root": V(-55, 0, 0), "_off": V(0, -0.24, -0.50)})
			return _sample_keys([[0.0, st], [0.25, g], [0.65, g2], [1.0, st]], progress)
		"ko":
			var k1 := _with(st, {"Hips": V(-10, -10, 0), "Chest": V(-10, 0, 0), "Head": V(-16, 10, 0),
				"RightUpperArm": V(-10, 0, 50), "LeftUpperArm": V(-10, 10, -50), "RightLowerArm": V(-20, 0, 10),
				"LeftLowerArm": V(-20, 10, -10), "LeftUpperLeg": V(-30, 10, -8), "LeftLowerLeg": V(40, 10, -4),
				"_root": V(-22, 0, 0), "_off": V(0, -0.14, -0.30)})
			var k2 := {"Hips": Z, "Spine": Z, "Chest": Z, "Neck": Z, "Head": V(-6, 0, 0),
				"RightUpperArm": V(0, 0, 14), "LeftUpperArm": V(0, 0, -14), "RightLowerArm": Z, "LeftLowerArm": Z,
				"RightHand": V(84, 0, 0), "LeftHand": Z, "LeftUpperLeg": V(0, 0, -4), "LeftLowerLeg": Z, "LeftFoot": Z,
				"RightUpperLeg": V(0, 0, 4), "RightLowerLeg": Z, "RightFoot": Z,
				"_root": V(-88, 0, 0), "_off": V(0, -0.78, -0.70)}
			var k2b := _with(k2, {"_off": V(0, -0.72, -0.66), "_root": V(-82, 0, 0)})
			return _sample_keys([[0.0, st], [0.28, k1], [0.62, k2], [0.74, k2b], [0.86, k2], [1.0, k2]], progress)
		"win":
			var w := _with(st, {"Hips": V(0, -14, 0), "Chest": V(-6, 0, 0), "Head": V(-4, 10, 0), "_off": V(0, -0.10 + sin(t * 2.4) * 0.01, 0.0)})
			if style == "sword":
				w.merge({"RightUpperArm": V(-168, -6, 18), "RightLowerArm": V(-20, 0, 6), "RightHand": V(-84, 0, 0),
					"LeftUpperArm": V(-10, 10, -30), "LeftLowerArm": V(-90, 10, -8)}, true)
			else:
				w.merge({"RightUpperArm": V(-160, 0, 20), "RightLowerArm": V(-30, 0, 10), "RightHand": V(-90, 0, 0),
					"LeftUpperArm": V(-10, 10, -30), "LeftLowerArm": V(-90, 10, -8)}, true)
			return w
	return st


## No rig real a mão repousa alinhada ao antebraço. Poses antigas davam à mão um ângulo global independente
## (até 90 graus de flexão), o que dobrava a luva em "meia-lua". Aqui a mão passa a seguir o antebraço,
## com flexão de punho limitada (+-26 graus em X, +-14 em Y/Z).
static func _fix_wrists(pose: Dictionary) -> Dictionary:
	var r := pose.duplicate()
	for side in ["Left", "Right"]:
		var lw: String = side + "LowerArm"
		var hn: String = side + "Hand"
		if not pose.has(lw):
			continue
		var l: Vector3 = pose[lw]
		var h: Vector3 = pose.get(hn, l)
		var mx := 10.0 if side == "Right" else 26.0   # a mão direita empunha a espada: punho quase reto
		r[hn] = Vector3(l.x + clampf(h.x - l.x, -mx, mx), l.y + clampf(h.y - l.y, -10.0, 10.0), l.z + clampf(h.z - l.z, -10.0, 10.0))
	return r


## Converte pose (graus) em argumentos do PoseUtil.apply, somando movimento secundário
## (capa, cabelo, asa) a partir do tempo e da velocidade horizontal (vx no sentido do rosto).
static func to_apply(pose_in: Dictionary, t: float, speed: float, bones: Array) -> Dictionary:
	var pose := _fix_wrists(pose_in)
	var deltas := {}
	for key in pose:
		if key == "_off" or key == "_root":
			continue
		var v: Vector3 = pose[key]
		deltas[key] = PoseUtil.eul(v.x, v.y, v.z)
	var lag := clampf(speed * 260.0, -26.0, 26.0)  # >0: andando para frente => capa/cabelo vão para trás
	for i in range(1, 5):
		if bones.has("Cape_%d" % i):
			var amp := float(i) * 0.25
			deltas["Cape_%d" % i] = PoseUtil.eul(amp * (lag * 0.9 + 5.0 + sin(t * 2.2 + i) * 4.0), 0, sin(t * 1.7 + i * 0.7) * 2.0 * amp)
	for i in range(1, 4):
		if bones.has("Hair_back_%d" % i):
			deltas["Hair_back_%d" % i] = PoseUtil.eul(float(i) * 0.3 * (lag * 0.7 + 3.0 + sin(t * 2.0 + i) * 3.0), 0, 0)
	for i in range(1, 6):
		if bones.has("Braid_%d" % i):
			deltas["Braid_%d" % i] = PoseUtil.eul(float(i) * 0.25 * (lag * 0.5 + sin(t * 2.6 + i * 0.8) * 4.0), 0, sin(t * 2.1 + i) * 2.0)
	for i in range(1, 4):
		if bones.has("Wing_%d" % i):
			deltas["Wing_%d" % i] = PoseUtil.eul(sin(t * 3.0 + i) * 3.0, 0, sin(t * 3.0 + i * 0.6) * 5.0 * float(i))
	# "_root": rotação global aplicada a TODOS os ossos (queda, projeção); cada delta é absoluto.
	if pose.has("_root") and (pose["_root"] as Vector3) != Vector3.ZERO:
		var r: Vector3 = pose["_root"]
		var rb := PoseUtil.eul(r.x, r.y, r.z)
		for b in bones:
			if not (deltas.has(b) or STD.has(b)):
				continue
			deltas[b] = rb * (deltas[b] if deltas.has(b) else Basis.IDENTITY)
	return {"deltas": deltas, "offsets": {"Hips": pose.get("_off", Vector3.ZERO)}}
