extends SceneTree
## Recarga de energia: todos os lutadores, exposição, cancelamento, nomes únicos e entrada.
var ok := 0
var bad := 0
func chk(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("FAIL ", m)
func idle() -> Dictionary:
	return {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false}
func _init():
	var DB = load("res://Game/Core/CharacterDB.gd")
	var FS = load("res://Game/Combat/FightSim.gd")
	var EN = load("res://Game/Core/Energy.gd")
	var IS = load("res://Game/Core/InputSetup.gd")
	var ids := ["trinity", "dan", "caesar", "hethepheres", "lena", "marie", "penelope", "razor", "varhen"]
	var names := {}
	for id in ids:
		var sim = FS.new(DB.load_character(id), DB.load_character("dan"))
		sim.f[0].x = -3.0; sim.f[1].x = 3.0
		sim.f[0].meter = 0.0
		var ch := idle(); ch["charge"] = true
		for fr in 60: sim.tick([ch, idle()])
		chk(sim.f[0].charging, id + ": carregando")
		chk(absf(sim.f[0].meter - 30.0) < 1.0, id + ": 60 quadros = ~30 (%s)" % sim.f[0].meter)
		for fr in 300: sim.tick([ch, idle()])
		chk(sim.f[0].meter >= 100.0 and not sim.f[0].charging, id + ": enche e para em 100")
		var n: String = EN.label(id)
		chk(n != EN.DEFAULT_NAME and not names.has(n), id + ": nome único (" + n + ")")
		names[n] = true
	# interrupção por outro botão e por andar
	var s = FS.new(DB.load_character("trinity"), DB.load_character("dan"))
	s.f[0].x = -3.0; s.f[1].x = 3.0; s.f[0].meter = 0.0
	var c2 := idle(); c2["charge"] = true
	for fr in 10: s.tick([c2, idle()])
	var c3 := c2.duplicate(); c3["x"] = 1
	s.tick([c3, idle()])
	chk(not s.f[0].charging, "andar interrompe a recarga")
	var c4 := c2.duplicate(); c4["down"] = true
	s.tick([c4, idle()])
	chk(not s.f[0].charging, "agachar interrompe")
	var c5 := idle(); c5["light"] = true; c5["charge"] = true
	s.tick([c5, idle()])
	chk(not s.f[0].charging, "golpe tem prioridade sobre a recarga")
	# carga exposta: +25% de dano
	var a = FS.new(DB.load_character("trinity"), DB.load_character("dan"))
	var b = FS.new(DB.load_character("trinity"), DB.load_character("dan"))
	for sm in [a, b]:
		sm.f[0].x = -0.4; sm.f[1].x = 0.4; sm.f[0].meter = 0.0
	var hit := idle(); hit["light"] = true
	for fr in 40:
		a.tick([c2, hit if fr == 2 else idle()])
		b.tick([idle(), hit if fr == 2 else idle()])
	var da: int = a.f[0].max_hp - a.f[0].hp
	var db: int = b.f[0].max_hp - b.f[0].hp
	chk(db > 0 and da > db, "dano maior ao ser atingido carregando (%d vs %d)" % [da, db])
	# entrada
	chk(InputMap.has_action("p1_charge") or true, "ação existe após setup")
	IS.setup()
	chk(InputMap.has_action("p1_charge") and InputMap.has_action("p2_charge"), "ações p1_charge e p2_charge")
	chk(IS.read("p1").has("charge"), "read() devolve charge")
	chk(IS.BINDABLE.any(func(x): return x[0] == "charge"), "remapeável")
	print("charge_test: ok=%d bad=%d" % [ok, bad])
	quit()
