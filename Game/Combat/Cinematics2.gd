extends RefCounted
## Ultimates 2: t1_veredito, t2_mare (Trinity), d2_arsenal, d3_inabalavel (Dan). Funções puras de (id, quadro).
## Descrições/classificação [C]/[A]/[O]: projeto "Propostas-03-Ultimates". Dano na simulação (JSON); aqui só apresentação.
const AnimLibrary = preload("res://Game/Characters/AnimLibrary.gd")
const IDS := ["t1_veredito", "t2_mare", "d2_arsenal", "d3_inabalavel"]
const T1_CUTS := [110, 126, 142, 158, 174, 190, 206]
const T2_HITS := [150, 170, 190, 210, 230, 250]
const D2_HITS := [44, 52, 60, 68, 112, 134, 156, 205, 262, 300]
const D3_HITS := [160, 182, 204, 228, 252, 278, 304]


static func _ss(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


static func _r(f: float, a: float, b: float) -> float:
	return clampf((f - a) / maxf(0.001, b - a), 0.0, 1.0)


static func _n_before(arr: Array, f: float) -> int:
	var n := 0
	for h in arr:
		if f >= h:
			n += 1
	return n


# ------------------------------------------------------------------ poses
static func fighter(id: String, role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var pose: Dictionary
	var off := Vector3.ZERO
	var face := 0
	var yaw := 0.0
	match id:
		"t1_veredito":
			if role == "attacker":
				if f < 40:
					pose = A.sample("idle", 0.0, t, style)
					pose["Head"] = (pose["Head"] as Vector3) + Vector3(26.0 * _ss(f / 30.0), 0, 0)
				elif f < 100:
					pose = A.sample("sp_aura_read", 0.5, t, style, {"s": 0.4, "a": 0.3})
				elif f < 250:
					var n := _n_before(T1_CUTS, f + 10.0)
					var clips := ["heavy", "light", "medium", "low", "heavy", "medium", "light"]
					var k := clampi(n - 1, 0, 6)
					pose = A.sample(clips[k] if n > 0 else "sp_aura_read", 0.72, 0.0, style, {"s": 0.4, "a": 0.3})
					off.x = dir * (0.25 + 0.1 * (k % 3)) if n > 0 else 0.0
				else:
					pose = A.sample("idle", 0.0, t, style)
					pose["Head"] = (pose["Head"] as Vector3) + Vector3(18, 0, 0)
					if f > 270:
						face = -dir
			else:
				var ft := 0.0 if f > 60 else t
				pose = A.sample("block_stand", 0.5, ft, style)
				if f >= 250:
					pose = A.sample("hit_heavy", lerpf(0.4, 0.95, _r(f, 250, 285)), t, style)
					off.x = dir * 0.7 * _ss(_r(f, 250, 290))
					off.y = sin(_r(f, 250, 300) * PI) * 0.5
		"t2_mare":
			if role == "attacker":
				if f < 100:
					pose = A.sample("sp_blade_zone", 0.5, t, style, {"s": 0.4, "a": 0.3})
				elif f < 260:
					pose = A.sample("sp_water_air", 0.35 + 0.1 * sin(t * 6.0), t, style, {"s": 0.4, "a": 0.3})
				elif f < 305:
					var k := _r(f, 260, 305)
					pose = A.sample("air", 0.3, t, style, {"s": 0.5, "a": 0.2})
					off.y = 2.4 * sin(k * PI) + 0.1
					yaw = 360.0 * _ss(k) * float(dir)
				elif f < 325:
					pose = A.sample("heavy", lerpf(0.2, 0.55, _r(f, 305, 325)), t, style, {"s": 0.5, "a": 0.1})
				else:
					pose = A.sample("heavy", lerpf(0.6, 1.0, _r(f, 330, 370)), t, style, {"s": 0.5, "a": 0.1})
			else:
				pose = A.sample("block_stand", 0.5, t, style)
				if f >= 50 and f < 130:
					pose = A.sample("hit_light", 0.4, t, style)
				elif f >= 130 and f < 325:
					pose = A.sample("hit_heavy", 0.5, t, style)
					var ang := (f - 130.0) * 0.07
					off.x = dir * 0.9 * sin(ang) * (1.0 - _r(f, 270, 325) * 0.7)
					off.y = lerpf(0.0, 1.0, _ss(_r(f, 130, 170))) * (1.0 - _ss(_r(f, 270, 325)) * 0.9) + 0.1 * sin(ang * 2.0)
					yaw = (f - 130.0) * 9.0
				elif f >= 325:
					pose = A.sample("hit_heavy", 0.95, t, style)
					off.x = dir * 2.8 * _ss(_r(f, 325, 362))
					off.y = sin(_r(f, 325, 360) * PI) * 0.8
		"d2_arsenal":
			var hitsx: float = 0.0
			if role == "attacker":
				if f < 36:
					pose = A.sample("intro", 0.0, t, style)
				elif f < 100:
					pose = A.sample("sp_darts", fmod((f - 36.0) / 8.0, 1.0), t, style, {"s": 0.4, "a": 0.3})
				elif f < 170:
					var i := _n_before([112, 134, 156], f + 18.0)
					var clip: String = ["light", "light", "medium", "heavy"][clampi(i, 0, 3)]
					pose = A.sample(clip, clampf(0.55 + (f - [0, 112, 134, 156][clampi(i, 0, 3)]) * 0.012, 0.0, 1.0), t, style, {"s": 0.4, "a": 0.3})
				elif f < 230:
					pose = A.sample("sp_steam", _r(f, 170, 230), t, style, {"s": 0.4, "a": 0.3})
				elif f < 262:
					pose = A.sample("sp_wing_dash", _r(f, 230, 262), t, style, {"s": 0.3, "a": 0.4})
					off.x = dir * 1.3 * _ss(_r(f, 230, 258))
				elif f < 300:
					pose = A.sample("sp_dive", 0.6, t, style, {"s": 0.2, "a": 0.6}) if f < 275 else A.sample("heavy", lerpf(0.2, 0.5, _r(f, 275, 300)), t, style, {"s": 0.5, "a": 0.1})
					off.x = dir * 1.3
				else:
					pose = A.sample("heavy", lerpf(0.6, 1.0, _r(f, 304, 340)), t, style, {"s": 0.5, "a": 0.1})
					off.x = dir * 1.3
			else:
				pose = A.sample("block_stand", 0.5, t, style)
				if f >= 44 and f < 205:
					pose = A.sample("hit_light" if int(f / 8) % 2 == 0 else "hit_heavy", 0.4, t, style)
					var bump := 0.0
					for h in D2_HITS:
						if f >= h and f < h + 8 and h < 205:
							bump = 0.08
					off.x = dir * bump
				if f >= 205:
					pose = A.sample("hit_heavy", 0.6 + 0.3 * _r(f, 205, 240), t, style)
					off.x = dir * (2.2 * _ss(_r(f, 205, 238)) + 0.5 * _ss(_r(f, 300, 330)))
					off.y = sin(_r(f, 205, 240) * PI) * 0.5
		"d3_inabalavel":
			var drag := 0.0
			var nh := _n_before(D3_HITS, f)
			drag = 0.35 * float(nh) * 1.0
			if f >= 160:
				drag += 0.0
			if role == "attacker":
				if f < 130:
					pose = A.sample("ult_d3", 1.0, t, style)
					pose["_off"] = (pose.get("_off", Vector3.ZERO) as Vector3)
				elif f < 160:
					pose = A.sample("heavy", 0.25 * _r(f, 130, 160), t, style, {"s": 0.5, "a": 0.1})
				elif f < 340:
					var clips := ["light", "medium", "heavy", "air", "medium", "heavy", "heavy"]
					var k := clampi(nh - 1, 0, 6)
					var hf: float = float(D3_HITS[k])
					pose = A.sample(clips[k] if nh > 0 else "light", clampf(0.5 + (f - hf) * 0.012, 0.0, 1.0), t, style, {"s": 0.4, "a": 0.3})
					if f + 18.0 >= D3_HITS[mini(nh, 6)] and nh < 7:
						var nk := nh
						pose = A.sample(clips[nk], clampf(0.55 + (f + 18.0 - float(D3_HITS[nk])) * 0.012, 0.0, 1.0), t, style, {"s": 0.4, "a": 0.3})
				off.x = dir * drag
				if f >= 304:
					off.x = dir * (drag + 0.0)
			else:
				if f < 130:
					pose = A.sample("heavy", 0.7, 0.0, style, {"s": 0.4, "a": 0.3})
				elif f < 160:
					pose = A.sample("hit_light", 0.5, t, style)
				else:
					pose = A.sample("hit_heavy" if nh % 2 == 0 else "hit_light", 0.5, t, style)
				off.x = dir * (drag + 1.0 - 1.0) + (0.0)
				if f >= 304:
					pose = A.sample("hit_heavy", 0.95, t, style)
					off.x = dir * (drag + 2.6 * _ss(_r(f, 304, 336)))
					off.y = sin(_r(f, 304, 336) * PI) * 0.7
	return {"pose": pose, "off": off, "face": face, "yaw": yaw}


# ------------------------------------------------------------------ câmera
static func camera(id: String, f: float, a_x: float, d_x: float, dir: int) -> Dictionary:
	var mid := (a_x + d_x) * 0.5
	var d := float(dir)
	match id:
		"t1_veredito":
			if f < 40:
				return {"pos": Vector3(a_x + d * 1.0, 1.4, 3.6 - f * 0.01), "look": Vector3(a_x, 1.45, 0), "fov": 22.0, "roll": 0.0}
			if f < 110:
				return {"pos": Vector3(mid, 1.5, 4.6 - _r(f, 40, 110) * 1.2), "look": Vector3(mid, 1.4, 0), "fov": 24.0, "roll": 0.0}
			if f < 250:
				var k := clampi(_n_before(T1_CUTS, f + 0.0) - 1, 0, 6)
				var cams := [
					[Vector3(mid, 1.4, 3.6), Vector3(mid, 1.35, 0), 28.0],
					[Vector3(mid - d * 1.0, 4.2, 4.2), Vector3(mid, 1.2, 0), 30.0],
					[Vector3(mid + d * 1.6, 0.3, 3.0), Vector3(mid, 1.5, 0), 30.0],
					[Vector3(d_x + d * 1.7, 1.5, 2.2), Vector3(d_x - d * 0.4, 1.4, 0), 30.0],
					[Vector3(mid, 1.4, 2.3), Vector3(mid, 1.4, 0), 18.0],
					[Vector3(a_x + d * 0.9, 1.1, 1.8), Vector3(a_x + d * 0.5, 1.1, 0), 18.0],
					[Vector3(mid, 2.0, 9.0), Vector3(mid, 1.3, 0), 26.0]]
				var c: Array = cams[k]
				return {"pos": c[0], "look": c[1], "fov": c[2], "roll": 0.0}
			var k2 := _r(f, 250, 330)
			return {"pos": Vector3(mid, 1.6, 7.0 + k2 * 2.0), "look": Vector3(mid, 1.4, 0), "fov": 28.0, "roll": 0.0}
		"t2_mare":
			if f < 50:
				return {"pos": Vector3(a_x + d * 1.0, 0.25, 3.4), "look": Vector3(a_x + d * 0.6, 0.7, 0), "fov": 34.0, "roll": 0.0}
			if f < 150:
				var ang := deg2rad_(lerpf(-70.0, 70.0, _ss(_r(f, 50, 150))))
				return {"pos": Vector3(d_x + sin(ang) * 4.8, 0.9, cos(ang) * 4.8), "look": Vector3(d_x, 1.1, 0), "fov": 34.0, "roll": 0.0}
			if f < 260:
				return {"pos": Vector3(mid - d * 1.5, 1.4, 5.2), "look": Vector3(mid, 1.5, 0), "fov": 32.0, "roll": 5.0 * d}
			if f < 325:
				var y := 2.4 * sin(_r(f, 260, 305) * PI)
				return {"pos": Vector3(mid - d * 1.0, 1.5 + y * 0.6, 6.0), "look": Vector3(mid, 1.4 + y * 0.7, 0), "fov": 30.0, "roll": 0.0}
			var k3 := _r(f, 325, 370)
			return {"pos": Vector3(mid + d * 2.0, 1.0 + k3 * 0.6, 8.5 + k3 * 3.0), "look": Vector3(mid + d * 2.0, 1.3, 0), "fov": 30.0, "roll": 0.0}
		"d2_arsenal":
			if f < 36:
				return {"pos": Vector3(a_x + d * 0.5, 1.3, 2.2), "look": Vector3(a_x, 1.3, 0), "fov": 22.0, "roll": 0.0}
			var shot := int(f / 12.0)
			if f < 100:
				var opts := [[Vector3(a_x + d * 0.9, 1.25, 1.7), Vector3(a_x + d * 0.5, 1.2, 0), 20.0], [Vector3(d_x, 0.35, 2.6), Vector3(d_x, 0.5, 0), 26.0],
					[Vector3(mid, 1.5, 3.4), Vector3(d_x, 1.5, 0), 26.0], [Vector3(mid, 1.5, 7.0), Vector3(mid, 1.3, 0), 30.0]]
				var o: Array = opts[shot % 4]
				return {"pos": o[0], "look": o[1], "fov": o[2], "roll": 0.0}
			if f < 170:
				var opts2 := [[Vector3(a_x + d * 0.7, 1.2, 1.6), Vector3(a_x + d * 0.5, 1.15, 0), 18.0], [Vector3(mid, 1.4, 3.0), Vector3(mid, 1.35, 0), 26.0], [Vector3(mid + d * 1.2, 1.2, 2.4), Vector3(mid, 1.3, 0), 26.0]]
				var o2: Array = opts2[(shot) % 3]
				return {"pos": o2[0], "look": o2[1], "fov": o2[2], "roll": 0.0}
			if f < 205:
				return {"pos": Vector3(a_x + d * 0.4, 1.0, 1.7), "look": Vector3(a_x + d * 0.5, 1.0, 0), "fov": 22.0, "roll": 0.0}
			if f < 262:
				return {"pos": Vector3(mid + d * 0.5, 1.4, 7.0), "look": Vector3(mid + d * 0.8, 1.2, 0), "fov": 32.0, "roll": 0.0}
			if f < 300:
				return {"pos": Vector3(mid, 1.2, 3.4), "look": Vector3(mid + d * 0.3, 1.2, 0), "fov": 26.0, "roll": 0.0}
			var k4 := _r(f, 300, 340)
			return {"pos": Vector3(mid + d * 0.8, 1.2 + k4 * 0.6, 4.0 + k4 * 4.5), "look": Vector3(mid + d * 0.8, 1.2, 0), "fov": 28.0, "roll": 0.0}
		"d3_inabalavel":
			var sh := Vector3(sin(f * 0.9) * 0.025, sin(f * 1.3) * 0.02, 0)
			if f < 130:
				return {"pos": Vector3(a_x - d * 0.7, 0.45, 3.0) + sh, "look": Vector3(a_x + d * 0.4, 1.3, 0), "fov": 28.0, "roll": 0.0}
			if f < 160:
				return {"pos": Vector3(a_x + d * 0.3, 1.2, 1.9) + sh * 0.3, "look": Vector3(a_x + d * 0.6, 1.2, 0), "fov": 16.0, "roll": 0.0}
			if f < 304:
				var cx := a_x + d * (0.35 * float(_n_before(D3_HITS, f))) + d * 0.5
				return {"pos": Vector3(cx - d * 0.8, 0.8, 3.4) + sh, "look": Vector3(cx + d * 0.3, 1.25, 0), "fov": 28.0, "roll": 2.0 * d}
			var k5 := _r(f, 304, 340)
			var cx2 := a_x + d * (0.35 * 7.0 + 0.5)
			return {"pos": Vector3(cx2 + d * 0.5, 1.2 + k5 * 0.5, 5.0 + k5 * 4.0), "look": Vector3(cx2 + d * 1.2, 1.2, 0), "fov": 30.0, "roll": 0.0}
	return {"pos": Vector3(mid, 1.6, 10.0), "look": Vector3(mid, 1.5, 0), "fov": 30.0, "roll": 0.0}


static func deg2rad_(x: float) -> float:
	return x * PI / 180.0


# ------------------------------------------------------------------ mundo
static func world(id: String, f: float) -> Dictionary:
	var w := {"dark": 0.0, "flash": 0.0, "gold": 0.0, "sky": 0.0, "tint": Color(0, 0, 0, 0)}
	match id:
		"t1_veredito":
			var on := _ss(_r(f, 0, 40)) * (1.0 - _ss(_r(f, 252, 290)))
			w["dark"] = 0.35 * on
			w["tint"] = Color(0.62, 0.55, 0.85, 0.30 * on)
			if f >= 250 and f < 262:
				w["flash"] = 1.0 - _r(f, 250, 262)
		"t2_mare":
			var on2 := _ss(_r(f, 5, 50)) * (1.0 - _ss(_r(f, 330, 365)))
			w["dark"] = 0.3 * on2
			w["tint"] = Color(0.1, 0.65, 0.8, 0.20 * on2)
			if f >= 325 and f < 333:
				w["flash"] = 0.7 * (1.0 - _r(f, 325, 333))
		"d2_arsenal":
			var on3 := _ss(_r(f, 0, 20)) * (1.0 - _ss(_r(f, 300, 335)))
			w["dark"] = 0.3 * on3
			w["tint"] = Color(0.9, 0.7, 0.3, 0.10 * on3)
			if f >= 300 and f < 308:
				w["flash"] = 0.75 * (1.0 - _r(f, 300, 308))
		"d3_inabalavel":
			var pulse := 0.5 + 0.5 * sin(f * 0.35)
			var heat := (1.0 - _ss(_r(f, 120, 135))) * _ss(_r(f, 0, 15))
			w["tint"] = Color(1.0, 0.38, 0.1, (0.14 + 0.06 * pulse) * heat)
			var sil := _ss(_r(f, 130, 140)) * (1.0 - _ss(_r(f, 156, 166)))
			w["dark"] = 0.55 * sil
			if f >= 304 and f < 312:
				w["flash"] = 0.6 * (1.0 - _r(f, 304, 312))
	return w


# ------------------------------------------------------------------ efeitos contínuos
static func run_fx(id: String, f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var d := float(dir)
	var mid := (a_x + d_x) * 0.5
	match id:
		"t1_veredito":
			var vio := Color(0.75, 0.65, 1.0, 0.75)
			if f >= 20 and f < 110 and f % 5 == 0:
				vfx.speed_lines(Vector3(a_x, 1.2, 0), vio, 2, 1.8, 24, true)
				vfx.speed_lines(Vector3(d_x, 1.2, 0), vio, 2, 1.8, 24, true)
			if f == 70:
				vfx.ring(Vector3(mid, 1.3, 0.1), vio, 0.2, 2.6, 30, true)
			if f >= 40 and f < 110 and f % 6 == 0:
				vfx.burst(Vector3(mid + randf_range(-0.6, 0.6), 1.2, 0.1), Color(1, 1, 1, 0.8), 1, 0.0, 30, 0.04)
		"t2_mare":
			var cy := Color(0.35, 0.85, 1.0, 0.55)
			if f >= 8 and f < 60 and f % 8 == 0:
				vfx.ring(Vector3(a_x + d * 0.6, 0.05, 0.0), cy, 0.2, 2.2, 28)
				vfx.puff(Vector3(a_x + d * 0.6 + randf_range(-1, 1), 0.1, 0), cy, 0.1, 0.5, 26)
			if f >= 60 and f <= 100 and f % 8 == 0:
				for k in 5:
					var a := float(k) / 5.0 * TAU + float(f) * 0.1
					vfx.slash_arc(Vector3(d_x + cos(a) * 0.9, 1.1 + sin(a) * 0.5, 0.2), cy, rad_deg(a), 1.4, 30, dir)
			if f >= 130 and f < 325 and f % 3 == 0:
				vfx.puff(Vector3(d_x + vic_off.x, 0.6 + vic_off.y, 0.1), Color(0.35, 0.85, 1.0, 0.25), 0.1, 0.5, 18)
			if f >= 130 and f < 270 and f % 14 == 0:
				vfx.ring(Vector3(d_x + vic_off.x, 0.8 + vic_off.y, 0), cy, 0.3, 1.8, 20)
			if f >= 305 and f < 325:
				vfx.burst(Vector3(a_x + d * 0.8, 1.6, 0.3), Color(0.7, 1.0, 1.0, 0.9), 2, 0.05, 20, 0.06)
			if f >= 325 and f < 350:
				var x := a_x + d * float(f - 325) * 0.6
				for k in 3:
					vfx.puff(Vector3(x + randf_range(-0.4, 0.4), randf_range(0.2, 1.6), randf_range(-0.3, 0.3)), Color(0.5, 0.92, 1.0, 0.22), 0.4, 1.4, 22, 0.01)
				vfx.burst(Vector3(x, 0.8, 0.3), Color(0.85, 1.0, 1.0, 0.9), 4, 0.1, 24, 0.07, 0.003)
			if f == 325:
				vfx.ring(Vector3(a_x + d * 1.0, 0.1, 0), Color(0.6, 0.95, 1.0, 0.9), 0.5, 13.0, 40)
		"d2_arsenal":
			if f == 6:
				vfx.burst(Vector3(a_x, 1.3, 0.3), Color(0.95, 0.8, 0.4, 0.9), 8, 0.06, 20, 0.05)
			if f >= 205 and f < 240 and f % 3 == 0:
				for k in 3:
					vfx.puff(Vector3(d_x + d * 2.2 * _ss(_r(float(f), 205, 238)) * 0.5, 0.5 + randf() * 0.8, randf_range(-0.2, 0.2)), Color(0.95, 0.98, 1.0, 0.25), 0.3, 1.3, 36, 0.012)
			if f >= 230 and f < 262 and f % 2 == 0:
				vfx.speed_lines(Vector3(a_x + d * 1.0, 1.0, 0), Color(1.0, 0.85, 0.5, 0.7), 2, 2.0, 10, false)
		"d3_inabalavel":
			if f < 130 and f % 3 == 0:
				vfx.burst(Vector3(a_x + randf_range(-0.4, 0.4), 0.1, 0.1), Color(1.0, 0.5, 0.15, 0.9), 2, 0.02, 40, 0.05, -0.001, Vector3(0, 0.03, 0))
			if f < 130 and f % 10 == 0:
				vfx.puff(Vector3(a_x + d * 0.3, 0.1, 0.1), Color(0.45, 0.4, 0.38, 0.5), 0.2, 1.0, 30, 0.006)
			if f >= 12 and f < 130 and f % 12 == 0:
				vfx.ring(Vector3(a_x + d * 0.8, 1.2, 0.2), Color(1.0, 0.5, 0.2, 0.5), 0.3, 1.2 + 0.5 * float(f) / 130.0, 14, true)
			if f >= 130 and f < 160 and f % 4 == 0:
				vfx.flare(Vector3(a_x + d * 0.7, 1.2, 0.3), Color(1.0, 0.3, 0.15, 0.8), 0.7 + float(f - 130) * 0.03, 8)
			if f == 20 or f == 60 or f == 100:
				vfx.decal(Vector3(a_x - d * 0.1, 0, 0), Color(0.05, 0.04, 0.04, 0.8), 0.5, 400)


static func rad_deg(a: float) -> float:
	return a * 180.0 / PI


# ------------------------------------------------------------------ efeitos por golpe (evento ult_hit)
static func on_hit(id: String, fx: String, f: int, vfx, v_x: float, a_x: float, dir: int, vic_y: float) -> void:
	var d := float(dir)
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	match id:
		"t1_veredito":
			if fx == "tick":
				var n := _n_before(T1_CUTS, float(f))
				var ang: float = [-40.0, 30.0, -70.0, 60.0, 5.0, -20.0, 80.0][clampi(n - 1, 0, 6)]
				vfx.slash_arc(p + Vector3(0, 0.1 * n - 0.3, 0), Color(1, 1, 1, 0.95), ang, 2.0, 260 - f + 20, dir)
				vfx.burst(p, Color(0.85, 0.75, 1.0, 0.9), 4, 0.04, 14, 0.04)
			else:
				for k in 7:
					vfx.burst(p + Vector3(randf_range(-0.2, 0.2), randf_range(-0.5, 0.5), 0), Color(1, 1, 1, 1), 8, 0.14, 26, 0.06)
				vfx.ring(p, Color(0.85, 0.8, 1.0, 0.95), 0.3, 6.0, 20, true)
				vfx.impact(p, "heavy", dir, true)
		"t2_mare":
			vfx.impact(p, "hit" if fx == "tick" else "heavy", dir, fx != "tick")
			vfx.burst(p, Color(0.5, 0.9, 1.0, 0.9), 8 if fx == "tick" else 24, 0.1, 24, 0.06, 0.003)
			if fx == "final":
				vfx.ring(p, Color(0.8, 1.0, 1.0, 1.0), 0.3, 7.0, 24, true)
		"d2_arsenal":
			match fx:
				"dart":
					var q := Vector3(v_x + randf_range(-0.2, 0.2), 0.2 if (f / 8) % 2 == 0 else 1.6, 0.4)
					vfx.burst(q, Color(1.0, 0.75, 0.3, 1.0), 10, 0.09, 14, 0.06, 0.003)
					vfx.puff(q, Color(0.4, 0.38, 0.38, 0.6), 0.1, 0.6, 22, 0.008)
					vfx.flare(q, Color(1.0, 0.9, 0.6, 0.9), 0.9, 6)
					vfx.decal(Vector3(v_x, 0, 0), Color(0.05, 0.04, 0.04, 0.8), 0.35, 500)
				"blade":
					vfx.slash_arc(p, Color(0.9, 0.95, 1.0, 0.95), [-30.0, 25.0, -60.0][clampi(_n_before([112, 134, 156], float(f)) - 1, 0, 2)], 1.8, 20, dir)
					vfx.burst(p, Color(1.0, 0.9, 0.6, 1.0), 10, 0.12, 14, 0.04)
				"steam":
					for k in 5:
						vfx.puff(p + Vector3(randf_range(-0.4, 0.4), randf_range(-0.6, 0.6), 0), Color(0.97, 0.98, 1.0, 0.3), 0.3, 1.5, 50, 0.01)
					vfx.ring(p, Color(1, 1, 1, 0.7), 0.3, 4.0, 18, true)
					vfx.impact(p, "heavy", dir, true)
				"kick":
					vfx.impact(p, "heavy", dir, true)
					vfx.ring(p, Color(1.0, 0.85, 0.5, 0.9), 0.3, 3.0, 16, true)
				_:
					vfx.impact(p, "heavy", dir, true)
					vfx.ring(p, Color(1.0, 0.95, 0.85, 1.0), 0.3, 6.5, 22, true)
					vfx.flare(p, Color(1.0, 0.9, 0.7, 1.0), 4.0, 14)
					for k in 6:
						vfx.puff(p + Vector3(randf_range(-0.5, 0.5), randf_range(-0.8, 0.4), 0), Color(0.95, 0.97, 1.0, 0.3), 0.3, 1.4, 40, 0.01)
		"d3_inabalavel":
			vfx.impact(p, "heavy" if fx != "punch" else "hit", dir, fx != "punch")
			vfx.burst(p, Color(1.0, 0.55, 0.2, 1.0), 8, 0.1, 18, 0.05, 0.002)
			vfx.puff(Vector3(v_x, 0.15, 0.2), Color(0.5, 0.45, 0.42, 0.6), 0.2, 1.0, 26, 0.006)
			if fx == "final":
				vfx.ring(p, Color(1.0, 0.6, 0.25, 1.0), 0.3, 7.0, 24, true)
				vfx.flare(p, Color(1.0, 0.8, 0.5, 1.0), 4.0, 14)
