extends Node
## Raiz do jogo: menu → luta → (revanche | seleção | menu). Mantém o áudio entre as cenas.
const MenuScene = preload("res://Game/UI/MenuScene.gd")
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
const LoadingScreen = preload("res://Game/UI/LoadingScreen.gd")
const BootScreen = preload("res://Game/UI/BootScreen.gd")
const GameAudio = preload("res://Game/Core/GameAudio.gd")
const TexUtil = preload("res://Game/Core/TexUtil.gd")
const TowerRun = preload("res://Game/Modes/TowerRun.gd")
const TowerCard = preload("res://Game/UI/TowerCard.gd")
const SurvivalRun = preload("res://Game/Modes/SurvivalRun.gd")
const SurvivalCard = preload("res://Game/UI/SurvivalCard.gd")
const Tournament = preload("res://Game/Modes/Tournament.gd")
const TournamentCard = preload("res://Game/UI/TournamentCard.gd")
const ProfileDB = preload("res://Game/Core/Profile.gd")
var cur: Node = null
var last_cfg := {}
var tower: RefCounted = null   ## partida do modo Torre em andamento (null fora dele)
var surv: RefCounted = null    ## corrida de Sobrevivência em andamento
var roster_by_id := {}
var tour: RefCounted = null    ## Torneio dos Reinos em andamento
var tour_match := {}
var tour_out_shown := false
var profile_path := "user://profile.json"


func _ready() -> void:
	var ic_tex := TexUtil.load_tex("res://Assets/UI/icon_verden.png")   # funciona no editor e no jogo exportado
	if ic_tex != null and DisplayServer.get_name() != "headless":
		DisplayServer.set_icon(ic_tex.get_image())   # ícone da janela (o ícone do executável vem do project.godot)
	GameAudio.get_inst(self)
	if DisplayServer.get_name() == "headless" or OS.get_environment("VERDEN_NOBOOT") != "":
		_menu("main")
	else:
		_boot()


## Abertura: carrega de verdade (modelos, prévias das arenas, música) enquanto mostra o logo e a barra; depois abre a tela de título.
func _boot() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 60
	var bs := BootScreen.new()
	layer.add_child(bs)
	add_child(layer)
	var paths: Array = ["res://Assets/Music/menu.mp3"]
	var rj = JSON.parse_string(FileAccess.get_file_as_string("res://Game/Data/Roster.json"))
	if rj is Dictionary:
		for r in rj["fighters"]:
			paths.append("res://Assets/Characters/%s/Model/%s.glb" % [r["id"], r["id"]])
	var aj = JSON.parse_string(FileAccess.get_file_as_string("res://Game/Data/Arenas.json"))
	if aj is Dictionary:
		for ar in aj["arenas"]:
			var pv := "res://Assets/Arenas/%s_preview.png" % ar["id"]
			if ResourceLoader.exists(pv):
				paths.append(pv)
	var reqs: Array = []
	for pth in paths:
		if ResourceLoader.exists(pth) and ResourceLoader.load_threaded_request(pth) == OK:
			reqs.append(pth)
	var phrases := ["Acordando o Vestígio", "Convocando os lutadores", "Erguendo o cemitério", "Afinando a trilha", "Quase lá"]
	var t0 := Time.get_ticks_msec()
	var min_s := 3.0   # tempo mínimo para o logo respirar, mesmo com tudo em cache
	while true:
		var tot := 0.0
		var all_done := true
		for pth in reqs:
			var pr := []
			var st := ResourceLoader.load_threaded_get_status(pth, pr)
			if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				all_done = false
				tot += float(pr[0]) if pr.size() > 0 else 0.0
			else:
				tot += 1.0
		var real := tot / maxf(1.0, float(reqs.size()))
		var el := float(Time.get_ticks_msec() - t0) / 1000.0
		var shown := minf(real, clampf(el / min_s, 0.0, 1.0)) * 0.94
		bs.set_stage(phrases[mini(int(shown / 0.94 * phrases.size()), phrases.size() - 1)], shown)
		if all_done and el >= min_s:
			break
		await get_tree().process_frame
	for pth in reqs:
		ResourceLoader.load_threaded_get(pth)
	bs.set_stage("Montando o menu", 0.97)
	await get_tree().process_frame
	await get_tree().process_frame
	_menu("title")
	bs.set_stage("Pronto", 1.0)
	await get_tree().create_timer(0.5).timeout
	bs.closing = true


func _swap(n: Node) -> void:
	if cur != null:
		cur.queue_free()
	cur = n
	add_child(n)
	_fade_in()


## Entrada suave da nova cena (preto -> transparente), para não haver corte seco entre luta, cartões e menus.
func _fade_in(dur := 0.4) -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var layer := CanvasLayer.new()
	layer.layer = 90
	var r := ColorRect.new()
	r.color = Color(0.02, 0.01, 0.04, 1.0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(r)
	add_child(layer)
	var tw := create_tween()
	tw.tween_property(r, "color:a", 0.0, dur)
	tw.tween_callback(layer.queue_free)


func _menu(screen_id: String) -> void:
	var m := MenuScene.new()
	m.screen = screen_id
	m.start_fight.connect(_fight)
	m.start_tower.connect(_tower_start)
	m.start_survival.connect(_surv_start)
	m.start_tournament.connect(_tour_start)
	m.quit_game.connect(func(): get_tree().quit())
	_swap(m)


func _fight(cfg: Dictionary) -> void:
	last_cfg = cfg
	var ls := LoadingScreen.new()
	ls.ids = cfg["ids"]
	ls.arena_name = String(cfg.get("arena_name", "Cemitério sob a Catedral"))
	var layer := CanvasLayer.new()
	layer.layer = 50
	layer.add_child(ls)
	add_child(layer)
	ls.set_stage("Preparando a arena", 0.15)
	GameAudio.get_inst(self).music("menu_loading")
	await get_tree().process_frame
	await get_tree().process_frame
	if cur != null:
		cur.queue_free()
		cur = null
	var f := FightScene.new()
	f.ids = cfg["ids"]
	f.partner_ids = cfg.get("partners", ["", ""])
	f.mode = cfg["mode"]
	f.arena_id = cfg["arena"]
	f.arena_variant = String(cfg.get("arena_variant", ""))
	f.cpu_cfg = cfg["cpu"]
	f.show_intro = true
	f.tower = tower != null
	f.survival = surv != null
	f.carry_hp = float(cfg.get("carry_hp", -1.0))
	f.tournament = tour != null and bool(cfg.get("tournament", false))
	f.tutorial_on = bool(cfg.get("tutorial", false))
	f.trials_on = bool(cfg.get("trials", false))
	f.mutator_ids = cfg.get("mutators", [])
	f.daily = cfg.get("daily", {})
	f.echo_id = String(cfg.get("echo", ""))
	f.echo_alt = bool(cfg.get("echo_alt", false))
	f.exit_requested.connect(_on_exit)
	f.process_mode = Node.PROCESS_MODE_DISABLED   # só começa a rodar quando o carregamento acabar
	ls.set_stage("Carregando lutadores e efeitos", 0.55)
	await get_tree().process_frame
	cur = f
	add_child(f)                                  # montagem síncrona (modelos, arena, VFX)
	if is_instance_valid(ls):
		ls.set_stage("Quase pronto", 0.9)
	await get_tree().create_timer(1.6).timeout     # tempo mínimo para ler a dica e ver os adversários
	if is_instance_valid(ls):
		ls.set_stage("Pronto", 1.0)
	await get_tree().create_timer(0.5).timeout
	if is_instance_valid(f) and cur == f:   # a luta pode ter sido descartada durante o carregamento (sair/trocar de modo)
		f.process_mode = Node.PROCESS_MODE_INHERIT
	if is_instance_valid(ls):
		ls.closing = true


func _on_exit(action: String) -> void:
	if action == "echo_again":
		_fight(last_cfg)
		return
	if tour != null and bool(last_cfg.get("tournament", false)):
		match action:
			"tour_win", "tour_loss":
				_tour_report(action == "tour_win")
				return
			_:
				tour = null
	if tower != null:
		match action:
			"tower_win", "tower_retry":
				_tower_report(action == "tower_win")
				return
			_:
				tower = null
	if surv != null:
		match action:
			"surv_win", "surv_loss":
				_surv_report(action == "surv_win")
				return
			_:
				surv = null
	_menu("main")
	if action == "select":
		var m: Node = cur
		m.mode = str(last_cfg.get("ui_mode", "versus" if last_cfg["cpu"] == [-1, -1] else "cpu"))
		m.pick = [int(last_cfg["pick"][0]), int(last_cfg["pick"][1])] if last_cfg.has("pick") else m.pick
		m.arena_cur = int(last_cfg.get("arena_idx", m.arena_cur))
		m.cpu_level = int(last_cfg.get("cpu_level", m.cpu_level))
		m.phase = 0
		m.cur = m.pick[0]
		m.screen = "select"


# ---------------------------------------------------------------- modo Torre
func _roster() -> Dictionary:
	if roster_by_id.is_empty():
		var f := FileAccess.open("res://Game/Data/Roster.json", FileAccess.READ)
		var j = JSON.parse_string(f.get_as_text()) if f != null else null
		if j is Dictionary:
			for r in j.get("fighters", []):
				roster_by_id[String(r["id"])] = r
	return roster_by_id


func _arena_ids() -> Array:
	var f := FileAccess.open("res://Game/Data/Arenas.json", FileAccess.READ)
	var j = JSON.parse_string(f.get_as_text()) if f != null else null
	var out := []
	if j is Dictionary:
		for a in j.get("arenas", []):
			if not bool(a.get("echo_only", false)):
				out.append(String(a["id"]))
	return out


func _tower_start(player_id: String) -> void:
	tower = TowerRun.create(player_id, _arena_ids())
	_tower_card("pre")


func _tower_card(kind: String) -> void:
	var c := TowerCard.new()
	c.run = tower
	c.roster = _roster()
	c.kind = kind
	c.done.connect(func(action: String):
		if action == "menu" or kind == "ending":
			tower = null
			_menu("main")
		else:
			_tower_fight())
	_swap(c)


func _tower_fight() -> void:
	var cfg := {
		"ids": [tower.player, tower.opponent()],
		"mode": "versus",
		"arena": tower.arena(),
		"cpu": [-1, tower.ai_level()],
		"ui_mode": "cpu",
		"cpu_level": tower.ai_level(),
	}
	_fight(cfg)


func _tower_report(player_won: bool) -> void:
	var r: String = tower.report(player_won)
	if r == "ending":
		_swap_to_card_after_fight("ending")
	elif r == "next":
		_swap_to_card_after_fight("pre")
	else:
		_tower_fight()


func _swap_to_card_after_fight(kind: String) -> void:
	_tower_card(kind)


# ---------------------------------------------------------------- Torneio dos Reinos
func _tour_start(cfg: Dictionary) -> void:
	tour = Tournament.create(cfg["pool"], cfg["humans"], int(cfg["size"]), int(cfg["level"]), int(cfg["seed"]))
	tour_out_shown = false
	_tour_next()


func _tour_card(kind: String, report := {}) -> void:
	var c := TournamentCard.new()
	c.run = tour
	c.roster = _roster()
	c.kind = kind
	c.report = report
	c.cur_match = tour_match
	c.done.connect(func(action: String):
		if action == "menu":
			tour = null
			_menu("main")
		elif kind == "pre":
			_tour_fight()
		elif kind == "out":
			tour.sim_rest()
			_tour_end()
		else:
			tour = null
			_menu("main"))
	_swap(c)


## Resolve o que for CPU x CPU e decide a próxima tela: luta de jogador, eliminação ou campeão.
func _tour_next() -> void:
	var guard := 0
	while guard < 8:
		guard += 1
		tour.advance_cpu()
		tour_match = tour.next_human_match()
		if not tour_match.is_empty():
			_tour_card("pre")
			return
		if not tour.round_complete():
			return
		if tour.next_round() == "champion":
			_tour_end()
			return
		if not tour.humans_alive():
			if not tour_out_shown:
				tour_out_shown = true
				var hero := String(tour.humans[0])
				_tour_card("out", {"hero": hero, "placement": tour.placement(hero)})
			else:
				tour.sim_rest()
				_tour_end()
			return


func _tour_fight() -> void:
	var a := String(tour_match["a"])
	var b := String(tour_match["b"])
	var ha: bool = tour.is_human(a)
	var hb: bool = tour.is_human(b)
	var ids := [a, b]
	var cpu := [-1, -1]
	if ha and not hb:
		cpu = [-1, tour.level]
	elif hb and not ha:
		ids = [b, a]
		cpu = [-1, tour.level]
	var arenas := _arena_ids()
	var mi: int = (tour.rounds[tour.round_idx] as Array).find(tour_match)
	var cfg := {
		"ids": ids, "mode": "versus", "cpu": cpu, "ui_mode": "cpu", "cpu_level": tour.level, "tournament": true,
		"arena": String(arenas[(tour.seed + tour.round_idx * 3 + maxi(mi, 0)) % arenas.size()]) if not arenas.is_empty() else "cemetery",
	}
	_fight(cfg)


func _tour_report(player_won: bool) -> void:
	var f: Node = cur
	var ids: Array = last_cfg["ids"]
	var w: Array = f.wins if f != null and "wins" in f else [2, 0] if player_won else [0, 2]
	var win_id := String(ids[0]) if player_won else String(ids[1])
	var a := String(tour_match["a"])
	var score: Array = [int(w[0]), int(w[1])] if ids[0] == a else [int(w[1]), int(w[0])]
	tour.report(tour_match, win_id, score)
	_tour_next()


func _tour_end() -> void:
	var hero := String(tour.humans[0])
	var st: Dictionary = tour.stats.get(hero, {})
	var sum := {
		"name": tour.title, "size": tour.size, "level": tour.level, "champion": tour.champion,
		"placement": tour.placement(hero), "wins": int(st.get("wins", 0)), "losses": int(st.get("losses", 0)),
		"rounds_lost": int(st.get("rounds_lost", 0)), "date": Time.get_date_string_from_system(),
	}
	var rep: Dictionary = ProfileDB.open(profile_path).tournament_done(hero, sum)
	var names: Array = []
	for a in rep["unlocked"]:
		names.append(String(a.get("name", a.get("id", ""))) if a is Dictionary else str(a))
	tour_match = {}
	_tour_card("end", {"hero": hero, "placement": sum["placement"], "xp": rep["xp"], "level_up": rep["level_up"], "unlocked": names})


# ---------------------------------------------------------------- modo Sobrevivência
func _surv_start(player_id: String) -> void:
	surv = SurvivalRun.create(player_id, _roster().keys(), _arena_ids(), int(Time.get_unix_time_from_system()) % 100000)
	_surv_card("pre")


func _surv_card(kind: String, new_best := false) -> void:
	var c := SurvivalCard.new()
	c.run = surv
	c.roster = _roster()
	c.kind = kind
	c.best = ProfileDB.open(profile_path).stat("survival_best")
	c.new_best = new_best
	c.done.connect(func(action: String):
		if action == "menu" or kind == "ending":
			surv = null
			_menu("main")
		else:
			_surv_fight())
	_swap(c)


func _surv_fight() -> void:
	_fight({
		"ids": [surv.player, surv.opponent()],
		"mode": "versus",
		"arena": surv.arena(),
		"cpu": [-1, surv.ai_level()],
		"ui_mode": "cpu",
		"cpu_level": surv.ai_level(),
		"carry_hp": surv.carry,
	})


func _surv_report(player_won: bool) -> void:
	var frac := 0.0
	if cur != null and "sim" in cur and cur.sim != null:
		frac = float(cur.sim.f[0].hp) / float(maxi(1, cur.sim.f[0].max_hp))
	var r: String = surv.report(player_won, frac)
	if r == "over":
		var pf = ProfileDB.open(profile_path)
		var nb: bool = surv.wins > pf.stat("survival_best")
		pf.set_max("survival_best", surv.wins)
		pf.save()
		_surv_card("ending", nb)
	else:
		_surv_card("pre")
