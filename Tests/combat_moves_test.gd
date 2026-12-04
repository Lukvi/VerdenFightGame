extends SceneTree
## Fase 1 de combate: normais direcionais (fwd_m, fwd_h, sweep) e aéreos (air_m, air_h/spike).
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
var passed := 0
var failed := 0
func check(c: bool, m: String) -> void:
	if c: passed += 1
	else:
		failed += 1; print("FALHA: ", m)
func _run(sim, first: Dictionary, n: int, watch := "") -> int:
	var idle := {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "grab": false}
	var seen := -1
	for i in n:
		sim.tick([first if i == 0 else idle, idle])
		if watch != "" and seen < 0 and sim.f[0].move_name == watch: seen = i
	return seen
func _init() -> void:
	var idle := {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "grab": false}
	for cid in ["caesar", "razor", "penelope", "trinity", "dan", "marie", "lena", "hethepheres"]:
		var d: Dictionary = CharacterDB.load_character(cid)
		for m in ["air_m", "air_h", "fwd_m", "fwd_h", "sweep"]:
			check(d["moves"].has(m), "%s tem %s" % [cid, m])
		# frente+médio => fwd_m, overhead, avança
		var s = FightSim.new(d, CharacterDB.load_character("dan"))
		s.f[0].x = -1.2; s.f[1].x = 1.5
		var i1: Dictionary = idle.duplicate(); i1["x"] = 1; i1["medium"] = true
		_run(s, i1, 3)
		check(s.f[0].move_name == "fwd_m", cid + ": frente+médio = fwd_m")
		check(s.f[0].x > -1.2, cid + ": fwd_m avança")
		# frente+pesado => fwd_h com lançamento
		s = FightSim.new(d, CharacterDB.load_character("dan"))
		s.f[0].x = -0.3; s.f[1].x = 0.4
		i1 = idle.duplicate(); i1["x"] = 1; i1["heavy"] = true
		var hp0: int = s.f[1].hp
		var airborne := false
		for i in 60:
			s.tick([i1 if i == 0 else idle, idle])
			if s.f[1].y > 0.0: airborne = true
		check(s.f[1].hp < hp0 and airborne, cid + ": fwd_h acerta e lança")
		# agachado+pesado => rasteira (low) derruba
		s = FightSim.new(d, CharacterDB.load_character("dan"))
		s.f[0].x = -0.3; s.f[1].x = 0.4
		i1 = idle.duplicate(); i1["down"] = true; i1["heavy"] = true
		var kd := false
		var low_ok := false
		for i in 70:
			s.tick([i1 if i == 0 else idle, idle])
			if s.f[0].move_name == "sweep" and s.f[0].move.get("height", "") == "low": low_ok = true
			if s.f[1].state == s.f[1].S.DOWN: kd = true
		check(low_ok and kd, cid + ": rasteira baixa derruba")
		# aéreo: médio no ar; pesado no ar = spike (derruba)
		s = FightSim.new(d, CharacterDB.load_character("dan"))
		s.f[0].x = -0.3; s.f[1].x = 0.4
		var up: Dictionary = idle.duplicate(); up["up"] = true
		_run(s, up, 8)
		var am: Dictionary = idle.duplicate(); am["medium"] = true
		_run(s, am, 2)
		check(s.f[0].move_name == "air_m", cid + ": médio no ar = air_m")
		s = FightSim.new(d, CharacterDB.load_character("dan"))
		s.f[0].x = -0.3; s.f[1].x = 0.4
		_run(s, up, 6)
		var ah: Dictionary = idle.duplicate(); ah["heavy"] = true
		var spiked := false
		var hp1: int = s.f[1].hp
		for i in 90:
			s.tick([ah if i == 0 else idle, idle])
			if s.f[1].state == s.f[1].S.DOWN: spiked = true
		check(spiked and s.f[1].hp < hp1, cid + ": air_h (spike) derruba")
	# --- Fase 2: escala, dano do combo e limite de juggle
	var sc = FightSim.new(CharacterDB.load_character("dan"), CharacterDB.load_character("dan"))
	check(is_equal_approx(sc._scale_for(0), 1.0) and is_equal_approx(sc._scale_for(1), 1.0), "escala: 2 primeiros golpes cheios")
	check(is_equal_approx(sc._scale_for(2), 0.9) and is_equal_approx(sc._scale_for(5), 0.6), "escala: curva intermediária")
	check(is_equal_approx(sc._scale_for(30), 0.3), "escala: piso 30%")
	var v = sc.f[1]
	var mv: Dictionary = sc.f[0].moves["fwd_h"]
	v.hp = v.max_hp
	var dmg_first := 0
	for i in 8:
		var h0: int = v.hp
		v.y = 0.5; v.vy = 0.0
		v.state = v.S.IDLE
		v.receive_hit(mv, 1, 1.0, "fwd_h")
		if i == 0: dmg_first = h0 - v.hp
		if i == 5: check(v.juggle_hits == 6 and v.combo_damage > 0, "juggle/combo_damage contam")
		if i == 7: check(h0 - v.hp <= int(round(dmg_first * 0.5)) + 1, "juggle >4 reduz dano a 50%")
	v._end_combo()
	check(v.combo_hits == 0 and v.combo_damage == 0 and v.juggle_hits == 0, "_end_combo zera")
	# --- Fase 3: oki (levantar vulnerável só nos últimos quadros)
	var so = FightSim.new(CharacterDB.load_character("dan"), CharacterDB.load_character("dan"))
	var w = so.f[1]
	w._set_state(w.S.GETUP)
	w.state_frame = 3
	check(w.receive_hit(so.f[0].moves["light"], 1, 1.0, "light") == "", "levantar: início invulnerável")
	w.state_frame = w.GETUP_FRAMES - 4
	check(w.receive_hit(so.f[0].moves["light"], 1, 1.0, "light") == "hit", "levantar: final vulnerável (oki)")
	w._set_state(w.S.DOWN)
	check(w.receive_hit(so.f[0].moves["light"], 1, 1.0, "light") == "", "caído continua invulnerável")
	print("COMBATE FASE 1: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)
