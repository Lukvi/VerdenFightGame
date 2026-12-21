extends SceneTree
## Menu: escolha de duplas (Tag) em CPU e Versus; sem duplas o fluxo antigo segue igual.
const MenuScene = preload("res://Game/UI/MenuScene.gd")
var ok := 0
var bad := 0
var m
var got := {}
var n := 0
func check(c: bool, msg: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", msg)
func _initialize() -> void:
	m = MenuScene.new()
	root.add_child(m)
	m.start_fight.connect(func(cfg): got = cfg)
func _fin() -> void:
	for i in 60:
		m._process(0.05)
		if m.pending == "": break
	m.trans = 0.0
func _process(_dt: float) -> bool:
	n += 1
	if n < 3: return false
	# sem duplas
	m.mode = "versus"; m.go("select"); _fin()
	m.cur = 1; m._select_confirm(); m.cur = 2; m._select_confirm(); _fin()
	check(m.screen == "arena" and not m.partner_pick, "sem duplas vai direto à arena")
	m._launch()
	check(not got.has("partners"), "sem duplas: cfg sem parceiros")
	# versus com duplas
	m.mode = "versus"; m.team_on = true; m.go("select"); _fin()
	m.cur = 0; m._select_confirm(); m.cur = 1; m._select_confirm()
	check(m.partner_pick and m.phase == 0 and m.screen == "select", "etapa de parceiros começa")
	m.cur = 0; m._select_confirm()
	check(m.partner_pick and m.pick2[0] < 0, "não repete o titular como parceiro")
	m.cur = 2; m._select_confirm()
	check(m.phase == 1 and m.pick2[0] == 2, "parceiro do P1 escolhido, vez do P2")
	m.cur = 2; m._select_confirm()
	check(m.pick2[1] < 0, "não repete parceiro do P1")
	m.cur = 3; m._select_confirm(); _fin()
	check(not m.partner_pick and m.screen == "arena", "vai à arena")
	m._launch()
	var ids: Array = got["ids"]; var pt: Array = got["partners"]
	var all := [ids[0], ids[1], pt[0], pt[1]]
	var uniq := {}
	for a in all: uniq[a] = true
	check(uniq.size() == 4, "4 lutadores distintos: %s" % str(all))
	# CPU com duplas: parceiro da CPU sorteado, distinto
	m.mode = "cpu"; m.team_on = true; m.go("select"); _fin()
	m.cur = 0; m._select_confirm(); m.cur = 1; m._select_confirm()
	m.cur = 4; m._select_confirm(); _fin()
	check(m.screen == "arena" and m.pick2[1] >= 0, "CPU recebe parceiro")
	m._launch()
	ids = got["ids"]; pt = got["partners"]
	uniq = {}
	for a in [ids[0], ids[1], pt[0], pt[1]]: uniq[a] = true
	check(uniq.size() == 4 and got["cpu"][0] == -1, "CPU: 4 distintos e P1 humano")
	# modo treino não oferece duplas
	m.mode = "training"; m.team_on = true; m.go("select"); _fin()
	m.cur = 0; m._select_confirm(); m.cur = 1; m._select_confirm(); _fin()
	check(not m.partner_pick and m.screen == "arena", "treino ignora duplas")
	m._launch()
	check(not got.has("partners"), "treino: sem parceiros")
	print("team_menu_test: ok=%d bad=%d" % [ok, bad])
	quit()
	return true
