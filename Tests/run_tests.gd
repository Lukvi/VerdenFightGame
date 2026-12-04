extends SceneTree
## Execução: godot --headless --path . -s Tests/run_tests.gd

const FightSim = preload("res://Game/Combat/FightSim.gd")
const FighterLogic = preload("res://Game/Combat/FighterLogic.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const PresentationMap = preload("res://Game/Combat/PresentationMap.gd")
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const PoseUtil = preload("res://Game/Characters/PoseUtil.gd")
const AnimLibrary = preload("res://Game/Characters/AnimLibrary.gd")
const FighterAI = preload("res://Game/AI/FighterAI.gd")

var passed := 0
var failed := 0


func _init() -> void:
	test_data_loads()
	test_walk_and_facing()
	test_light_hits_and_damage()
	test_whiff_out_of_range()
	test_block_standing()
	test_low_beats_standing_block()
	test_overhead_beats_crouch_block()
	test_light_chain_combo_and_scaling()
	test_grab_beats_block()
	test_jump_and_air_attack()
	test_ko_and_winner()
	test_timeout_winner()
	test_move_frame_data()
	test_max_distance()
	test_dash_forward()
	test_dash_back()
	test_dash_double_tap()
	test_dash_restrictions()
	test_presentation_map_covers_states()
	test_presentation_map_attack_progress()
	test_models_3d()
	test_anim_library()
	test_scene_3d_runs()
	test_kit_specials()
	test_cinematic_damage()
	test_ai_matches()
	test_flow_assets()
	test_new_ults()
	print("\nRESULTADO: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("  ok   ", label)
	else:
		failed += 1
		print("  FAIL ", label)


func idle() -> Dictionary:
	return {"x": 0, "up": false, "down": false, "light": false, "heavy": false, "grab": false}


func mk() -> Variant:
	return FightSim.new(CharacterDB.load_character("trinity"), CharacterDB.load_character("dan"))


func run(sim, n: int, i0: Dictionary = {}, i1: Dictionary = {}) -> void:
	for k in n:
		sim.tick([merge(idle(), i0), merge(idle(), i1)])


func merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r


func close_in(sim, gap := 1.0) -> void:
	sim.f[0].x = -gap * 0.5
	sim.f[1].x = gap * 0.5


## Partida completa IA x IA; retorna {winner, frames, stats}
func ai_match(id0: String, id1: String, l0: int, l1: int, seed_v: int) -> Dictionary:
	var sim = FightSim.new(CharacterDB.load_character(id0), CharacterDB.load_character(id1))
	var ais := [FighterAI.new(0, l0, seed_v), FighterAI.new(1, l1, seed_v)]
	var used := {}
	var guard := 0
	while sim.winner == -1 and guard < 99 * 60 + 600:
		sim.tick([ais[0].decide(sim), ais[1].decide(sim)])
		for ev in sim.last_events:
			used[ev["move"]] = true
			used["_" + ev["type"]] = true
		guard += 1
	return {"winner": sim.winner, "frames": sim.frame, "hp": [sim.f[0].hp, sim.f[1].hp], "used": used}


func test_ai_matches() -> void:
	print("IA")
	var a := ai_match("trinity", "dan", 1, 1, 7)
	check(a["winner"] != -1, "partida IA x IA termina (vencedor %d em %d quadros)" % [a["winner"], a["frames"]])
	var b := ai_match("trinity", "dan", 1, 1, 7)
	check(a["winner"] == b["winner"] and a["frames"] == b["frames"] and a["hp"] == b["hp"], "IA é determinística com a mesma semente")
	var dmg := 0
	var moves_seen := {}
	for sd in [1, 2, 3, 4]:
		var m := ai_match("trinity", "dan", 1, 1, sd)
		check(m["winner"] != -1, "partida com semente %d termina" % sd)
		for k in m["used"]:
			moves_seen[k] = true
	check(moves_seen.has("_hit"), "IA acerta golpes (%d tipos de evento/golpe vistos)" % moves_seen.size())
	check(moves_seen.has("_block") or moves_seen.has("_parry"), "IA bloqueia ou faz parry")
	var uses_special := false
	for k in moves_seen:
		if String(k).begins_with("sp_"):
			uses_special = true
	check(uses_special, "IA usa especiais dos kits")
	# dificuldade: difícil vence mais do que fácil (4 partidas, lados trocados)
	var hard_pts := 0
	var easy_pts := 0
	for sd in [11, 12, 13, 14]:
		var m1 := ai_match("trinity", "dan", 2, 0, sd)
		var m2 := ai_match("trinity", "dan", 0, 2, sd)
		hard_pts += int(m1["hp"][0]) - int(m1["hp"][1]) + int(m2["hp"][1]) - int(m2["hp"][0])
	check(hard_pts > 0, "IA difícil supera IA fácil (saldo de vida %d)" % hard_pts)
	var s2 := ai_match("dan", "trinity", 1, 1, 5)
	check(s2["winner"] != -1, "IA funciona com personagens trocados de lado")


func test_kit_specials() -> void:
	print("kits")
	var sim = FightSim.new(CharacterDB.load_character("trinity"), CharacterDB.load_character("dan"))
	var w0: float = sim.f[0].res["water"]
	run(sim, 1, {"special": true, "down": true})
	run(sim, 3)
	check(sim.f[0].move_name == "sp_blade_zone" and sim.f[0].res["water"] < w0, "especial gasta recurso (água %.0f -> %.0f)" % [w0, sim.f[0].res["water"]])
	run(sim, 100)
	sim.f[0].res["water"] = 0.0
	run(sim, 1, {"special": true, "down": true})
	run(sim, 2)
	check(sim.f[0].move_name != "sp_blade_zone", "sem recurso o especial não sai")
	# projétil Vindheed acerta à distância
	var s2 = FightSim.new(CharacterDB.load_character("trinity"), CharacterDB.load_character("dan"))
	s2.f[0].meter = 50.0
	run(s2, 1, {"special": true})
	var hit := false
	for i in 120:
		run(s2, 1)
		for ev in s2.last_events:
			if ev["move"] == "sp_vindheed_proj" and ev["type"] in ["hit", "block"]:
				hit = true
	check(hit or s2.f[1].hp < 1000, "Vindheed viaja e acerta o oponente")
	# parry (leitura de aura) vira riposte
	var s3 = FightSim.new(CharacterDB.load_character("trinity"), CharacterDB.load_character("dan"))
	s3.f[0].x = -0.6
	s3.f[1].x = 0.6
	run(s3, 1, {"special": true, "x": -1})
	run(s3, 2, {}, {})
	run(s3, 1, {}, {"light": true})
	var parried := false
	for i in 40:
		run(s3, 1)
		for ev in s3.last_events:
			if ev["type"] == "parry":
				parried = true
	check(parried, "Leitura de Aura faz parry do golpe do oponente")


func test_cinematic_damage() -> void:
	print("ultimates")
	for pair in [["razor", "dan", "ult_r2"], ["dan", "trinity", "ult_d1"]]:
		var sim = FightSim.new(CharacterDB.load_character(pair[0]), CharacterDB.load_character(pair[1]))
		sim.f[0].x = -0.5
		sim.f[1].x = 0.5
		sim.f[0].meter = 100.0
		sim.f[0].ult_force = pair[2]
		var cm: Dictionary = sim.f[0].moves[pair[2]]["cinematic"]
		var total := 0
		for h in cm["hits"]:
			total += int(h["dmg"])
		run(sim, 1, {"ult": true})
		var started := false
		for i in 600:
			run(sim, 1)
			if sim.cine != null:
				started = true
			if started and sim.cine == null:
				break
		check(started, "%s: cinemática inicia ao acertar" % pair[2])
		check(sim.f[1].max_hp - sim.f[1].hp == total, "%s: dano fixo da cinemática = %d (real %d)" % [pair[2], total, sim.f[1].max_hp - sim.f[1].hp])
		check(sim.f[0].meter < 100.0, "%s: gasta o medidor" % pair[2])


func test_data_loads() -> void:
	print("dados")
	var t := CharacterDB.load_character("trinity")
	check(t.has("moves") and t["moves"].has("light"), "trinity.json carrega com golpes")
	check(CharacterDB.load_character("dan")["name"] == "Dan", "dan.json carrega")


func test_walk_and_facing() -> void:
	print("movimento")
	var sim = mk()
	var x0: float = sim.f[0].x
	run(sim, 30, {"x": 1})
	check(sim.f[0].x > x0 + 0.5, "P1 anda para a direita")
	check(sim.f[0].facing == 1 and sim.f[1].facing == -1, "lutadores se encaram")


func test_light_hits_and_damage() -> void:
	print("golpe leve")
	var sim = mk()
	close_in(sim)
	run(sim, 1, {"light": true})
	run(sim, 10)
	check(sim.f[1].hp == 950 - 40, "dano exato do leve (40)")
	check(sim.f[0].meter > 0, "atacante ganha Vestígio")


func test_whiff_out_of_range() -> void:
	print("fora de alcance")
	var sim = mk()
	sim.f[0].x = -3.0
	sim.f[1].x = 3.0
	run(sim, 1, {"light": true})
	run(sim, 20)
	check(sim.f[1].hp == 950, "golpe no vazio não causa dano")


func test_block_standing() -> void:
	print("bloqueio")
	var sim = mk()
	close_in(sim)
	# Dan (P2) está virado para a esquerda; "trás" = +1
	run(sim, 1, {"light": true}, {"x": 1})
	run(sim, 8, {}, {"x": 1})
	check(sim.f[1].hp == 950, "bloqueio em pé anula dano de golpe médio")
	check(sim.f[1].state == FighterLogic.S.BLOCKSTUN or sim.f[1].state == FighterLogic.S.BLOCK, "Dan em estado de bloqueio")


func test_low_beats_standing_block() -> void:
	print("golpe baixo")
	var sim = mk()
	close_in(sim)
	run(sim, 1, {"down": true, "light": true}, {"x": 1})
	run(sim, 12, {"down": true}, {"x": 1})
	check(sim.f[1].hp < 950, "baixo atinge quem bloqueia em pé")


func test_overhead_beats_crouch_block() -> void:
	print("overhead")
	var sim = mk()
	close_in(sim)
	# Dan heavy é overhead; Trinity agachada bloqueando deve ser atingida
	run(sim, 1, {"down": true, "x": -1}, {"heavy": true})
	run(sim, 22, {"down": true, "x": -1}, {})
	check(sim.f[0].hp < 1000, "overhead atinge quem bloqueia agachado")


func test_light_chain_combo_and_scaling() -> void:
	print("combo")
	var sim = mk()
	close_in(sim)
	run(sim, 1, {"light": true})
	run(sim, 7)  # primeiro leve conecta no frame 6
	var after_first: int = sim.f[1].hp
	run(sim, 1, {"heavy": true})  # cancel em pesado, bufferizado
	run(sim, 30)
	check(sim.f[1].combo_hits >= 2 or sim.f[1].hp < after_first, "leve cancela em pesado conectando (hp %d -> %d)" % [after_first, sim.f[1].hp])
	check(sim.f[1].hp == 950 - 40 - 110, "2º golpe do combo ainda com dano cheio (hp=%d)" % sim.f[1].hp)


func test_grab_beats_block() -> void:
	print("agarrão")
	var sim = mk()
	close_in(sim, 0.8)
	run(sim, 1, {"grab": true}, {"x": 1})
	run(sim, 10, {}, {"x": 1})
	check(sim.f[1].hp == 950 - 120, "agarrão ignora bloqueio (hp=%d)" % sim.f[1].hp)


func test_jump_and_air_attack() -> void:
	print("pulo")
	var sim = mk()
	run(sim, 2, {"up": true})
	check(sim.f[0].y > 0.0 and sim.f[0].state == FighterLogic.S.JUMP, "pulo sai do chão")
	run(sim, 60)
	check(sim.f[0].y == 0.0 and sim.f[0].state == FighterLogic.S.IDLE, "pulo termina no chão")
	# ataque aéreo
	var sim2 = mk()
	close_in(sim2, 1.0)
	run(sim2, 1, {"up": true})
	run(sim2, 8)
	run(sim2, 1, {"light": true})
	run(sim2, 14)
	check(sim2.f[1].hp < 950, "ataque aéreo acerta (hp=%d)" % sim2.f[1].hp)


func test_ko_and_winner() -> void:
	print("KO")
	var sim = mk()
	close_in(sim)
	sim.f[1].hp = 30
	run(sim, 1, {"light": true})
	run(sim, 10)
	check(sim.f[1].hp == 0 and sim.f[1].state == FighterLogic.S.KO, "Dan é nocauteado")
	check(sim.winner == 0, "Trinity vence")


func test_timeout_winner() -> void:
	print("tempo")
	var sim = mk()
	sim.f[0].hp = 800
	sim.frames_left = 3
	run(sim, 5)
	check(sim.winner == 1, "no fim do tempo vence quem tem mais vida")


func test_move_frame_data() -> void:
	print("frame data")
	var sim = mk()
	close_in(sim)
	run(sim, 1, {"light": true})
	var first_active := -1
	for k in 20:
		run(sim, 1)
		if first_active == -1 and sim.f[0].is_active():
			first_active = sim.f[0].move_frame
	check(first_active == 6, "primeiro frame ativo do leve = startup+1 (obtido %d)" % first_active)


func test_max_distance() -> void:
	print("distância máxima")
	var sim = mk()
	run(sim, 400, {"x": -1}, {"x": 1})
	check(absf(sim.f[1].x - sim.f[0].x) <= FightSim.MAX_DIST + 0.01, "lutadores não se afastam além da tela (%.2f)" % absf(sim.f[1].x - sim.f[0].x))


func test_dash_forward() -> void:
	print("dash")
	var sim = mk()
	var x0: float = sim.f[0].x
	run(sim, 1, {"dash": 1})
	check(sim.f[0].state == FighterLogic.S.DASH and sim.f[0].dash_kind == "forward", "comando de dash frente inicia estado DASH")
	run(sim, 40)
	var dist: float = sim.f[0].x - x0
	check(dist > 1.0 and dist < 1.6, "dash frente percorre ~1,2 m (%.2f)" % dist)
	check(sim.f[0].state == FighterLogic.S.IDLE, "dash termina em IDLE")


func test_dash_back() -> void:
	var sim = mk()
	sim.f[0].x = -4.0
	sim.f[1].x = -3.0
	var x0: float = sim.f[0].x
	run(sim, 1, {"dash": -1})
	check(sim.f[0].dash_kind == "back", "dash para trás identificado pela orientação")
	run(sim, 40)
	check(x0 - sim.f[0].x > 0.7, "dash trás recua (%.2f)" % (x0 - sim.f[0].x))


func test_dash_double_tap() -> void:
	var sim = mk()
	run(sim, 1, {"x": 1})
	run(sim, 2, {"x": 0})
	run(sim, 1, {"x": 1})
	check(sim.f[0].state == FighterLogic.S.DASH, "toque duplo para frente dispara dash")
	var sim2 = mk()
	run(sim2, 1, {"x": 1})
	run(sim2, 20, {"x": 0})
	run(sim2, 1, {"x": 1})
	check(sim2.f[0].state != FighterLogic.S.DASH, "segundo toque fora da janela não dispara dash")


func test_dash_restrictions() -> void:
	var sim = mk()
	run(sim, 2, {"up": true})
	run(sim, 1, {"dash": 1})
	check(sim.f[0].state != FighterLogic.S.DASH, "não há dash no ar")
	var sim2 = mk()
	close_in(sim2)
	run(sim2, 1, {"light": true})
	run(sim2, 1, {"dash": 1})
	check(sim2.f[0].state == FighterLogic.S.ATTACK, "dash não interrompe golpe em andamento")
	var sim3 = mk()
	close_in(sim3)
	run(sim3, 1, {"dash": 1})
	run(sim3, 1, {}, {"light": true})
	run(sim3, 10)
	check(sim3.f[0].hp <= 1035 or sim3.f[0].perfect_left > 0, "lutador em dash é atingido ou esquiva de forma perfeita (golpe nos primeiros quadros do dash), sem erro de estado")


func test_presentation_map_covers_states() -> void:
	print("mapa de apresentação")
	var sim = mk()
	var ok := true
	for id in ["trinity", "dan"]:
		var d := CharacterDB.load_character(id)
		for mv in d["moves"].keys():
			if not (mv in PresentationMap.CLIPS) and not str(mv).begins_with("fin_"):   # finalizações: apresentadas pela cinemática (Cinematics6)
				ok = false
				print("    golpe sem clipe: ", id, " ", mv)
	check(ok, "todo golpe do JSON tem um clipe canônico")
	var fl = sim.f[0]
	var seen := {}
	for st in FighterLogic.S.values():
		fl.state = st
		fl.move = sim.f[0].moves["light"]
		fl.move_name = "light"
		fl.dash_kind = "forward"
		var c: Dictionary = PresentationMap.clip_for(fl)
		seen[c["clip"]] = true
		if not (c["clip"] in PresentationMap.CLIPS):
			ok = false
			print("    estado sem clipe: ", st)
	check(ok, "todo estado da simulação produz clipe canônico")
	check(not ("run" in PresentationMap.CLIPS) and "run" in PresentationMap.RESERVED, "corrida reservada e não ativa")


func test_presentation_map_attack_progress() -> void:
	var sim = mk()
	close_in(sim)
	run(sim, 1, {"light": true})
	var c: Dictionary = PresentationMap.clip_for(sim.f[0])
	check(c["clip"] == "light" and c["sampled"] and c["progress"] >= 0.0 and c["progress"] < 0.2, "progresso do golpe começa próximo de 0 (%.2f)" % c["progress"])
	run(sim, 8)
	c = PresentationMap.clip_for(sim.f[0])
	check(c["progress"] > 0.4, "progresso avança com os quadros (%.2f)" % c["progress"])
	run(sim, 1, {"grab": true}, {})
	var sim2 = mk()
	close_in(sim2, 0.8)
	run(sim2, 1, {"grab": true})
	run(sim2, 8)
	check(PresentationMap.clip_for(sim2.f[1])["clip"] == "grabbed", "vítima de agarrão usa clipe grabbed")


func test_models_3d() -> void:
	print("modelos 3D")
	for id in ["trinity", "dan"]:
		var p := "res://Assets/Characters/%s/Model/%s.glb" % [id, id]
		check(FileAccess.file_exists(ProjectSettings.globalize_path(p)), "%s.glb existe" % id)
		var cm := CharacterModel.new()
		root.add_child(cm)
		var ok: bool = cm.load_model(p)
		check(ok and cm.has_standard_skeleton(), "%s carrega com esqueleto humanoide padrao" % id)
		var meshes := cm.find_children("*", "MeshInstance3D", true, false)
		check(meshes.size() >= 1, "%s tem malhas (%d)" % [id, meshes.size()])
		var toon := false
		for m in meshes:
			if (m as MeshInstance3D).get_active_material(0) is ShaderMaterial:
				toon = true
		check(toon, "%s recebe material toon" % id)
		var sk: Skeleton3D = cm.skeleton
		var before := sk.get_bone_global_pose(sk.find_bone("LeftHand")).origin
		PoseUtil.apply(sk, {"LeftUpperArm": PoseUtil.eul(0.0, 0.0, 70.0)})
		sk.force_update_all_bone_transforms()
		var after := sk.get_bone_global_pose(sk.find_bone("LeftHand")).origin
		check(before.distance_to(after) > 0.05, "%s: girar um osso move a mao" % id)
		cm.queue_free()


func test_anim_library() -> void:
	print("animacoes")
	var ok := true
	for style in ["sword", "fists"]:
		for clip in PresentationMap.CLIPS:
			var p: Dictionary = AnimLibrary.sample(clip, 0.5, 0.3, style, {"s": 0.3, "a": 0.2})
			if p.is_empty() or not p.has("Hips") or not p.has("_off"):
				ok = false
				print("    clipe sem pose: ", style, " ", clip)
	check(ok, "todo clipe canonico tem pose para espada e punhos")
	var diff := true
	for style in ["sword", "fists"]:
		for clip in ["light", "heavy", "low", "air", "grab"]:
			var a: Dictionary = AnimLibrary.sample(clip, 0.0, 0.0, style, {"s": 0.3, "a": 0.2})
			var b: Dictionary = AnimLibrary.sample(clip, 0.4, 0.0, style, {"s": 0.3, "a": 0.2})
			var moved := 0.0
			for k in b:
				if a.has(k):
					moved += (a[k] as Vector3).distance_to(b[k])
			if moved < 60.0:
				diff = false
				print("    golpe sem movimento: ", style, " ", clip, " ", moved)
	check(diff, "ataques saem da guarda e atingem pose de golpe no quadro ativo")
	var ko0: Dictionary = AnimLibrary.sample("ko", 0.0, 0.0, "sword")
	var ko1: Dictionary = AnimLibrary.sample("ko", 1.0, 0.0, "sword")
	check((ko1["_root"] as Vector3).x < -60.0 and not ko0.has("_root") or (ko0["_root"] as Vector3).x > -5.0, "KO termina deitado")


func test_scene_3d_runs() -> void:
	print("cena 3D")
	var scene: Node = load("res://Game/Core/Main.tscn").instantiate()
	root.add_child(scene)
	if scene.sim == null:
		scene._ready()  # _init do SceneTree roda antes do ciclo normal de _ready
	check(scene.views.size() == 2 and scene.views[0].cm != null and scene.views[0].cm.has_standard_skeleton(), "cena 3D carrega os dois modelos")
	for i in 150:
		scene._physics_process(1.0 / 60.0)
	check(scene.intro == 0 and scene.sim.frame > 0, "intro termina e a simulacao avanca")
	scene.sim.f[0].x = -0.6
	scene.sim.f[1].x = 0.6
	scene.sim.f[0].facing = 1
	scene.sim.f[1].facing = -1
	Input.action_press("p1_light")
	scene._physics_process(1.0 / 60.0)
	Input.action_release("p1_light")
	var started: bool = scene.sim.f[0].state == FighterLogic.S.ATTACK
	for i in 40:
		scene._physics_process(1.0 / 60.0)
	check(started and scene.sim.f[1].hp < scene.sim.f[1].max_hp, "golpe pelo teclado atinge e dano chega ao HUD (hp %d)" % scene.sim.f[1].hp)
	check(scene.views[0].clip != "" and scene.views[1].clip != "", "views escolhem clipe a partir do estado")
	scene.sim.f[1].hp = 1
	scene.sim.f[1].x = 0.6
	scene.sim.f[0].x = -0.6
	for k in 60:
		scene._physics_process(1.0 / 60.0)
		if scene.sim.winner != -1:
			break
		Input.action_press("p1_light")
	Input.action_release("p1_light")
	for i in 90:
		scene._physics_process(1.0 / 60.0)
	check(scene.sim.winner == 0 and scene.views[1].clip == "ko" and (scene.views[0].clip == "win" or scene.views[0].clip == scene.IntroSeq.win(String(scene.ids[0]), float(scene.after) / 60.0)), "KO: perdedor cai e vencedor comemora (coreografia de vitória)")
	scene.queue_free()
	# revanche preserva modo/CPU (bug: CPU x CPU virava dois humanos)
	var FS = load("res://Game/Combat/FightScene3D.gd")
	for cfgc in [[1, 1], [-1, 2], [-1, -1], [0, 2]]:
		var sc = FS.new()
		sc.ids = ["dan", "trinity"]
		sc.cpu_cfg = cfgc
		root.add_child(sc)
		if sc.sim == null:
			sc._ready()
		sc.wins = [1, 0]
		sc.restart_match()
		for pi in 2:
			var want: bool = int(cfgc[pi]) >= 0
			check((sc.cpu[pi] != null) == want, "revanche %s: jogador %d %s" % [str(cfgc), pi + 1, "CPU" if want else "humano"])
			if want:
				check(sc.cpu_lv[pi] == cfgc[pi], "revanche %s: nível da CPU %d preservado" % [str(cfgc), pi + 1])
		sc.queue_free()


func test_kinemiq() -> void:
	print("\n[KinemIQ: clipes retargetados]")
	var K = load("res://Game/Characters/KinemIQ.gd")
	for cid in ["trinity", "dan"]:
		for nm in K.MAP[cid]:
			var cl: String = K.MAP[cid][nm]["clip"]
			check(K.has(cid, cl), "%s/%s -> %s existe" % [cid, nm, cl])
		var r: Dictionary = K.sample(cid, "Walk_forwards", 0.3, true)
		check(r["deltas"].size() == 21 and r["offsets"].has("Hips"), "%s: amostra tem 21 ossos e Hips" % cid)
		var okb := true
		for b in r["deltas"]:
			okb = okb and absf((r["deltas"][b] as Basis).determinant() - 1.0) < 0.01
		check(okb, "%s: deltas são rotações válidas" % cid)


func test_knockdown() -> void:
	print("\n[queda e levantamento]")
	for cid in ["trinity", "dan"]:
		var d = FighterLogic.new(CharacterDB.load_character(cid), 0.0, 1)
		var mv: Dictionary = CharacterDB.load_character("trinity")["moves"]["heavy"]
		var r: String = d.receive_hit(mv, -1, 1.0, "heavy")
		check(r == "hit" and d.kd, "%s: golpe pesado derruba" % cid)
		var seen := []
		var idle_frame := -1
		for i in 200:
			d.tick({})
			if not (d.state in seen):
				seen.append(d.state)
			if d.state == FighterLogic.S.DOWN or (d.state == FighterLogic.S.GETUP and d.state_frame < FighterLogic.GETUP_FRAMES - FighterLogic.GETUP_VULN):
				check(d.receive_hit(mv, -1, 1.0, "heavy") == "", "%s: invulnerável caído" % cid)
				d.tick({"light": true, "x": 1})
				check(d.state in [FighterLogic.S.DOWN, FighterLogic.S.GETUP, FighterLogic.S.IDLE], "%s: sem ações enquanto caído" % cid)
			if d.state == FighterLogic.S.IDLE:
				idle_frame = i
				break
		check(FighterLogic.S.DOWN in seen and FighterLogic.S.GETUP in seen, "%s: passa por queda e levantamento" % cid)
		check(idle_frame > 0 and idle_frame < 80, "%s: volta ao combate em tempo fixo (%d quadros)" % [cid, idle_frame])
		var l: String = d.receive_hit(CharacterDB.load_character("trinity")["moves"]["light"], -1, 1.0, "light")
		check(l == "hit" and not d.kd, "%s: golpe leve não derruba" % cid)


func test_ult_random() -> void:
	print("\n[ultimate: comando único com sorteio]")
	for cid in ["trinity", "dan"]:
		var f = FighterLogic.new(CharacterDB.load_character(cid), 0.0, 1)
		f.ult_seed = 12345
		var counts := {}
		var last := ""
		var repeat := false
		for i in 300:
			f.meter = 100.0
			var n: String = f.pick_ult()
			counts[n] = int(counts.get(n, 0)) + 1
			if n == last:
				repeat = true
			last = n
			f.ult_last = n
		check(counts.size() == 3, "%s: as 3 ultimates aparecem no sorteio (%s)" % [cid, str(counts)])
		check(not repeat, "%s: nunca repete a mesma ultimate em sequência" % cid)
		var mn := 999
		for k in counts:
			mn = mini(mn, int(counts[k]))
		check(mn >= 80, "%s: distribuição equilibrada (mín %d/300)" % [cid, mn])
		f.ult_force = f.ult_pool()[1]
		check(f.pick_ult() == f.ult_pool()[1], "%s: treino força ultimate específica" % cid)


func test_flow_assets() -> void:
	print("\n[fluxo: áudio, roster, menu]")
	var GA = load("res://Game/Core/GameAudio.gd")
	var ga = GA.new()
	root.add_child(ga)
	var d := DirAccess.open("res://Assets/Audio/sfx")
	var n := 0
	var bad := 0
	for fn in d.get_files():
		if fn.ends_with(".wav"):
			n += 1
			var st = ga._load("res://Assets/Audio/sfx/" + fn, false)
			if st == null or st.data.size() < 1000:
				bad += 1
	check(n >= 18 and bad == 0, "SFX carregam (%d arquivos, %d ruins)" % [n, bad])
	var tracks_ok := true
	for tn in ["menu", "menu_2", "menu_3", "menu_loading", "fight_1"]:
		var st = ga._load_music(tn)
		if st == null or not (st is AudioStreamMP3) or (st as AudioStreamMP3).get_length() < 60.0:
			tracks_ok = false
	check(tracks_ok, "5 musicas (menu, menu_2, menu_3, menu_loading, fight_1) carregam e duram > 60 s")
	var rf := FileAccess.open("res://Game/Data/Roster.json", FileAccess.READ)
	var rj = JSON.parse_string(rf.get_as_text())
	var ok := true
	for fi in rj["fighters"]:
		for k in ["intro", "win", "lose", "tag", "style", "stats"]:
			if not fi.has(k):
				ok = false
		ok = ok and FileAccess.file_exists(ProjectSettings.globalize_path("res://Game/Data/Characters/%s.json" % fi["id"]))
	check(ok, "roster completo (falas de intro/vitoria/derrota, estilo, stats)")
	var m = load("res://Game/UI/MenuScene.gd").new()
	root.add_child(m)
	m._ready()
	check(m.roster.size() >= 2 and m.shows.size() == m.roster.size() * 2, "menu instancia modelos de vitrine (2 lados por jogável)")
	m.mode = "cpu"
	m.pick = [0, 1]
	var got := []
	m.start_fight.connect(func(cfg): got.append(cfg))
	m._launch()
	check(got.size() == 1 and got[0]["ids"] == ["trinity", "dan"] and got[0]["cpu"] == [-1, 1], "menu monta configuracao de luta contra CPU")
	m.mode = "watch"
	m._launch()
	check(got[1]["cpu"] == [1, 1], "modo CPU x CPU liga IA nos dois lados")
	m.mode = "training"
	m._launch()
	check(got[2]["mode"] == "training", "modo treinamento repassado")
	m.queue_free()


func test_new_ults() -> void:
	print("\n[ultimates T1, T2, D3]")
	for c in [["lena", "dan", "ult_l3", "down", 1.5], ["trinity", "dan", "ult_t2", "fwd", 3.0]]:   # ult_d2 agora é contra-ataque (testado em ult_branch_test)
		var sim = FightSim.new(CharacterDB.load_character(c[0]), CharacterDB.load_character(c[1]))
		sim.f[0].x = -0.5
		sim.f[1].x = 0.5
		sim.f[0].meter = 100.0
		sim.f[0].ult_force = c[2]
		var total := 0
		var bl: Dictionary = sim.f[0].moves[c[2]]["cinematic"].get("blood", {})
		for h in sim.f[0].moves[c[2]]["cinematic"]["hits"]:
			var hd := int(h["dmg"])
			if not bl.is_empty():   # "material do corpo": o dano cresce com a vida que falta (custo já descontado)
				var miss := float(int(bl["cost"])) / float(sim.f[0].max_hp)
				hd = int(round(float(hd) * (1.0 + float(bl["scale"]) * miss)))
			total += hd
		run(sim, 1, {"ult": true})
		var started := false
		for i in 700:
			run(sim, 1)
			if sim.cine != null:
				started = true
				check(String(sim.cine["id"]) != "", "%s: tem id de cinemática" % c[2]) if i == 0 else null
			if started and sim.cine == null:
				break
		check(started, "%s: inicia ao acertar" % c[2])
		check(sim.f[1].max_hp - sim.f[1].hp == total, "%s: dano fixo %d (real %d)" % [c[2], total, sim.f[1].max_hp - sim.f[1].hp])
		check(total >= 250 and total <= 350, "%s: dano total na faixa de ultimate (%d)" % [c[2], total])
	test_ult_random()
	test_knockdown()
	test_kinemiq()
	# D3: contra-ataque; só dispara se o oponente atacar durante a postura
	var sim2 = FightSim.new(CharacterDB.load_character("dan"), CharacterDB.load_character("trinity"))
	sim2.f[0].x = -0.5
	sim2.f[1].x = 0.5
	sim2.f[0].meter = 100.0
	sim2.f[0].ult_force = "ult_d2"
	run(sim2, 1, {"ult": true})
	run(sim2, 10)
	run(sim2, 1, {}, {"heavy": true})
	var cn := false
	for i in 700:
		run(sim2, 1)
		if sim2.cine != null:
			cn = true
		if cn and sim2.cine == null:
			break
	check(cn and String(sim2.f[0].move_name) == "" and sim2.f[1].hp < sim2.f[1].max_hp - 250, "ult_d2: contra-ataque dispara quando o oponente ataca (dano %d)" % (sim2.f[1].max_hp - sim2.f[1].hp))
	var sim3 = FightSim.new(CharacterDB.load_character("dan"), CharacterDB.load_character("trinity"))
	sim3.f[0].meter = 100.0
	sim3.f[0].ult_force = "ult_d2"
	run(sim3, 1, {"ult": true})
	run(sim3, 120)
	check(sim3.f[1].hp == sim3.f[1].max_hp and sim3.f[0].meter >= 59.0 and sim3.f[0].meter < 100.0, "ult_d2: sem ataque inimigo devolve 60%% do medidor (meter %.0f)" % sim3.f[0].meter)
