extends RefCounted
## Ultimates da Marie: m1_veu, m2_ruptura, m3_diluvio. Mesma interface de Cinematics2 (funções puras de id, quadro).
## Dano e tempos de golpe vêm do JSON (Game/Data/Characters/marie.json); aqui só apresentação.
## Base canônica [C]: névoa carmesim, esfera escarlate, raio de névoa, Dagnus (adaga). Montagem das cenas = [A].
const AnimLibrary = preload("res://Game/Characters/AnimLibrary.gd")
const IDS := ["m1_veu", "m2_ruptura", "m3_diluvio"]
const M1_HITS := [120, 150, 180, 210, 270, 300, 370]
const M2_HITS := [110, 134, 158, 205, 320]
const M3_HITS := [140, 154, 168, 182, 196, 210, 224, 238, 285, 310, 370]
const RED := Color(0.95, 0.10, 0.20, 0.55)
const GLOW := Color(1.0, 0.38, 0.45, 0.9)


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


static func rad_deg(a: float) -> float:
	return a * 180.0 / PI


# ------------------------------------------------------------------ poses
static func fighter(id: String, role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var pose: Dictionary
	var off := Vector3.ZERO
	var face := 0
	var yaw := 0.0
	var inf := {"s": 0.4, "a": 0.3}
	match id:
		"m1_veu":
			if role == "attacker":
				if f < 40:
					pose = A.sample("idle", 0.0, t, style)
				elif f < 110:
					pose = A.sample("sp_aura_read", 0.5, t, style, inf)
				elif f < 235:
					var n := _n_before([120, 150, 180, 210], f + 12.0)
					var clips := ["light", "medium", "light", "heavy"]
					var k := clampi(n - 1, 0, 3)
					pose = A.sample(clips[k] if n > 0 else "light", clampf(0.5 + (f - [120, 150, 180, 210][k]) * 0.012, 0.0, 1.0), 0.0, style, inf)
					# a lâmina some na névoa e reaparece de lados alternados
					off.x = dir * (0.5 if k % 2 == 0 else 1.5) * _ss(_r(f, 100, 118))
					if k % 2 == 1:
						face = -dir
				elif f < 340:
					pose = A.sample("sp_aura_read", 0.6, t, style, inf)
					off.x = dir * 0.2
				else:
					pose = A.sample("heavy", lerpf(0.4, 1.0, _r(f, 340, 380)), t, style, {"s": 0.5, "a": 0.1})
					off.x = dir * 0.4
			else:
				pose = A.sample("block_stand", 0.5, 0.0 if f > 60 else t, style)
				if f >= 112 and f < 235:
					pose = A.sample("hit_light" if int(f / 6) % 2 == 0 else "hit_heavy", 0.45, t, style)
					off.x = dir * 0.06 * sin(f * 0.9)
				elif f >= 235 and f < 330:
					pose = A.sample("hit_heavy", 0.5, t, style)
					off.y = 0.9 * _ss(_r(f, 235, 275)) * (1.0 - _ss(_r(f, 305, 335)) * 0.9)
				elif f >= 330:
					pose = A.sample("hit_heavy", 0.95, t, style)
					off.x = dir * 2.4 * _ss(_r(f, 370, 395))
					off.y = sin(_r(f, 370, 398) * PI) * 0.6
		"m2_ruptura":
			if role == "attacker":
				if f < 90:
					pose = A.sample("sp_aura_read", 0.4, t, style, inf)
				elif f < 175:
					var n2 := _n_before([110, 134, 158], f + 12.0)
					var clips2 := ["light", "medium", "heavy"]
					var k2 := clampi(n2 - 1, 0, 2)
					pose = A.sample(clips2[k2] if n2 > 0 else "light", clampf(0.5 + (f - [110, 134, 158][k2]) * 0.012, 0.0, 1.0), 0.0, style, inf)
					off.x = dir * 0.6 * _ss(_r(f, 86, 106))
				elif f < 230:
					pose = A.sample("sp_lunge", clampf(_r(f, 185, 215), 0.0, 1.0), t, style, {"s": 0.3, "a": 0.4})
					off.x = dir * (0.6 + 0.5 * _ss(_r(f, 180, 205)))
				elif f < 300:
					pose = A.sample("idle", 0.0, t, style)
					off.x = dir * 1.1
				else:
					pose = A.sample("heavy", lerpf(0.3, 1.0, _r(f, 300, 335)), t, style, {"s": 0.5, "a": 0.1})
					off.x = dir * 1.1
			else:
				pose = A.sample("block_stand", 0.5, 0.0 if f > 60 else t, style)
				if f >= 110 and f < 205:
					pose = A.sample("hit_light" if int(f / 8) % 2 == 0 else "hit_heavy", 0.45, t, style)
				elif f >= 205 and f < 320:
					pose = A.sample("hit_heavy", 0.7, 0.0, style)
					off.x = dir * 0.3 * _ss(_r(f, 205, 215))
				elif f >= 320:
					pose = A.sample("hit_heavy", lerpf(0.5, 0.95, _r(f, 320, 340)), t, style)
					off.x = dir * (0.3 + 2.8 * _ss(_r(f, 320, 345)))
					off.y = sin(_r(f, 320, 348) * PI) * 0.9
		"m3_diluvio":
			if role == "attacker":
				var rise := _ss(_r(f, 20, 110)) * (1.0 - _ss(_r(f, 350, 385)))
				off.y = 1.3 * rise + 0.08 * sin(f * 0.12) * rise
				off.x = dir * 0.2 * rise
				if f < 30:
					pose = A.sample("idle", 0.0, t, style)
				elif f < 260:
					pose = A.sample("air", 0.3, t, style, {"s": 0.5, "a": 0.2})
				elif f < 335:
					pose = A.sample("sp_aura_read", 0.7, t, style, inf)
				else:
					pose = A.sample("heavy", lerpf(0.4, 1.0, _r(f, 340, 380)), t, style, {"s": 0.5, "a": 0.1})
			else:
				pose = A.sample("block_stand", 0.5, 0.0 if f > 60 else t, style)
				if f >= 140 and f < 260:
					pose = A.sample("hit_light" if int(f / 7) % 2 == 0 else "hit_heavy", 0.4, t, style)
				elif f >= 260 and f < 370:
					pose = A.sample("hit_heavy", 0.55, t, style)
					off.x = dir * 0.5 * _ss(_r(f, 285, 312))
				elif f >= 370:
					pose = A.sample("hit_heavy", 0.95, t, style)
					off.x = dir * (0.5 + 2.2 * _ss(_r(f, 370, 395)))
					off.y = sin(_r(f, 370, 398) * PI) * 0.7
	return {"pose": pose, "off": off, "face": face, "yaw": yaw}


# ------------------------------------------------------------------ câmera
static func camera(id: String, f: float, a_x: float, d_x: float, dir: int) -> Dictionary:
	var mid := (a_x + d_x) * 0.5
	var d := float(dir)
	match id:
		"m1_veu":
			if f < 40:
				return {"pos": Vector3(a_x + d * 1.0, 1.3, 3.4 - f * 0.01), "look": Vector3(a_x, 1.35, 0), "fov": 24.0, "roll": 0.0}
			if f < 110:
				return {"pos": Vector3(mid, 1.5, 6.5 - _r(f, 40, 110) * 2.2), "look": Vector3(mid, 1.3, 0), "fov": 28.0, "roll": 0.0}
			if f < 235:
				var k := clampi(_n_before([120, 150, 180, 210], f) - 1, 0, 3)
				var cams := [
					[Vector3(mid - d * 1.2, 1.2, 3.2), Vector3(d_x, 1.3, 0), 30.0, 4.0],
					[Vector3(d_x + d * 1.8, 1.6, 2.6), Vector3(d_x - d * 0.3, 1.3, 0), 30.0, -5.0],
					[Vector3(mid, 3.6, 3.6), Vector3(d_x, 1.2, 0), 30.0, 0.0],
					[Vector3(d_x - d * 0.4, 0.5, 2.4), Vector3(d_x, 1.5, 0), 26.0, 6.0]]
				var c: Array = cams[k]
				return {"pos": c[0], "look": c[1], "fov": c[2], "roll": c[3] * d}
			if f < 340:
				var ang := deg2rad_(lerpf(-50.0, 50.0, _ss(_r(f, 235, 340))))
				return {"pos": Vector3(d_x + sin(ang) * 4.2, 1.2 + 0.4 * _r(f, 235, 340), cos(ang) * 4.2), "look": Vector3(d_x, 1.5, 0), "fov": 32.0, "roll": 0.0}
			var k3 := _r(f, 340, 400)
			return {"pos": Vector3(mid + d * 1.0, 1.4 + k3 * 0.5, 4.6 + k3 * 4.0), "look": Vector3(mid + d * 1.2, 1.3, 0), "fov": 30.0, "roll": 0.0}
		"m2_ruptura":
			if f < 90:
				return {"pos": Vector3(a_x + d * 0.8, 1.0, 2.6 - _r(f, 0, 90) * 0.6), "look": Vector3(a_x + d * 0.4, 1.1, 0), "fov": 20.0, "roll": 0.0}
			if f < 175:
				var k4 := clampi(_n_before([110, 134, 158], f) - 1, 0, 2)
				var cams2 := [
					[Vector3(mid, 1.4, 3.0), Vector3(d_x, 1.3, 0), 28.0],
					[Vector3(mid - d * 0.8, 2.6, 3.4), Vector3(d_x, 1.2, 0), 28.0],
					[Vector3(d_x + d * 1.4, 0.7, 2.4), Vector3(d_x - d * 0.2, 1.4, 0), 24.0]]
				var c2: Array = cams2[k4]
				return {"pos": c2[0], "look": c2[1], "fov": c2[2], "roll": 0.0}
			if f < 235:
				return {"pos": Vector3(mid + d * 0.2, 1.3, 3.4 - _r(f, 175, 205) * 1.3), "look": Vector3(d_x, 1.3, 0), "fov": 22.0 - 4.0 * _r(f, 175, 205), "roll": 0.0}
			if f < 320:
				return {"pos": Vector3(mid, 1.5, 5.6 + _r(f, 235, 320) * 1.4), "look": Vector3(d_x - d * 0.2, 1.4, 0), "fov": 26.0, "roll": 3.0 * d * _r(f, 235, 320)}
			var k5 := _r(f, 320, 350)
			return {"pos": Vector3(mid, 1.6, 7.0 + k5 * 2.0), "look": Vector3(mid + d * 1.0, 1.4, 0), "fov": 30.0, "roll": 0.0}
		"m3_diluvio":
			if f < 110:
				return {"pos": Vector3(a_x + d * 0.8, 0.5 + _ss(_r(f, 20, 110)) * 0.9, 3.8), "look": Vector3(a_x, 0.8 + _ss(_r(f, 20, 110)) * 1.2, 0), "fov": 32.0, "roll": 0.0}
			if f < 260:
				return {"pos": Vector3(mid - d * 0.4, 1.5, 5.4), "look": Vector3(mid, 1.5, 0), "fov": 36.0, "roll": 3.0 * d}
			if f < 340:
				return {"pos": Vector3(a_x - d * 2.2, 1.6, 4.4), "look": Vector3(d_x, 1.4, 0), "fov": 30.0, "roll": 0.0}
			var k6 := _r(f, 340, 400)
			return {"pos": Vector3(mid + d * 1.5, 1.8 + k6, 6.5 + k6 * 3.0), "look": Vector3(mid + d * 1.5, 1.3, 0), "fov": 30.0, "roll": 0.0}
	return {"pos": Vector3(mid, 1.6, 8.0), "look": Vector3(mid, 1.4, 0), "fov": 30.0, "roll": 0.0}


static func deg2rad_(x: float) -> float:
	return x * PI / 180.0


# ------------------------------------------------------------------ mundo
static func world(id: String, f: float) -> Dictionary:
	var w := {"dark": 0.0, "flash": 0.0, "gold": 0.0, "sky": 0.0, "tint": Color(0, 0, 0, 0)}
	match id:
		"m1_veu":
			var on := _ss(_r(f, 0, 50)) * (1.0 - _ss(_r(f, 372, 398)))
			w["dark"] = 0.42 * on
			w["tint"] = Color(0.75, 0.04, 0.12, 0.34 * on)
			if f >= 370 and f < 380:
				w["flash"] = 0.8 * (1.0 - _r(f, 370, 380))
		"m2_ruptura":
			var on2 := _ss(_r(f, 0, 30)) * (1.0 - _ss(_r(f, 322, 346)))
			w["dark"] = 0.55 * on2
			w["tint"] = Color(0.6, 0.02, 0.1, 0.22 * on2)
			if f >= 205 and f < 210:
				w["flash"] = 0.4 * (1.0 - _r(f, 205, 210))
			if f >= 320 and f < 332:
				w["flash"] = 1.0 - _r(f, 320, 332)
		"m3_diluvio":
			var on3 := _ss(_r(f, 0, 60)) * (1.0 - _ss(_r(f, 372, 398)))
			w["dark"] = 0.5 * on3
			w["tint"] = Color(0.85, 0.08, 0.2, 0.28 * on3)
			if f >= 370 and f < 382:
				w["flash"] = 0.9 * (1.0 - _r(f, 370, 382))
	return w


# ------------------------------------------------------------------ efeitos contínuos
static func run_fx(id: String, f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var d := float(dir)
	var mid := (a_x + d_x) * 0.5
	match id:
		"m1_veu":
			# névoa carmesim sobe do chão e engole a arena
			if f >= 4 and f < 372 and f % 4 == 0:
				vfx.puff(Vector3(mid + randf_range(-3.0, 3.0), 0.15, randf_range(-0.8, 0.4)), Color(0.8, 0.05, 0.14, 0.28), 0.5, 1.9, 44, 0.012)
			if f >= 40 and f < 110 and f % 10 == 0:
				vfx.ring(Vector3(a_x, 0.06, 0.0), RED, 0.3, 3.6, 30)
			if f >= 100 and f < 120 and f % 3 == 0:
				vfx.burst(Vector3(a_x, 1.2, 0.2), GLOW, 3, 0.08, 18, 0.05)
			if f >= 230 and f < 340 and f % 12 == 0:
				var a := float(f) * 0.2
				vfx.glow_fx(Vector3(d_x + cos(a) * 1.2, 1.2 + sin(a * 1.3) * 0.4, 0.3), "star_04", GLOW, 0.7, 14, 1.3)
			if f == 340:
				vfx.ring(Vector3(mid, 1.2, 0.2), GLOW, 0.4, 5.0, 24, true)
		"m2_ruptura":
			if f >= 4 and f < 90 and f % 6 == 0:
				vfx.puff(Vector3(a_x + d * 0.4 + randf_range(-0.4, 0.4), 0.2 + randf() * 1.2, 0.1), Color(0.55, 0.02, 0.1, 0.35), 0.2, 0.9, 30, 0.006)
			if f >= 30 and f < 100 and f % 8 == 0:
				vfx.speed_lines(Vector3(a_x + d * 0.5, 1.1, 0.0), Color(1.0, 0.25, 0.3, 0.7), 2, 1.5, 18, true)
			if f >= 180 and f < 215 and f % 2 == 0:
				vfx.speed_lines(Vector3(a_x + d * 1.0, 1.1, 0), Color(1.0, 0.3, 0.35, 0.75), 2, 2.0, 10, false)
			if f >= 215 and f < 320 and f % 9 == 0:
				# rachadura de névoa crescendo em volta da vítima
				var a2 := float(f) * 0.9
				vfx.slash_arc(Vector3(d_x + cos(a2) * 0.7, 1.2 + sin(a2) * 0.6, 0.2), RED, rad_deg(a2), 1.2 + 0.01 * float(f - 215), 20, dir)
			if f >= 280 and f < 320 and f % 4 == 0:
				vfx.flare(Vector3(d_x + vic_off.x, 1.2 + vic_off.y, 0.3), GLOW, 0.6 + 0.04 * float(f - 280), 8)
			if f == 320:
				vfx.ring(Vector3(d_x, 1.2, 0.1), Color(1.0, 0.7, 0.75, 1.0), 0.4, 11.0, 32, true)
				vfx.ring(Vector3(d_x, 0.1, 0.1), RED, 0.5, 12.0, 40)
		"m3_diluvio":
			if f >= 20 and f < 130 and f % 5 == 0:
				vfx.ring(Vector3(a_x, 0.05, 0.0), RED, 0.3, 2.0 + 0.02 * float(f), 26)
				vfx.puff(Vector3(a_x + randf_range(-0.6, 0.6), 0.1, 0.0), Color(0.8, 0.05, 0.14, 0.3), 0.2, 0.8, 30, 0.01)
			# esferas escarlates se formam no alto e caem sobre a vítima
			if f >= 110 and f < 245 and f % 7 == 0:
				var x := d_x + randf_range(-1.0, 1.0)
				vfx.glow_fx(Vector3(x, 3.2, 0.3), "flare_01", GLOW, 0.9, 12, 1.4)
				vfx.speed_lines(Vector3(x, 2.0, 0.2), Color(1.0, 0.3, 0.35, 0.7), 2, 1.8, 10, true)
			if f >= 260 and f < 340 and f % 5 == 0:
				var p := Vector3(a_x + d * 0.9, 1.5 + off_y(a_x, f), 0.3)
				vfx.burst(p, GLOW, 3, 0.06, 16, 0.06)
			if f >= 280 and f < 330 and f % 2 == 0:
				var q := a_x + d * (0.9 + float(f % 10) * 0.5)
				vfx.flare(Vector3(q, 1.4, 0.3), Color(1.0, 0.45, 0.5, 0.9), 0.5, 6)
			if f == 370:
				vfx.ring(Vector3(d_x, 1.2, 0.1), Color(1.0, 0.7, 0.75, 1.0), 0.4, 9.0, 28, true)
				vfx.ring(Vector3(d_x, 0.1, 0.1), RED, 0.5, 10.0, 36)


static func off_y(_a_x: float, _f: int) -> float:
	return 0.0


# ------------------------------------------------------------------ efeitos por golpe (evento ult_hit)
static func on_hit(id: String, fx: String, f: int, vfx, v_x: float, a_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	match fx:
		"slash":
			var n := _n_before(M1_HITS if id == "m1_veu" else M2_HITS, float(f))
			var ang: float = [-35.0, 40.0, -70.0, 15.0, -10.0][clampi(n - 1, 0, 4)]
			vfx.slash_arc(p + Vector3(0, 0.1 * n - 0.2, 0), Color(1.0, 0.16, 0.24, 0.95), ang, 2.0, 22, dir)
			vfx.burst(p, GLOW, 8, 0.12, 14, 0.05)
			vfx.impact(p, "hit", dir, false, "marie")
		"stab":
			vfx.impact(p, "heavy", dir, true, "marie")
			vfx.burst(p, Color(1.0, 0.2, 0.28, 1.0), 14, 0.16, 18, 0.06)
			vfx.ring(p, GLOW, 0.2, 3.0, 16, true)
		"orb":
			vfx.impact(p, "hit", dir, false, "marie")
			vfx.burst(p, GLOW, 10, 0.1, 18, 0.07, 0.002)
			vfx.glow_fx(p, "flare_01", GLOW, 1.1, 8, 1.4)
		"beam":
			vfx.impact(p, "heavy", dir, true, "marie")
			vfx.ring(p, Color(1.0, 0.5, 0.55, 0.95), 0.3, 4.5, 18, true)
			vfx.burst(p, Color(1.0, 0.3, 0.38, 1.0), 16, 0.18, 20, 0.07)
		_:
			vfx.impact(p, "heavy", dir, true, "marie")
			vfx.ring(p, Color(1.0, 0.75, 0.8, 1.0), 0.3, 7.5, 24, true)
			vfx.flare(p, Color(1.0, 0.55, 0.6, 1.0), 4.0, 14)
			for k in 7:
				vfx.puff(p + Vector3(randf_range(-0.6, 0.6), randf_range(-0.8, 0.5), 0), Color(0.85, 0.06, 0.16, 0.32), 0.3, 1.6, 44, 0.01)
