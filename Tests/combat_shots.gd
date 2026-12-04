extends SceneTree
## Captura real: esquiva perfeita, clash, clash de ultimates e dano visual. godot --path . -s Tests/combat_shots.gd -- <dir>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
var f = null
var n := 0
var dir := "/tmp"
var stage := 0
var st := 0        # quadros no estágio
var dodge_delay := -1
var clash_delay := -1
var NEUTRAL := {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false, "form_a": false, "form_b": false}
func shot(k: String) -> void:
	root.get_texture().get_image().save_png("%s/cb_%s.png" % [dir, k])
	print("captura ", k, " stage ", stage)
func _mk(a: String, b: String):
	var s := FightSim.new(CharacterDB.load_character(a), CharacterDB.load_character(b))
	s.f[0].x = -0.55; s.f[1].x = 0.55; s.f[0].facing = 1; s.f[1].facing = -1
	return s
func _find() -> void:
	for d in range(0, 20):
		var s = _mk("marie", "trinity")
		s.f[0]._start_move("heavy")
		for t in 40:
			if t == d: s.f[1]._start_dash(1)
			s.tick([{}, {}])
			for e in s.last_events:
				if e["type"] == "perfect_dodge" and dodge_delay < 0: dodge_delay = d
	clash_delay = 2
	print("delays: dodge=", dodge_delay, " clash=", clash_delay)
func _new(a: String, b: String, arena: String) -> void:
	if f != null:
		f.queue_free()
	f = FightScene.new()
	f.ids = [a, b]; f.mode = "versus"; f.arena_id = arena; f.cpu_cfg = [-1, -1]
	f.scripted = func(_p): return NEUTRAL
	root.add_child(f)
	st = 0
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		_find()
		stage = int(a[1]) if a.size() > 1 else 0
		match stage:
			2: _new("marie", "marie", "cemetery")
			3: _new("trinity", "marie", "cemetery")
			4, 5: _new("marie", "trinity", "cemetery")
			_: _new("marie", "trinity", "cemetery")
		return false
	st += 1
	var sim = f.sim
	match stage:
		0:   # esquiva perfeita
			if f.intro > 0: st = 0; return false
			if st == 2:
				sim.f[0].x = -0.55; sim.f[1].x = 0.55
				sim.f[0]._start_move("heavy")
			if st == 2 + dodge_delay: sim.f[1]._start_dash(1)
			if f.slow_left > 0 and f.slow_left == 36: shot("1_esquiva_perfeita")
			if sim.f[1].perfect_left > 0 and st > 2 + dodge_delay + 18 and not FileAccess.file_exists("%s/cb_2_bonus_dourado.png" % dir):
				shot("2_bonus_dourado")
			if st > 120: return true
		1:   # clash de golpes
			if f.intro > 0: st = 0; return false
			if st == 2:
				sim.f[0].x = -0.55; sim.f[1].x = 0.55
				sim.f[0]._start_move("heavy")
			if st == 2 + clash_delay: sim.f[1]._start_move("heavy")
			for e in sim.last_events:
				if e["type"] == "clash": clash_seen = st
			if clash_seen > 0 and st == clash_seen + 3: shot("3_clash")
			if st > 90: return true
		2:   # clash de ultimates
			if f.intro > 0: st = 0; return false
			if st == 2:
				sim.f[0].x = -0.55; sim.f[1].x = 0.55
				sim.f[0]._start_move("ult_m1"); sim.f[1]._start_move("ult_m1")
			for e in sim.last_events:
				if e["type"] == "ult_clash": uc_seen = st
			if uc_seen > 0 and st == uc_seen + 4: shot("4_clash_ultimates")
			if st > 120: return true
		3:   # dano visual progressivo
			if f.intro > 0: st = 0; return false
			if st == 20: shot("5_dano_0_cheio")
			if st == 21:
				sim.f[0].hp = int(0.45 * sim.f[0].max_hp)
				sim.f[1].hp = int(0.12 * sim.f[1].max_hp)
			if st == 60: shot("6_dano_progressivo")
			if st > 62:
				print("fim. clash_seen=", clash_seen, " uc_seen=", uc_seen)
				return true
		4:   # prensa na parede
			if f.intro > 0: st = 0; return false
			if st == 2:
				var h: float = sim.arena_half
				sim.f[1].x = h - 0.05
				sim.f[0].x = h - 0.7
			if st == 150: sim.f[0]._start_move("heavy")
			for e in sim.last_events:
				if e["type"] == "wall_splat": clash_seen = st
			if clash_seen > 0 and st == clash_seen + 4: shot("7_prensa_parede")
			if st > 230:
				print("fim. splat=", clash_seen)
				return true
		5:   # finalização contextual
			if f.intro > 0: st = 0; return false
			if st == 2:
				f.wins[0] = 1
				var h2: float = sim.arena_half if not center else 0.0
				sim.f[1].x = h2 - 0.05 if not center else 0.4
				sim.f[0].x = h2 - 0.7 if not center else -0.3
				sim.f[1].hp = 1
				sim.f[0]._start_move("light")
			if st == 90:
				print("DBG cam=", f.cam.global_position, " look fov=", f.cam.fov, " f0.x=", sim.f[0].x, " f1.x=", sim.f[1].x, " views=", f.views[0].global_position, f.views[1].global_position, " cine_start=", f.cine_start, " vis=", f.views[0].visible)
			if st == 48: shot("10_ko_selos")
			if st == 90: shot("8_finalizacao_contextual" + ("_centro" if center else ""))
			if st == 120: shot("9_finalizacao_inicio" + ("_centro" if center else ""))
			if st > 200:
				print("fim. tags=", f.fin_ctx)
				return true
	if n > 4000:
		print("TIMEOUT stage ", stage)
		return true
	return false
var center := OS.get_cmdline_user_args().size() > 2
var clash_seen := 0
var uc_seen := 0
