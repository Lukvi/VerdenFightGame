extends RefCounted
## Direção das ultimates cinemáticas: funções puras de (id, quadro) -> pose/câmera/mundo/efeitos.
## O dano é decidido na simulação (FightSim._tick_cine); aqui só há apresentação.
## Implementadas: t3_luz (Luz que Rompe a Escuridão, Trinity) e d1_asas (Asas de Mubarak, Dan).
## Descrição, referências canônicas e classificação [C]/[A]/[O]: Documentation/Propostas/03-Ultimates.md.
const AnimLibrary = preload("res://Game/Characters/AnimLibrary.gd")
const Vfx3D = preload("res://Game/VFX/Vfx3D.gd")
const C2 = preload("res://Game/Combat/Cinematics2.gd")
const C3 = preload("res://Game/Combat/Cinematics3.gd")
const C4 = preload("res://Game/Combat/Cinematics4.gd")
const C5 = preload("res://Game/Combat/Cinematics5.gd")
const C6 = preload("res://Game/Combat/Cinematics6.gd")
const CG = preload("res://Game/Combat/CinematicsGeneric.gd")   # fallback genérico para ids sem coreografia própria
const C7 = preload("res://Game/Combat/Cinematics7.gd")   # ultimates com mecânica própria (escritas à mão)

## true se o id tem coreografia própria (as 7 classes C2..C7 ou as duas ultimates deste arquivo)
static func is_known(id: String) -> bool:
	return id in ["t3_luz", "d1_asas"] or id in C2.IDS or id in C3.IDS or id in C4.IDS or id in C5.IDS or id in C6.IDS or id in C7.IDS


## Garante coreografia para qualquer id: se for desconhecido, registra o fallback genérico com a paleta do lutador.
static func ensure(id: String, total: int, hits: Array, c1: Color, c2: Color) -> void:
	if not is_known(id) and not CG.handles(id):
		CG.register(id, total, hits, c1, c2)


const T3_HITS := [150, 186, 222]
const D1_HITS := [170, 230, 290]


static func _ss(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


static func _rng(f: float, a: float, b: float) -> float:
	return clampf((f - a) / maxf(0.001, b - a), 0.0, 1.0)


static func _strike_p(f: float, hf: float) -> float:
	return clampf(0.55 + (f - hf) * 0.012, 0.0, 1.0)


# ============================================================================ poses
## Retorna {pose, off(Vector3 mundo), face(int: 0 = não altera)}
## Forma animal do atacante (Caesar) em cada frame da cena: 0 = humano, 1 = Pantera Dourada, 2 = Ave Dourada.
static func morph(id: String, f: float) -> int:
	if id in C7.IDS:
		return C7.morph(id, f)
	if id in C5.IDS:
		return C5.morph(id, f)
	return 0


## Janelas [início, fim, forma] do atacante (Caesar) e pulso de golpe da fera, para FighterView3D.
static func morph_windows(id: String) -> Array:
	if id in C7.IDS:
		return C7.windows(id)
	return C5.MORPH.get(id, [])


static func strike_pulse(id: String, f: float) -> float:
	if id in C7.IDS:
		return C7.strike_pulse(id, f)
	return C5.strike_pulse(id, f)


static func fighter(id: String, role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	if CG.handles(id):
		return CG.fighter(id, role, f, t, style, dir)
	if id in C7.IDS:
		return C7.fighter(id, role, f, t, style, dir)
	if id in C6.IDS:
		return C6.fighter(id, role, f, t, style, dir)
	if id in C5.IDS:
		return C5.fighter(id, role, f, t, style, dir)
	if id in C4.IDS:
		return C4.fighter(id, role, f, t, style, dir)
	if id in C3.IDS:
		return C3.fighter(id, role, f, t, style, dir)
	if id in C2.IDS:
		return C2.fighter(id, role, f, t, style, dir)
	match id:
		"t3_luz":
			return _t3_fighter(role, f, t, style, dir)
		"d1_asas":
			return _d1_fighter(role, f, t, style, dir)
	return {"pose": AnimLibrary.sample("idle", 0.0, t, style), "off": Vector3.ZERO, "face": 0}


static func _t3_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var info := {"s": 0.45, "a": 0.2}
	if role == "victim":
		var pose: Dictionary = A.sample("block_stand", 0.5, t, style)
		var off := Vector3.ZERO
		var pushed := 0.0
		for h in T3_HITS:
			if f >= h:
				pushed += 0.16
		if f >= 150:
			pose = A.sample("hit_light", 0.4, t, style)
		if f >= 222:
			pose = A.sample("hit_heavy", 0.5, t, style)
		off.x = dir * pushed * (1.0 - _rng(f, 330, 372))
		if f >= 260 and f < 372:
			off.y = 0.12 + sin(t * 3.0) * 0.03
		if f >= 372:
			pose = A.sample("hit_heavy", 0.9, t, style)
			var k := _rng(f, 372, 400)
			off.y = sin(k * PI) * 0.7
		return {"pose": pose, "off": off, "face": 0}
	# atacante (espada)
	var pose: Dictionary
	var off := Vector3.ZERO
	if f < 150 - 18:
		pose = A.sample("heavy", 0.40, t, style, {"s": 0.5, "a": 0.1})
		var sh := sin(t * 38.0) * 0.6 * _rng(f, 40, 140)
		pose["Chest"] = (pose["Chest"] as Vector3) + Vector3(sh, 0, 0)
	elif f < 260:
		var clip := "light"
		var hf := 150.0
		if f >= (T3_HITS[1] - 18) and f < (T3_HITS[2] - 18):
			clip = "medium"
			hf = T3_HITS[1]
		elif f >= (T3_HITS[2] - 18):
			clip = "heavy"
			hf = T3_HITS[2]
		pose = A.sample(clip, _strike_p(f, hf), t, style, info)
		off.x = dir * 0.15
	elif f < 340:
		var k := _rng(f, 260, 340)
		pose = A.sample("air", 0.12 + 0.3 * k, t, style, {"s": 0.5, "a": 0.2})
		off.y = 3.1 * sin(k * PI) * 0.95 + 0.15
		pose["_root"] = Vector3(0, 0, 0)
	elif f < 372:
		var k2 := _rng(f, 340, 372)
		pose = A.sample("heavy", lerpf(0.30, 0.6, _ss(k2)), t, style, {"s": 0.5, "a": 0.1})
		off.y = lerpf(0.5, 0.0, k2 * k2)
		off.x = dir * 0.15
	else:
		pose = A.sample("heavy", lerpf(0.62, 1.0, _rng(f, 380, 420)), t, style, {"s": 0.5, "a": 0.1})
		off.x = dir * 0.15
	var face := 0
	return {"pose": pose, "off": off, "face": face, "yaw": (360.0 * _ss(_rng(f, 268, 322)) if f >= 260 and f < 340 else 0.0) * float(dir)}


## Posição de Dan durante a ultimate (offset mundo relativo ao ponto de origem do atacante).
## Fases: wings -> rise (com a vítima) -> carry -> 3x (climb/dive/pass) -> moon -> final -> land.
static func _d1_dan(f: float, dir: int) -> Dictionary:
	var gapx := dir * 1.0
	var top := 10.0
	var yh := 6.8
	var y := 0.0
	var x := 0.0
	var face := dir
	var kind := "wings"
	if f < 42:
		kind = "wings"
	elif f < 100:
		kind = "rise"
		y = 8.0 * _ss(_rng(f, 42, 100))
	elif f < 130:
		kind = "carry"
		y = lerpf(8.0, top, _ss(_rng(f, 100, 130)))
	elif f < 330:
		kind = "climb"
		var idx := 0
		for i in 3:
			if f >= D1_HITS[i] - 12:
				idx = i
		var hf := float(D1_HITS[idx])
		var side := 1.0 if idx % 2 == 0 else -1.0
		var xs := gapx + dir * side * 3.2
		var xe := gapx - dir * side * 3.2
		var ytop := 14.4 if idx == 2 else top
		face = -int(side) * dir
		if f < hf - 12:
			# só ocorre antes do primeiro mergulho
			x = lerpf(gapx, xs, _ss(_rng(f, 130, hf - 12)))
			y = top
		elif f < hf:
			var kd := _rng(f, hf - 12, hf)
			y = lerpf(top, yh, kd * kd)
			x = lerpf(xs, gapx, kd)
			kind = "dive"
		elif f < hf + 40:
			var kp := _ss(_rng(f, hf, hf + 40))
			y = lerpf(yh, ytop, kp)
			x = lerpf(gapx, xe, kp)
			kind = "pass"
		else:
			x = xe
			y = top
	elif f < 362:
		kind = "moon"
		var xe2 := gapx - dir * 3.2
		x = lerpf(xe2, gapx, _ss(_rng(f, 330, 350)))
		y = lerpf(14.4, 14.8, _rng(f, 330, 362))
	elif f < 385:
		kind = "final"
		var k3 := _rng(f, 362, 385)
		y = lerpf(14.8, 0.0, k3 * k3)
		x = gapx - dir * 0.15
	else:
		kind = "land"
		x = gapx - dir * 0.15
	return {"y": y, "x": x, "kind": kind, "face": face}


static func _d1_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var dd := _d1_dan(f, dir)
	if role == "attacker":
		var kind: String = dd["kind"]
		var pose: Dictionary
		match kind:
			"wings":
				pose = A.sample("sp_wing_dash", 0.12, t, style, {"s": 0.3, "a": 0.2})
			"rise", "carry":
				pose = A.sample("sp_hold", 0.5, t, style, {"s": 0.3, "a": 0.2})
				pose["_off"] = Vector3(0, -0.2, 0.1)
			"climb", "pass":
				pose = A.sample("sp_wing_dash", 0.6, t, style, {"s": 0.2, "a": 0.3})
				pose["_root"] = Vector3(40, 0, 0)
			"dive":
				var idx := 0
				for i in 3:
					if f >= D1_HITS[i] - 40:
						idx = i
				var clip: String = ["light", "sp_dive", "heavy"][idx]
				pose = A.sample(clip, 0.5, t, style, {"s": 0.4, "a": 0.3})
				pose["_root"] = Vector3(55, 0, 0)
			"moon":
				pose = A.sample("win", 0.0, t, style)
				pose["_root"] = Vector3(0, 0, 0)
			"final":
				pose = A.sample("sp_dive", 0.6, t, style, {"s": 0.2, "a": 0.6})
				pose["_root"] = Vector3(70, 0, 0)
			"land":
				pose = A.sample("crouch", 0.0, t, style)
				var k := _rng(f, 385, 420)
				pose = A._lerp_pose(pose, A.sample("idle", 0.0, t, style), _ss(k))
			_:
				pose = A.sample("idle", 0.0, t, style)
		return {"pose": pose, "off": Vector3(dd["x"], dd["y"], 0), "face": int(dd["face"])}
	# vítima
	var gapx := dir * 1.0
	var pose2: Dictionary
	var y := 0.0
	var off := Vector3.ZERO
	if f < 42:
		pose2 = A.sample("block_stand", 0.5, t, style)
	elif f < 140:
		pose2 = A.sample("grabbed", 0.4, t, style)
		y = 8.0 * _ss(_rng(f, 42, 100)) if f < 100 else lerpf(8.0, 6.5, _ss(_rng(f, 100, 150)))
		y -= 0.2
	elif f < 330:
		pose2 = A.sample("hit_heavy", 0.5, t, style)
		y = 6.5 + sin(t * 2.0) * 0.1
		var wob := 0.0
		for h in D1_HITS:
			if f >= h and f < h + 18:
				wob = sin((f - h) / 18.0 * PI) * 0.35
		off.x = dir * wob
		if f >= 290:
			y = lerpf(6.5, 0.0, _ss(_rng(f, 292, 345)))
			pose2 = A.sample("hit_heavy", 0.9, t, style)
	elif f < 385:
		pose2 = A.sample("hit_heavy", 0.9, t, style)
		y = 0.0
	else:
		pose2 = A.sample("hit_heavy", 0.95, t, style)
		y = 0.0
	off.y = y
	return {"pose": pose2, "off": off, "face": 0}


# ============================================================================ câmera
## a_x: x do atacante; d_x: x da vítima (ambos mundo, no início da cinemática). Retorna {pos, look, fov, roll}
static func camera(id: String, f: float, a_x: float, d_x: float, dir: int) -> Dictionary:
	var mid := (a_x + d_x) * 0.5
	if CG.handles(id):
		return CG.camera(id, f, a_x, d_x, dir)
	if id in C7.IDS:
		return C7.camera(id, f, a_x, d_x, dir)
	if id in C6.IDS:
		return C6.camera(id, f, a_x, d_x, dir)
	if id in C5.IDS:
		return C5.camera(id, f, a_x, d_x, dir)
	if id in C4.IDS:
		return C4.camera(id, f, a_x, d_x, dir)
	if id in C3.IDS:
		return C3.camera(id, f, a_x, d_x, dir)
	if id in C2.IDS:
		return C2.camera(id, f, a_x, d_x, dir)
	match id:
		"t3_luz":
			if f < 60:
				var k := f / 60.0
				return {"pos": Vector3(a_x + dir * (1.2 - 0.2 * k), 1.5, 4.4 - 0.3 * k), "look": Vector3(a_x + dir * 0.1, 1.5, 0), "fov": 24.0, "roll": 0.0}
			if f < 110:
				return {"pos": Vector3(a_x + dir * 0.7, 1.38, 3.0), "look": Vector3(a_x, 1.36, 0), "fov": 15.0, "roll": 0.0}
			if f < 150:
				var k2 := _rng(f, 110, 150)
				return {"pos": Vector3(a_x + dir * 0.5, 0.3 + k2 * 0.15, 4.6 - k2 * 0.5), "look": Vector3(a_x + dir * 0.2, 1.7, 0), "fov": 34.0, "roll": 0.0}
			if f < T3_HITS[1] - 6:
				return {"pos": Vector3(mid, 1.3, 4.6), "look": Vector3(mid, 1.35, 0), "fov": 28.0, "roll": -2.0}
			if f < T3_HITS[2] - 6:
				return {"pos": Vector3(mid - dir * 2.4, 1.2, 3.6), "look": Vector3(mid, 1.35, 0), "fov": 28.0, "roll": 3.0}
			if f < 260:
				return {"pos": Vector3(mid + dir * 0.3, 1.45, 2.9), "look": Vector3(mid, 1.4, 0), "fov": 26.0, "roll": 0.0}
			if f < 340:
				var k3 := _rng(f, 260, 340)
				var y := 3.1 * sin(k3 * PI)
				return {"pos": Vector3(mid - dir * 2.0, 2.0 + y * 0.5, 6.4), "look": Vector3(mid, 1.4 + y * 0.7, 0), "fov": 34.0, "roll": 0.0}
			if f < 372:
				var k4 := _rng(f, 340, 372)
				return {"pos": Vector3(mid, 0.8 + k4 * 0.5, 9.0 + k4 * 3.0), "look": Vector3(mid, 1.5, 0), "fov": 24.0, "roll": 0.0}
			var k5 := _rng(f, 372, 420)
			return {"pos": Vector3(mid, 1.6, 12.0 + k5 * 0.5), "look": Vector3(mid, 1.9, 0), "fov": 22.0, "roll": 0.0}
		"d1_asas":
			var dd := _d1_dan(f, dir)
			var y2: float = dd["y"]
			var dx: float = a_x + float(dd["x"])
			if f < 42:
				return {"pos": Vector3(a_x - dir * 1.0, 1.55, 2.4), "look": Vector3(a_x + dir * 0.1, 1.45, 0), "fov": 30.0, "roll": 0.0}
			if f < 170 - 40:
				return {"pos": Vector3(mid - dir * 1.2, y2 + 1.5, 7.0), "look": Vector3(mid, y2 + 1.0, 0), "fov": 34.0, "roll": 6.0 * dir}
			if f < 330:
				var sgn := 1.0 if (int(f) / 60) % 2 == 0 else -1.0
				return {"pos": Vector3(dx - dir * 1.0, y2 * 0.9 + 1.2, 6.4), "look": Vector3(dx + dir * 0.6, y2 * 0.9 + 0.6, 0), "fov": 32.0, "roll": 8.0 * sgn}
			if f < 362:
				return {"pos": Vector3(dx, y2 - 0.8, 5.2), "look": Vector3(dx, y2, 0), "fov": 20.0, "roll": 0.0}
			if f < 385:
				return {"pos": Vector3(dx - dir * 0.6, y2 * 0.85 + 1.0, 6.0), "look": Vector3(dx, y2 * 0.85 + 0.4, 0), "fov": 30.0, "roll": 0.0}
			var k6 := _rng(f, 385, 420)
			return {"pos": Vector3(dx - dir * 0.8, 1.1 + k6 * 0.6, 4.2 + k6 * 3.0), "look": Vector3(dx + dir * 0.4, 0.8, 0), "fov": 30.0, "roll": 0.0}
	return {"pos": Vector3(mid, 1.6, 10.0), "look": Vector3(mid, 1.5, 0), "fov": 30.0, "roll": 0.0}


# ============================================================================ mundo
## dark 0..1 escurece o cenário; flash 0..1 tela branca; gold 0..1 luz dourada na espada.
static func world(id: String, f: float) -> Dictionary:
	if CG.handles(id):
		return CG.world(id, f)
	if id in C7.IDS:
		return C7.world(id, f)
	if id in C6.IDS:
		return C6.world(id, f)
	if id in C5.IDS:
		return C5.world(id, f)
	if id in C4.IDS:
		return C4.world(id, f)
	if id in C3.IDS:
		return C3.world(id, f)
	if id in C2.IDS:
		return C2.world(id, f)
	match id:
		"t3_luz":
			var dark := 0.82 * _ss(_rng(f, 0, 40))
			dark *= 1.0 - _ss(_rng(f, 372, 396))
			var flash := _ss(_rng(f, 310, 372)) * (1.0 - _ss(_rng(f, 374, 404)))
			if f >= 372 and f < 380:
				flash = 1.0
			var gold := _ss(_rng(f, 20, 120)) * (1.0 - _ss(_rng(f, 372, 410)))
			return {"dark": dark, "flash": flash, "gold": gold, "sky": _ss(_rng(f, 372, 384)) * (1.0 - _ss(_rng(f, 390, 420)))}
		"d1_asas":
			var fl := 0.0
			if f >= 385 and f < 395:
				fl = 0.85 * (1.0 - _rng(f, 385, 395))
			return {"dark": 0.25 * _ss(_rng(f, 0, 30)) * (1.0 - _ss(_rng(f, 392, 420))), "flash": fl, "gold": 0.0, "sky": 0.0}
	return {"dark": 0.0, "flash": 0.0, "gold": 0.0, "sky": 0.0}


# ============================================================================ efeitos
## Chamado a cada quadro da cinemática (fora do hitstop). pos_* em mundo. Retorna nada; escreve em vfx.
static func run_fx(id: String, f: int, vfx, a_x: float, d_x: float, dir: int, sword_tip: Vector3) -> void:
	if CG.handles(id):
		CG.run_fx(id, f, vfx, a_x, d_x, dir, CG.fighter(id, "victim", float(f), 0.0, "sword", dir)["off"])
		return
	if id in C7.IDS:
		var vo7: Vector3 = C7.fighter(id, "victim", float(f), 0.0, "sword", dir)["off"]
		C7.run_fx(id, f, vfx, a_x, d_x, dir, vo7)
		return
	if id in C6.IDS:
		var vo6: Vector3 = C6.fighter(id, "victim", float(f), 0.0, "sword", dir)["off"]
		C6.run_fx(id, f, vfx, a_x, d_x, dir, vo6)
		return
	if id in C5.IDS:
		var vo5: Vector3 = C5.fighter(id, "victim", float(f), 0.0, "sword", dir)["off"]
		C5.run_fx(id, f, vfx, a_x, d_x, dir, vo5)
		return
	if id in C4.IDS:
		var vo4: Vector3 = C4.fighter(id, "victim", float(f), 0.0, "sword", dir)["off"]
		C4.run_fx(id, f, vfx, a_x, d_x, dir, vo4)
		return
	if id in C3.IDS:
		var vo3: Vector3 = C3.fighter(id, "victim", float(f), 0.0, "sword", dir)["off"]
		C3.run_fx(id, f, vfx, a_x, d_x, dir, vo3)
		return
	if id in C2.IDS:
		var vo: Vector3 = C2.fighter(id, "victim", float(f), 0.0, "sword", dir)["off"]
		C2.run_fx(id, f, vfx, a_x, d_x, dir, vo)
		return
	match id:
		"t3_luz":
			var gold := Color(1.0, 0.82, 0.38, 0.9)
			if f >= 30 and f < 150 and f % 3 == 0:
				vfx.burst(Vector3(a_x + dir * 0.5 + randf_range(-0.9, 0.9), 0.1, randf_range(-0.4, 0.4)), gold, 1, 0.0, 40, 0.05, -0.002, Vector3(0, 0.03, 0))
			if f >= 60 and f < 150 and f % 10 == 0:
				vfx.ring(Vector3(a_x + dir * 0.4, 1.4, 0.2), gold, 0.2, 1.6, 26, true)
			if f == 150 or f == 186 or f == 222:
				pass  # arcos nascem pelos eventos ult_hit (ver FightScene3D)
			if f >= 260 and f < 340 and f % 4 == 0:
				vfx.burst(Vector3((a_x + d_x) * 0.5, 1.2, 0.2), Color(1.0, 0.95, 0.75, 0.9), 2, 0.07, 20, 0.07, 0.0)
			if f == 372:
				var mid := (a_x + d_x) * 0.5
				vfx.ring(Vector3(a_x + dir * 1.0, 0.1, 0.0), Color(1.0, 0.95, 0.8, 1.0), 0.5, 14.0, 40)
				vfx.ring(Vector3(a_x + dir * 1.0, 1.2, 0.0), Color(1.0, 0.9, 0.6, 1.0), 0.5, 10.0, 34, true)
				vfx.slash_arc(Vector3(a_x + dir * 1.1, 1.4, 0.3), Color(1.0, 0.95, 0.8, 1.0), 90.0, 3.4, 50, dir)
				vfx.burst(Vector3(a_x + dir * 1.1, 0.4, 0.2), Color(1.0, 0.9, 0.55, 1.0), 40, 0.22, 40, 0.09, 0.004)
				vfx.flare(Vector3(mid, 1.4, 0.4), Color(1, 1, 0.9, 1), 8.0, 24)
		"d1_asas":
			var dd := _d1_dan(float(f), dir)
			var px: float = a_x + float(dd["x"])
			var py: float = dd["y"]
			var kind: String = dd["kind"]
			if f < 60 and f % 3 == 0:
				vfx.puff(Vector3(px - dir * 0.45, 1.2, -0.3), Color(0.95, 0.96, 1.0, 0.3), 0.06, 0.22, 20, 0.01, Vector3(-dir * 0.01, 0, 0))
			if f == 4:
				vfx.ring(Vector3(px, 1.2, 0.0), Color(1.0, 0.7, 0.35, 0.9), 0.2, 1.8, 14, true)
			if kind in ["rise", "carry", "climb", "dive", "pass", "final"]:
				if f % 2 == 0:
					vfx.puff(Vector3(px - dir * 0.3, py + 0.8, -0.3), Color(1.0, 0.72, 0.4, 0.3), 0.05, 0.16, 12)
				if f % 3 == 0:
					vfx.speed_lines(Vector3(px, py + 1.0, 0.0), Color(0.85, 0.92, 1.0, 0.5), 3, 2.4, 10, true)
			if f == 300 or f == 330:
				vfx.ring(Vector3(px, py + 1.0, 0.0), Color(0.9, 0.95, 1.0, 0.6), 0.3, 2.4, 16, true)
			if f == 385:
				var cx: float = a_x + dir * 1.0
				vfx.decal(Vector3(cx, 0, 0), Color(0.05, 0.04, 0.05, 0.85), 1.3, 120)
				vfx.ring(Vector3(cx, 0.1, 0), Color(1.0, 0.8, 0.5, 1.0), 0.4, 8.0, 30)
				vfx.ring(Vector3(cx, 1.0, 0), Color(1.0, 0.95, 0.85, 1.0), 0.4, 6.0, 20, true)
				vfx.burst(Vector3(cx, 0.3, 0.2), Color(1.0, 0.75, 0.4, 1.0), 36, 0.2, 34, 0.09, 0.004)
				for k in 8:
					vfx.puff(Vector3(cx + randf_range(-1.2, 1.2), 0.15, randf_range(-0.3, 0.3)), Color(0.5, 0.45, 0.45, 0.5), 0.2, 1.1, 40, 0.004)
