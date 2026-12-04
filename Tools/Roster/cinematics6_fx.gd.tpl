# ------------------------------------------------------------------ efeitos contínuos
const WATER := Color(0.35, 0.65, 1.0, 0.9)
const STEAM := Color(0.8, 0.85, 0.95, 0.16)
const MIST := Color(0.75, 0.6, 0.98, 0.8)
const CHI := Color(0.4, 1.0, 0.8, 0.9)
const ARCANE := Color(0.88, 0.5, 1.0, 0.9)
const RUNE := Color(1.0, 0.8, 0.35, 0.9)


static func morph(_id: String, _f: float) -> int:
	return 0


static func run_fx(id: String, f: int, vfx, a_x: float, d_x: float, dir: int, _vic_off: Vector3) -> void:
	var d := float(dir)
	var mid := (a_x + d_x) * 0.5
	match id:
		"t4_mare_silente":
			if f >= 40 and f < 320 and f % 4 == 0:
				vfx.glow_fx(Vector3(d_x + randf_range(-0.5, 0.5), 0.2 + fmod(float(f) * 0.012, 1.8), 0.3), "star_04", WATER, 0.3, 18, 1.2)   # bolhas subindo
			if f >= 60 and f < 300 and f % 12 == 0:
				vfx.ring(Vector3(d_x, 1.1, 0.3), WATER, 0.3, 1.8, 18, true)   # esfera de água fecha em volta da vítima
		"t5_aurora":
			if f >= 40 and f < 300 and f % 5 == 0:
				vfx.speed_lines(Vector3(d_x + randf_range(-0.6, 0.6), 1.2, 0.3), RUNE, 2, 2.6, 8, true)   # raios de aurora
			if f >= 60 and f < 300 and f % 9 == 0:
				vfx.glow_fx(Vector3(a_x + d * 0.4, 1.3 + randf() * 0.5, 0.3), "flare_01", GOLD, 0.5, 12, 1.2)
		"d4_pressao":
			if f >= 40 and f < 300 and f % 8 == 0:
				vfx.puff(Vector3(a_x + d * 0.3 + randf_range(-0.2, 0.2), 0.9 + randf() * 0.8, 0.2), STEAM, 0.1, 0.4, 18, 0.01)   # vapor sob pressão
			if f >= 60 and f < 290 and f % 10 == 0:
				vfx.ring(Vector3(d_x, 1.2, 0.3), STEAM, 0.2, 1.4, 12, true)
		"d5_chuva":
			if f >= 40 and f < 280 and f % 2 == 0:
				var x := d_x + randf_range(-0.9, 0.9)
				vfx.speed_lines(Vector3(x, 2.4 - fmod(float(f) * 0.05, 2.2), 0.3), Color(1.0, 0.85, 0.5, 0.9), 1, 1.2, 6, true)   # dardos caindo
		"m4_esquecimento":
			if f >= 40 and f < 320 and f % 4 == 0:
				vfx.puff(Vector3(d_x + randf_range(-0.7, 0.7), 0.3 + randf() * 1.4, 0.25), Color(0.6, 0.45, 0.9, 0.4), 0.3, 1.0, 30, 0.01)   # névoa engole a vítima
			if f >= 80 and f < 300 and f % 14 == 0:
				vfx.ring(Vector3(d_x, 0.1, 0.0), MIST, 0.4, 3.0, 22)
		"m5_cortes":
			if f >= 60 and f < 270 and f % 3 == 0:
				vfx.slash_arc(Vector3(d_x + randf_range(-0.2, 0.2), 0.7 + randf() * 1.0, 0.5), Color(0.85, 0.9, 1.0, 0.95), randf_range(-70.0, 70.0), 0.8, 8, dir)   # lâminas em enxame
		"l4_colapso":
			if f >= 40 and f < 280 and f % 3 == 0:
				var ang := float(f) * 0.35
				var r := maxf(0.2, 1.6 - float(f - 40) * 0.006)
				vfx.glow_fx(Vector3(d_x + cos(ang) * r, 1.2 + sin(ang) * r * 0.6, 0.3), "star_04", CHI, 0.3, 12, 1.2)   # chi em espiral para o centro
		"l5_sentenca":
			if f >= 40 and f < 300 and f % 6 == 0:
				vfx.ring(Vector3(a_x + d * 0.8, 1.4, 0.2), ARCANE, 0.15, 1.2, 14, true)
			if f >= 60 and f < 300 and f % 8 == 0:
				vfx.glow_fx(Vector3(d_x + randf_range(-0.6, 0.6), 1.0 + randf() * 1.0, 0.3), "flare_01", ARCANE, 0.4, 12, 1.2)
		"h4_esmagadora":
			if f >= 60 and f < 320 and f % 9 == 0:
				vfx.puff(Vector3(d_x + randf_range(-0.8, 0.8), 0.1, 0.1), Color(0.5, 0.45, 0.4, 0.4), 0.3, 1.1, 28, 0.02)   # poeira
		"h5_dever":
			if f >= 40 and f < 300 and f % 5 == 0:
				var a2 := float(f) * 0.25
				vfx.glow_fx(Vector3(d_x + cos(a2) * 0.8, 0.5 + fmod(float(f) * 0.012, 1.7), sin(a2) * 0.4 + 0.2), "star_04", RUNE, 0.35, 14, 1.2)   # runas orbitam e sobem
	if mid == 1e9:
		pass


# ------------------------------------------------------------------ efeitos por golpe
static func on_hit(id: String, fx: String, f: int, vfx, v_x: float, a_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	var who := id.substr(0, 1)
	match fx:
		"water":
			vfx.slash_arc(p, WATER, float(((f / 7) * 53) % 140) - 70.0, 1.0, 16, dir)
			vfx.ring(p, WATER, 0.2, 2.2, 18, true)
			vfx.burst(p, WATER, 12, 0.14, 18, 0.06)
			vfx.impact(p, "heavy", dir, true, who)
		"dawn":
			vfx.slash_arc(p, RUNE, float(((f / 7) * 53) % 140) - 70.0, 1.3, 16, dir)
			vfx.flare(p, Color(1.0, 0.95, 0.75, 1.0), 2.8, 10)
			vfx.burst(p, GOLD, 10, 0.16, 16, 0.07)
			vfx.impact(p, "heavy", dir, true, who)
		"steam":
			vfx.puff(p, STEAM, 0.15, 0.6, 14, 0.02)
			vfx.burst(p, Color(1.0, 1.0, 1.0, 0.9), 8, 0.14, 12, 0.05)
			vfx.ring(p, STEAM, 0.2, 1.8, 14, true)
			vfx.impact(p, "heavy", dir, true, who)
		"dart":
			vfx.speed_lines(Vector3(v_x, 1.3 + vic_y, 0.4), Color(1.0, 0.85, 0.5, 0.95), 4, 1.6, 8, true)
			vfx.burst(p, Color(1.0, 0.8, 0.4, 0.9), 6, 0.12, 12, 0.05)
			vfx.impact(p, "hit", dir, false, who)
		"mist":
			vfx.puff(p, Color(0.65, 0.5, 0.95, 0.5), 0.3, 1.3, 26, 0.02)
			vfx.ring(p, MIST, 0.2, 2.0, 18, true)
			vfx.slash_arc(p, Color(0.9, 0.85, 1.0, 0.95), float(((f / 7) * 53) % 140) - 70.0, 1.0, 14, dir)
			vfx.impact(p, "heavy", dir, true, who)
		"blade":
			vfx.slash_arc(p, Color(0.88, 0.92, 1.0, 0.95), float(((f / 5) * 61) % 160) - 80.0, 0.9, 10, dir)
			vfx.burst(p, Color(0.85, 0.9, 1.0, 0.9), 5, 0.1, 10, 0.05)
			vfx.impact(p, "hit", dir, false, who)
		"chi":
			vfx.ring(p, CHI, 0.2, 2.4, 20, true)
			vfx.glow_fx(p, "flare_01", CHI, 1.1, 14, 1.4)
			vfx.burst(p, CHI, 10, 0.15, 16, 0.06)
			vfx.impact(p, "heavy", dir, true, who)
		"arcane":
			vfx.slash_arc(p, ARCANE, float(((f / 7) * 53) % 140) - 70.0, 0.9, 14, dir)
			vfx.ring(p, ARCANE, 0.2, 2.0, 18, true)
			vfx.impact(p, "heavy", dir, true, who)
		"crush":
			vfx.impact(p, "heavy", dir, true, who)
			vfx.ring(Vector3(v_x, 0.1, 0.1), Color(0.75, 0.62, 0.5, 0.9), 0.4, 6.0, 26)
			vfx.puff(Vector3(v_x, 1.4, 0.2), Color(0.5, 0.45, 0.4, 0.5), 0.5, 1.4, 30, 0.02)
		"rune":
			vfx.ring(p, RUNE, 0.2, 2.0, 18, true)
			vfx.slash_arc(p, RUNE, float(((f / 7) * 53) % 140) - 70.0, 1.1, 16, dir)
			vfx.burst(p, RUNE, 10, 0.15, 16, 0.06)
			vfx.impact(p, "heavy", dir, true, who)
		_:
			vfx.impact(p, "heavy", dir, true, who)
			vfx.ring(p, Color(1.0, 1.0, 1.0, 0.9), 0.3, 7.0, 24, true)
			vfx.ring(Vector3(v_x, 0.1, 0.1), SILVER, 0.4, 9.0, 32)
			vfx.flare(p, Color(1.0, 0.97, 0.9, 1.0), 4.0, 14)
