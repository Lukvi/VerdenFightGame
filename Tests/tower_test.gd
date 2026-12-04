extends SceneTree
## Modo Torre: lógica (TowerRun), dados e fluxo do menu.
const TowerRun = preload("res://Game/Modes/TowerRun.gd")
const MenuScene = preload("res://Game/UI/MenuScene.gd")
const TowerCard = preload("res://Game/UI/TowerCard.gd")
var ok := 0
var bad := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)

var n := 0
func _process(_dt: float) -> bool:
	n += 1
	if n == 4:
		_run()
	return false

func _run() -> void:
	var d := TowerRun.load_data()
	var ids := ["trinity", "dan", "marie", "lena", "hethepheres", "caesar", "razor", "penelope"]
	var arenas := []
	for a in JSON.parse_string(FileAccess.get_file_as_string("res://Game/Data/Arenas.json"))["arenas"]:
		if not bool(a.get("echo_only", false)):
			arenas.append(a["id"])
	for id in ids:
		var t = TowerRun.create(id, arenas, d)
		check(t.total() == 7, id + ": 7 lutas")
		var s := {}
		for o in t.ladder: s[o] = true
		check(s.size() == 7 and not s.has(id), id + ": 7 adversários distintos, sem ele mesmo")
		check(String(t.ending["title"]) != "" and String(t.ending["text"]) != "", id + ": tem final")
		check(arenas.has(t.arena()), id + ": arena válida")
		check(FileAccess.file_exists("res://Game/Data/Characters/%s.json" % t.opponent()), id + ": primeiro adversário existe")
	var t = TowerRun.create("trinity", arenas, d)
	check(t.ai_level() == 0 and t.opponent() == t.ladder[0], "começa fácil no primeiro")
	check(t.report(false) == "retry" and t.step == 0 and t.continues == 1, "derrota repete a luta e conta continue")
	for i in 6:
		check(t.report(true) == "next", "vitória %d avança" % (i + 1))
	check(t.is_last() and t.ai_level() == 2, "última luta é difícil")
	check(t.report(true) == "ending" and t.finished, "vitória final leva ao final")
	# menu: TORRE -> seleção -> emite start_tower sem pedir adversário/arena
	var m = MenuScene.new()
	root.add_child(m)
	await create_timer(0.3).timeout
	var got := []
	m.start_tower.connect(func(id): got.append(id))
	m.trans = 0.0
	m._process(0.016)
	m._act("play_tower")
	for i in 60:
		m._process(0.05)
		if m.pending == "": break
	check(m.screen == "select" and m.mode == "tower", "TORRE abre a seleção de lutador")
	m.cur = 3
	m._select_confirm()
	check(got.size() == 1 and got[0] == String(m.roster[3]["id"]), "confirmar emite start_tower com o lutador")
	# cartão
	var c = TowerCard.new()
	c.run = t
	c.roster = {}
	root.add_child(c)
	await create_timer(0.1).timeout
	c._process(0.6)
	c.kind = "ending"
	c._process(0.1)
	check(c.kind == "ending", "cartão de final instancia")
	print("TORRE: %d passaram, %d falharam" % [ok, bad])
	quit(1 if bad > 0 else 0)
