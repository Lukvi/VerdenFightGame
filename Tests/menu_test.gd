extends SceneTree
## Teste headless do menu reformulado: fluxo de telas, configuração da luta, opções persistentes, galeria.
const MenuScene = preload("res://Game/UI/MenuScene.gd")
var ok := 0
var bad := 0
var m
var got_cfg := {}
var n := 0


func check(c: bool, msg: String) -> void:
	if c:
		ok += 1
		print("  ok   ", msg)
	else:
		bad += 1
		print("  FAIL ", msg)


func _initialize() -> void:
	m = MenuScene.new()
	root.add_child(m)
	m.start_fight.connect(func(cfg): got_cfg = cfg)


func _step() -> void:
	m.trans = 0.0
	m._process(0.016)
	m.trans = 0.0


func _finish_go() -> void:
	# avança a transição até a tela trocar
	for i in 60:
		m._process(0.05)
		if m.pending == "":
			break
	m.trans = 0.0


func _process(_dt: float) -> bool:
	n += 1
	if n < 3:
		return false
	# ---- fluxo principal
	check(m.screen == "main", "abre no menu principal")
	var hn := []
	for h in m.HUB:
		hn.append(h["name"])
	check(hn == ["JOGAR", "AVENTURAS", "TREINO", "PERFIL", "GALERIA", "OPÇÕES", "SAIR"], "menu principal em 6 categorias + SAIR")
	var all_acts := []
	for c in ["adv", "train"]:
		for cd in m.CARDS[c]["cards"]:
			all_acts.append(cd["act"])
	check(all_acts == ["play_echoes", "play_tower", "play_survival", "play_tournament", "play_daily", "play_tutorial", "play_trials", "play_training", "play_watch"], "Aventuras e Treino reúnem os 9 modos que saíram da lista principal")
	m._act("adv"); _finish_go()
	check(m.screen == "cards_adv", "AVENTURAS abre a sub-tela de cartões")
	m._act("play_tower"); _finish_go()
	check(m.screen == "select" and m.mode == "tower" and m.origin_hub == "cards_adv" and m._back_to() == "cards_adv", "Torre abre a seleção e o Voltar volta para Aventuras")
	m.go("main"); _finish_go()
	m._act("train"); _finish_go()
	check(m.screen == "cards_train", "TREINO abre a sub-tela de cartões")
	m._act("play_training"); _finish_go()
	check(m.mode == "training" and m._back_to() == "cards_train", "Treinamento volta para Treino")
	m.go("main"); _finish_go()
	m.screen = "title"; m.title_go = false; m._title_go(); _finish_go()
	check(m.screen == "main", "tela de título leva ao menu principal")
	m._act("play"); _finish_go()
	check(m.screen == "modes", "JOGAR abre a tela de modos")
	m.modes_cur = 0; m.cpu_level = 2
	m.mode = "cpu"; m.go("select"); _finish_go()
	check(m.screen == "select" and m.phase == 0 and m.pick == [-1, -1], "modos -> seleção zera as escolhas")
	m.cur = 5; m._select_confirm()
	check(m.pick[0] == 5 and m.phase == 1, "P1 confirmado (Caesar), vai para P2")
	m.cur = 6; m._select_confirm(); _finish_go()
	check(m.screen == "arena" and m.pick == [5, 6], "P2 confirmado -> arena/configuração")
	m.arena_cur = 0; m.go("versus"); _finish_go()
	check(m.screen == "versus", "arena -> tela versus")
	m._launch()
	check(got_cfg.get("ids", []) == ["caesar", "razor"] and got_cfg["cpu"] == [-1, 2] and got_cfg["mode"] == "versus", "versus inicia a luta contra CPU difícil com a escolha certa")
	# modos
	m.mode = "training"; m.pick = [0, 1]; m._launch()
	check(got_cfg["mode"] == "training" and got_cfg["cpu"] == [-1, -1], "treinamento: modo e boneco")
	m.mode = "watch"; m.cpu_level = 0; m._launch()
	check(got_cfg["cpu"] == [0, 0], "CPU x CPU: dois lados controlados pela IA")
	m.mode = "versus"; m._launch()
	check(got_cfg["cpu"] == [-1, -1] and got_cfg["ui_mode"] == "versus", "versus local sem IA")
	# ---- opções
	for tab in [0, 1, 3, 4]:
		check(m._opt_rows(tab).size() >= 2, "categoria de opções %d tem controles reais" % tab)
	check(m._opt_rows(2).is_empty(), "categoria Controles é tabela (sem linhas editáveis)")
	var mus0: float = m.settings["music"]
	m._option_change(0, 0, 1, -1.0)
	check(is_equal_approx(float(m.settings["music"]), minf(mus0 + 4.0, 0.0)), "slider de música por passo")
	m._option_change(0, 1, 0, 0.5)
	check(is_equal_approx(float(m.settings["sfx"]), -10.0), "slider de efeitos por fração do mouse (50% = -10 dB)")
	m._option_change(3, 1, 1, -1.0)
	m._option_change(4, 0, -1, -1.0)
	m._option_change(4, 1, -1, -1.0)
	var c := ConfigFile.new()
	check(c.load("user://verden.cfg") == OK, "opções salvas em disco")
	check(c.get_value("opt", "tips", true) == m.settings["tips"] and float(c.get_value("opt", "shake", 9.0)) == float(m.settings["shake"]) and float(c.get_value("opt", "flash", 9.0)) == float(m.settings["flash"]), "tremor, flashes e dicas persistem")
	check(m._cycle3(1.0, -1) == 0.5 and m._cycle3(0.0, -1) == 1.0 and m._cycle3(0.5, 1) == 1.0, "ciclo de 3 níveis (normal/reduzido/desligado)")
	# ---- galeria
	check(m.arts.size() >= 8, "galeria de artes carrega os retratos e conceitos existentes (%d)" % m.arts.size())
	for t in 4:
		m.gal_tab = t; m.screen = "gallery"; _step()
	check(m.GAL_TABS.size() == 4, "galeria com 4 categorias reais")
	# ---- música por tela
	check(m.MUSIC["main"] == "menu" and m.MUSIC["select"] == "menu_2" and m.MUSIC["options"] == "menu_3", "música por tela")
	print("RESULTADO: %d passaram, %d falharam" % [ok, bad])
	return true
