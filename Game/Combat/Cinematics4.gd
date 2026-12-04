extends RefCounted
## Ultimates da Lena (l1_feixes, l2_chi, l3_heresia) e do Hethephéres (h1_sentenca, h2_virtude, h3_dever).
## Mesma interface de Cinematics2/3. Dano e tempos de golpe vêm do JSON do personagem; aqui só apresentação, guiada por tabelas
## (segmentos de pose e quadros-chave de câmera) para manter as seis cenas editáveis.
## Base canônica [C]: Lena — varinha, levitação, feixes-lâmina, vinhas de luz, chi, coroa de espinhos (cena 887–1032);
## Hethephéres — espada A Virtuosa, Runa da Fúria/Absorção, golpes técnicos. Montagem das cenas = adaptação [A].
const AnimLibrary = preload("res://Game/Characters/AnimLibrary.gd")
const IDS := ["l1_feixes", "l2_chi", "l3_heresia", "h1_sentenca", "h2_virtude", "h3_dever"]
const GOLD := Color(1.0, 0.86, 0.42, 0.9)
const WHITE := Color(1.0, 0.97, 0.88, 0.9)
const STEEL := Color(0.80, 0.88, 1.0, 0.95)
const RUNE := Color(1.0, 0.18, 0.15, 0.9)

# Segmentos do atacante: [f0, f1, clipe, prog0, prog1, ox0, ox1, oy0, oy1, face]  (ox: avanço em direção ao alvo)
# Segmentos da vítima:   [f0, f1, clipe, prog0, prog1, ox0, ox1, oy0, oy1]          (ox: empurrão para longe do atacante)
const T := {
	"l1_feixes": {
		"hits": [110, 128, 146, 164, 182, 200, 250, 280, 350], "n": 380,
		"att": [[0, 30, "idle", 0, 0, 0, 0, 0, 0, 0], [30, 100, "sp_aura_read", 0.2, 0.7, 0, 0.0, 0.0, 0.9, 0], [100, 215, "sp_aura_read", 0.7, 1.0, 0, 0.0, 0.9, 1.05, 0],
			[215, 300, "medium", 0.5, 1.0, 0.0, 0.5, 1.05, 0.7, 0], [300, 335, "sp_aura_read", 0.3, 0.8, 0.5, 0.5, 0.7, 0.9, 0], [335, 380, "heavy", 0.4, 1.0, 0.5, 0.5, 0.9, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [105, 210, "hit_light", 0.45, 0.6, 0.0, 0.2, 0, 0], [210, 250, "hit_heavy", 0.45, 0.5, 0.2, 0.2, 0, 0],
			[250, 340, "hit_heavy", 0.5, 0.65, 0.2, 0.4, 0, 0.3], [345, 380, "hit_heavy", 0.7, 1.0, 0.4, 3.0, 0.3, 0.0]],
		"cam": [[0, [0.8, 1.2, 3.4], [0, 1.3, 0.0], 26, 0, 0], [60, [-1.0, 1.6, 5.2], [0.4, 1.3, 0], 32, 0, 0], [100, [-1.5, 1.2, 4.6], [0.8, 1.6, 0], 32, 2, 0],
			[130, [1.5, 1.7, 4.2], [1.2, 1.4, 0], 30, -3, 1], [190, [-0.6, 0.9, 5.0], [0.8, 1.5, 0], 34, 3, 1], [240, [2.2, 1.5, 3.4], [1.3, 1.4, 0], 28, 0, 1],
			[290, [-0.4, 2.8, 4.6], [1.2, 1.2, 0], 32, 0, 1], [340, [0.5, 1.5, 4.0], [1.3, 1.4, 0], 26, 0, 1], [365, [0.5, 1.7, 6.4], [1.6, 1.3, 0], 32, 0, 0]],
		"tint": Color(1.0, 0.85, 0.35, 0.16), "dark": 0.45,
	},
	"l2_chi": {
		"hits": [100, 114, 128, 142, 156, 170, 184, 215, 240, 265, 330], "n": 360,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 90, "sp_aura_read", 0.3, 0.9, 0, 0.6, 0, 0, 0], [90, 195, "light", 0.5, 1.0, 0.6, 0.9, 0, 0, 0],
			[195, 280, "sp_aura_read", 0.6, 1.0, 0.9, 0.9, 0, 0, 0], [280, 330, "heavy", 0.3, 1.0, 0.9, 1.1, 0, 0, 0], [330, 360, "idle", 0, 0, 1.1, 1.1, 0, 0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [95, 195, "hit_light", 0.45, 0.6, 0, 0.1, 0, 0], [195, 280, "hit_heavy", 0.45, 0.55, 0.1, 0.3, 0, 0.15],
			[280, 335, "hit_heavy", 0.55, 0.7, 0.3, 0.4, 0.15, 0], [335, 360, "hit_heavy", 0.7, 1.0, 0.4, 2.8, 0.0, 0]],
		"cam": [[0, [0.8, 1.3, 3.2], [0.0, 1.35, 0], 24, 0, 0], [60, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0], [100, [-0.5, 1.2, 2.8], [0.9, 1.4, 0], 28, 3, 1],
			[128, [1.9, 1.5, 2.8], [0.9, 1.3, 0], 28, -3, 1], [156, [0.5, 2.8, 3.2], [0.9, 1.2, 0], 28, 0, 1], [184, [0.9, 0.5, 2.4], [0.9, 1.5, 0], 26, 4, 1],
			[212, [0.1, 1.6, 5.2], [0.9, 1.4, 0], 32, 0, 0], [290, [0.9, 1.4, 3.4], [1.0, 1.4, 0], 24, 0, 0], [335, [0.4, 1.6, 6.8], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.88, 0.9, 1.0, 0.20), "dark": 0.22,
	},
	"l3_heresia": {
		"hits": [150, 172, 194, 216, 238, 390], "n": 420,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 130, "sp_aura_read", 0.2, 0.8, 0, 0.0, 0.0, 0.5, 0], [130, 330, "sp_aura_read", 0.8, 1.0, 0.0, 0.0, 0.5, 1.0, 0],
			[330, 385, "air", 0.3, 0.8, 0.0, 0.0, 1.0, 0.6, 0], [385, 420, "heavy", 0.3, 1.0, 0.0, 0.4, 0.6, 0.0, 0]],
		"vic": [[0, 60, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [140, 330, "hit_heavy", 0.5, 0.58, 0, 0.0, 0.0, 1.1], [330, 388, "hit_heavy", 0.58, 0.6, 0.0, 0.0, 1.1, 1.3],
			[388, 420, "hit_heavy", 0.7, 1.0, 0.0, 3.2, 1.3, 0.0]],
		"cam": [[0, [0.6, 1.1, 3.8], [0.0, 1.2, 0], 26, 0, 0], [60, [-0.8, 0.5, 4.6], [0.0, 1.5, 0], 32, 0, 0], [140, [-0.4, 0.7, 5.6], [0.9, 1.5, 0], 34, 2, 1],
			[230, [1.0, 1.8, 4.8], [0.9, 1.9, 0], 32, -2, 1], [320, [0.2, 3.2, 5.2], [0.8, 1.6, 0], 34, 0, 1], [385, [0.8, 1.6, 4.2], [0.9, 1.7, 0], 28, 0, 1], [405, [0.8, 1.7, 7.4], [0.9, 1.4, 0], 32, 0, 0]],
		"tint": Color(1.0, 0.82, 0.30, 0.20), "dark": 0.55,
	},
	"h1_sentenca": {
		"hits": [150, 174, 198, 222, 246, 300], "n": 360,
		"att": [[0, 40, "sp_riposte", 0.2, 0.5, 0, 0, 0, 0, 0], [40, 110, "block_stand", 0.6, 0.6, 0, 0.2, 0, 0, 0], [110, 260, "medium", 0.4, 1.0, 0.2, 0.7, 0, 0, 0],
			[260, 300, "sp_riposte", 0.3, 0.9, 0.7, 0.9, 0, 0, 0], [300, 360, "heavy", 0.3, 1.0, 0.9, 0.9, 0, 0, 0]],
		"vic": [[0, 40, "light", 0.2, 0.7, 0, 0, 0, 0], [40, 140, "hit_heavy", 0.3, 0.45, 0, 0.2, 0, 0], [140, 260, "hit_light", 0.45, 0.6, 0.2, 0.3, 0, 0],
			[260, 300, "hit_heavy", 0.5, 0.6, 0.3, 0.3, 0, 0], [300, 360, "hit_heavy", 0.7, 1.0, 0.3, 3.0, 0, 0]],
		"cam": [[0, [0.6, 1.3, 3.2], [0.5, 1.3, 0], 26, 0, 0], [40, [0.0, 1.4, 4.4], [0.5, 1.3, 0], 30, 0, 0], [140, [-0.8, 1.4, 3.0], [0.9, 1.3, 0], 28, 3, 1],
			[190, [1.8, 1.5, 3.0], [0.9, 1.3, 0], 28, -3, 1], [240, [0.4, 2.8, 3.6], [0.9, 1.2, 0], 28, 0, 1], [265, [0.5, 0.6, 3.0], [0.9, 1.5, 0], 26, 3, 1],
			[298, [0.9, 1.5, 3.4], [0.9, 1.4, 0], 24, 0, 1], [320, [0.4, 1.7, 7.0], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.6, 0.7, 0.95, 0.14), "dark": 0.38,
	},
	"h2_virtude": {
		"hits": [120, 156, 192, 240, 270, 360], "n": 400,
		"att": [[0, 60, "idle", 0, 0, 0, 0, 0, 0, 0], [60, 110, "sp_aura_read", 0.2, 0.6, 0, 0.7, 0, 0, 0], [110, 225, "medium", 0.45, 1.0, 0.7, 0.9, 0, 0, 0],
			[225, 290, "light", 0.4, 1.0, 0.9, 0.9, 0, 0, 0], [290, 340, "sp_aura_read", 0.3, 0.8, 0.9, 0.9, 0, 0, 0], [340, 400, "heavy", 0.3, 1.0, 0.9, 0.9, 0, 0, 0]],
		"vic": [[0, 110, "block_stand", 0.5, 0.5, 0, 0, 0, 0], [112, 225, "hit_light", 0.45, 0.6, 0, 0.2, 0, 0], [225, 345, "hit_heavy", 0.45, 0.55, 0.2, 0.3, 0, 0.1],
			[345, 400, "hit_heavy", 0.6, 1.0, 0.3, 3.0, 0.1, 0]],
		"cam": [[0, [0.8, 1.4, 3.6], [0.4, 1.3, 0], 26, 0, 0], [60, [-0.2, 1.4, 4.8], [0.5, 1.3, 0], 30, 0, 0], [112, [-0.9, 1.3, 3.2], [0.9, 1.3, 0], 28, 3, 1],
			[152, [2.0, 1.6, 3.2], [0.9, 1.3, 0], 28, -3, 1], [190, [0.4, 3.0, 3.8], [0.9, 1.2, 0], 28, 0, 1], [236, [0.5, 0.6, 3.2], [0.9, 1.5, 0], 26, 4, 1],
			[268, [-1.0, 1.5, 3.4], [0.9, 1.4, 0], 28, 0, 1], [320, [0.4, 1.5, 5.4], [0.9, 1.4, 0], 32, 0, 0], [352, [0.9, 1.5, 3.6], [0.9, 1.5, 0], 24, 0, 1], [378, [0.5, 1.7, 7.4], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.9, 0.3, 0.3, 0.12), "dark": 0.34,
	},
	"h3_dever": {
		"hits": [130, 170, 210, 340], "n": 380,
		"att": [[0, 40, "idle", 0, 0, 0, 0, 0, 0, 0], [40, 120, "block_stand", 0.5, 0.5, 0, 0.9, 0, 0, 0], [120, 230, "medium", 0.4, 1.0, 0.9, 1.0, 0, 0, 0],
			[230, 320, "sp_aura_read", 0.3, 1.0, 1.0, 1.0, 0, 0, 0], [320, 380, "heavy", 0.25, 1.0, 1.0, 1.0, 0, 0, 0]],
		"vic": [[0, 40, "light", 0.2, 0.8, 0, 0, 0, 0], [40, 118, "light", 0.3, 0.9, 0, 0.15, 0, 0], [118, 240, "hit_light", 0.45, 0.6, 0.15, 0.3, 0, 0],
			[240, 340, "hit_heavy", 0.45, 0.55, 0.3, 0.3, 0, 0], [340, 380, "hit_heavy", 0.7, 1.0, 0.3, 3.2, 0, 0]],
		"cam": [[0, [0.8, 1.3, 3.2], [0.4, 1.3, 0], 26, 0, 0], [40, [0.0, 1.3, 5.0], [0.6, 1.3, 0], 30, 0, 0], [118, [-1.0, 1.0, 3.2], [0.9, 1.3, 0], 28, 3, 1],
			[165, [2.0, 1.5, 3.0], [0.9, 1.3, 0], 28, -3, 1], [205, [0.4, 0.5, 3.0], [0.9, 1.5, 0], 26, 4, 1], [250, [0.4, 1.5, 5.4], [0.9, 1.4, 0], 32, 0, 0],
			[330, [1.0, 1.4, 3.4], [1.0, 1.5, 0], 24, 0, 1], [362, [0.6, 1.7, 7.6], [1.4, 1.3, 0], 32, 0, 0]],
		"tint": Color(0.95, 0.35, 0.2, 0.14), "dark": 0.40,
	},
}


static func _ss(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


static func _r(f: float, a: float, b: float) -> float:
	return clampf((f - a) / maxf(0.001, b - a), 0.0, 1.0)


static func _seg(list: Array, f: float) -> Array:
	var last: Array = list[0]
	for s in list:
		if f >= float(s[0]):
			last = s
	return last


# Pose por golpe: nos instantes de golpe o clipe "prog" é reajustado para chegar ao pico exatamente no quadro do hit.
static func _prog(seg: Array, f: float, hits: Array, strike: bool) -> float:
	var p := lerpf(float(seg[3]), float(seg[4]), _r(f, float(seg[0]), float(seg[1])))
	if strike:
		for h in hits:
			if absf(f - float(h)) <= 12.0 and float(h) >= float(seg[0]) and float(h) <= float(seg[1]):
				p = clampf(0.5 + (f - float(h)) * 0.025, 0.1, 1.0)
				break
	return p


static func fighter(id: String, role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var tb: Dictionary = T[id]
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var off := Vector3.ZERO
	var face := 0
	var pose: Dictionary
	if role == "attacker":
		var s := _seg(tb["att"], f)
		pose = A.sample(String(s[2]), _prog(s, f, tb["hits"], String(s[2]) in ["light", "medium", "heavy"]), t, style, inf)
		var k := _ss(_r(f, float(s[0]), float(s[1])))
		off.x = dir * lerpf(float(s[5]), float(s[6]), k)
		off.y = lerpf(float(s[7]), float(s[8]), k)
		face = int(s[9]) * dir
		# transições suaves entre segmentos (levitação etc. já é contínua pelas tabelas)
	else:
		var s2 := _seg(tb["vic"], f)
		var strike := String(s2[2]).begins_with("hit")
		var pr := lerpf(float(s2[3]), float(s2[4]), _r(f, float(s2[0]), float(s2[1])))
		if strike:
			for h in tb["hits"]:
				if f >= float(h) and f < float(h) + 10.0:
					pr = 0.3 + (f - float(h)) * 0.03
		pose = A.sample(String(s2[2]), pr, t if f < 60 else 0.0, style, inf)
		var k2 := _ss(_r(f, float(s2[0]), float(s2[1])))
		off.x = dir * lerpf(float(s2[5]), float(s2[6]), k2)
		off.y = lerpf(float(s2[7]), float(s2[8]), k2)
		for h in tb["hits"]:
			if f >= float(h) and f < float(h) + 8.0 and f < float(tb["n"]) - 40.0:
				off.x += dir * 0.07 * (1.0 - (f - float(h)) / 8.0)   # tranco do golpe
	return {"pose": pose, "off": off, "face": face, "yaw": 0.0}


static func camera(id: String, f: float, a_x: float, d_x: float, dir: int) -> Dictionary:
	var keys: Array = T[id]["cam"]
	var mid := (a_x + d_x) * 0.5
	var d := float(dir)
	var i := 0
	for j in keys.size():
		if f >= float(keys[j][0]):
			i = j
	var k0: Array = keys[i]
	var k1: Array = keys[mini(i + 1, keys.size() - 1)]
	var u := 0.0
	if k1 != k0 and int(k1[5]) == 0:
		u = _ss(_r(f, float(k0[0]), float(k1[0])))
	elif k1 != k0:
		u = 0.0   # corte seco: mantém a tomada até o quadro da próxima
	var pa: Array = k0[1]
	var pb: Array = k1[1]
	var la: Array = k0[2]
	var lb: Array = k1[2]
	var pos := Vector3(mid + d * 0.6 * lerpf(float(pa[0]), float(pb[0]), u), lerpf(float(pa[1]), float(pb[1]), u), lerpf(float(pa[2]), float(pb[2]), u))
	var look := Vector3(mid + d * 0.35 * lerpf(float(la[0]), float(lb[0]), u), lerpf(float(la[1]), float(lb[1]), u), 0.0)
	return {"pos": pos, "look": look, "fov": lerpf(float(k0[3]), float(k1[3]), u), "roll": d * lerpf(float(k0[4]), float(k1[4]), u)}


static func world(id: String, f: float) -> Dictionary:
	var tb: Dictionary = T[id]
	var n := float(tb["n"])
	var on := _ss(_r(f, 0, 40)) * (1.0 - _ss(_r(f, n - 28, n - 6)))
	var w := {"dark": float(tb["dark"]) * on, "flash": 0.0, "gold": 0.0, "sky": 0.0, "tint": Color(tb["tint"].r, tb["tint"].g, tb["tint"].b, tb["tint"].a * on)}
	var fin: float = float(tb["hits"][tb["hits"].size() - 1])
	if f >= fin and f < fin + 12.0:
		w["flash"] = 0.9 * (1.0 - _r(f, fin, fin + 12.0))
	return w


# ------------------------------------------------------------------ efeitos contínuos
static func run_fx(id: String, f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var d := float(dir)
	var mid := (a_x + d_x) * 0.5
	var ap := Vector3(a_x + d * 0.25, 1.4, 0.3)   # posição aproximada da mão/ponta durante a cena
	match id:
		"l1_feixes":
			if f >= 30 and f < 100 and f % 6 == 0:
				vfx.ring(Vector3(a_x, 0.05, 0.0), WHITE, 0.3, 2.0 + 0.03 * float(f - 30), 24)
				vfx.glow_fx(Vector3(a_x + d * 0.3, 0.3 + 0.012 * float(f - 30), 0.3), "star_04", GOLD, 0.5, 12, 1.2)
			if f >= 100 and f < 215 and f % 3 == 0:
				var y := 1.6 + 0.05 * sin(float(f) * 0.4)
				vfx.speed_lines(Vector3(mid + d * 0.3, y, 0.2), Color(1.0, 0.9, 0.55, 0.8), 2, 2.4, 9, false)
			if f >= 100 and f < 215 and f % 18 == 2:
				vfx.glow_fx(Vector3(a_x + d * 0.7, 1.9, 0.3), "flare_01", GOLD, 0.8, 10, 1.4)
		"l2_chi":
			if f >= 40 and f < 340 and f % 9 == 0:
				vfx.puff(Vector3(a_x + randf_range(-0.5, 0.5), 0.2 + randf() * 1.0, 0.2), Color(1.0, 1.0, 1.0, 0.10), 0.12, 0.45, 26, 0.01)   # fumaça branca do chi
			if f >= 90 and f < 200 and f % 4 == 0:
				vfx.speed_lines(Vector3(mid, 1.2 + randf() * 0.4, 0.2), Color(1.0, 0.95, 0.7, 0.7), 2, 1.6, 8, false)
			if f >= 205 and f < 275 and f % 6 == 0:
				vfx.ring(Vector3(a_x + d * 0.8, 1.2, 0.2), Color(1.0, 1.0, 1.0, 0.6), 0.2, 1.4, 20, true)
		"l3_heresia":
			if f >= 40 and f < 140 and f % 5 == 0:
				vfx.ring(Vector3(d_x, 0.05, 0.0), GOLD, 0.2, 2.6, 28)
				vfx.speed_lines(Vector3(d_x + randf_range(-0.5, 0.5), 0.8, 0.0), Color(1.0, 0.88, 0.45, 0.8), 2, 1.8, 20, true)   # vinhas de luz subindo
			if f >= 130 and f < 330 and f % 4 == 0:
				var a2 := float(f) * 0.7
				vfx.glow_fx(Vector3(d_x + cos(a2) * 0.45, 0.3 + fmod(float(f) * 0.012, 1.8), sin(a2) * 0.3 + 0.2), "star_04", GOLD, 0.45, 14, 1.3)
			if f >= 100 and f < 340 and f % 14 == 0:
				vfx.ring(Vector3(a_x, 1.9 + 0.05 * float(f % 5), 0.1), WHITE, 0.15, 0.6, 16, true)   # coroa/halo
			if f >= 330 and f < 388 and f % 3 == 0:
				vfx.burst(Vector3(d_x, 1.2, 0.3), GOLD, 4, 0.1, 18, 0.05)
		"h1_sentenca":
			if f < 140 and f % 8 == 0:
				vfx.ring(Vector3(a_x + d * 0.3, 1.1, 0.2), STEEL, 0.5, 0.1, 14, true)    # postura: guarda absorve o ataque
			if f >= 100 and f < 260 and f % 5 == 0:
				vfx.speed_lines(Vector3(mid + d * 0.5, 1.0 + randf() * 0.6, 0.2), Color(0.85, 0.92, 1.0, 0.8), 2, 2.2, 8, false)
		"h2_virtude":
			if f >= 60 and f < 340 and f % 7 == 0:
				vfx.glow_fx(Vector3(a_x + d * (0.4 + randf() * 0.6), 0.9 + randf() * 0.8, 0.3), "star_04", Color(1.0, 0.82, 0.45, 0.8), 0.3, 18, 1.2)
			if f >= 110 and f < 345 and f % 6 == 0:
				vfx.speed_lines(Vector3(mid + d * 0.3, 1.0 + randf() * 0.7, 0.2), STEEL, 2, 2.0, 7, false)
			if f >= 290 and f < 345 and f % 6 == 0:
				vfx.ring(Vector3(a_x + d * 0.5, 1.2, 0.2), RUNE, 0.2, 0.9, 18, true)    # Runa da Fúria acende antes do golpe final
		"h3_dever":
			if f >= 40 and f < 120 and f % 10 == 0:
				vfx.spark_fx(Vector3(a_x + d * 0.35, 1.3, 0.4), Color(1.0, 0.7, 0.35), 4, 0.2, 10, -dir)     # impactos absorvidos na armadura
			if f >= 118 and f < 330 and f % 8 == 0:
				vfx.puff(Vector3(a_x + randf_range(-0.3, 0.3), 0.1, 0.1), Color(0.6, 0.55, 0.5, 0.3), 0.2, 0.7, 24, 0.01)
			if f >= 230 and f < 340 and f % 8 == 0:
				vfx.ring(Vector3(a_x + d * 0.6, 1.2, 0.2), RUNE, 0.2, 1.0, 18, true)


# ------------------------------------------------------------------ efeitos por golpe
static func on_hit(id: String, fx: String, f: int, vfx, v_x: float, a_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	var lena := id.begins_with("l")
	var who := "lena" if lena else "hethepheres"
	var main: Color = GOLD if lena else STEEL
	match fx:
		"beam", "strike", "pulse", "cut", "diag", "horiz", "blade", "chi":
			var ang := float(((f / 7) * 53) % 140) - 70.0
			if fx == "horiz":
				ang = 0.0
			elif fx == "diag":
				ang = -40.0
			vfx.slash_arc(p + Vector3(0, ((f / 5) % 3) * 0.15 - 0.15, 0), main if fx != "pulse" else WHITE, ang, (0.55 if fx in ["beam", "pulse"] else 0.9) if fx != "chi" else 0.6, 16, dir)
			vfx.burst(p, GOLD if lena else Color(1.0, 0.85, 0.55, 0.95), 6, 0.1, 12, 0.05)
			vfx.impact(p, "hit", dir, false, who)
			if fx == "pulse" or fx == "chi":
				vfx.ring(p, WHITE if lena else STEEL, 0.2, 1.6, 18, true)
			if fx == "beam":
				vfx.speed_lines(Vector3(a_x + dir * 0.5, 1.5, 0.3), Color(1.0, 0.9, 0.55, 0.9), 3, 3.0, 8, false)
		_:
			vfx.impact(p, "heavy", dir, true, who)
			vfx.ring(p, WHITE, 0.3, 7.0, 24, true)
			vfx.ring(Vector3(v_x, 0.1, 0.1), main, 0.4, 9.0, 32)
			vfx.flare(p, Color(1.0, 0.95, 0.75, 1.0) if lena else Color(0.9, 0.95, 1.0, 1.0), 4.0, 14)
			if not lena and id != "h1_sentenca":
				vfx.ring(p, RUNE, 0.3, 5.0, 22, true)
