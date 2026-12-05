extends SceneTree
## Lições novas do tutorial: o boneco tem que realmente agarrar e encadear combo. godot --headless --path . -s Tests/tutorial_defense_test.gd
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const Tutorial = preload("res://Game/Modes/Tutorial.gd")
var ok := 0
var bad := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1
		print("FALHOU: ", m)
func idle() -> Dictionary:
	return {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "grab": false, "special": false, "ult": false}
func _initialize() -> void:
	var sim = FightSim.new(CharacterDB.load_character("trinity"), CharacterDB.load_character("dan"))
	var t = Tutorial.create(sim.f[0].moves)
	check(t.lessons.size() >= 16, "lições novas presentes (%d)" % t.lessons.size())
	var ids: Array = []
	for l in t.lessons: ids.append(l["id"])
	check("tech" in ids and "breaker" in ids and "ex" in ids, "tech, breaker e ex na lista")
	# pula até a lição de tech
	t.idx = ids.find("tech")
	var grabs := 0
	var contacts := 0
	for k in 700:
		var d: Dictionary = t.dummy_input(sim)
		if d["grab"]: grabs += 1
		sim.tick([idle(), d])
		for ev in sim.last_events:
			if ev["move"] == "grab": contacts += 1
		t.feed(sim, sim.last_events)
		sim.f[0].hp = sim.f[0].max_hp
	check(grabs >= 2, "boneco agarra de tempos em tempos (%d)" % grabs)
	check(contacts >= 1, "agarrão chega a acertar quando o jogador não escapa (%d)" % contacts)
	# combo do boneco na lição breaker: o jogador parado deve sofrer combo de 2+ golpes
	sim = FightSim.new(CharacterDB.load_character("trinity"), CharacterDB.load_character("dan"))
	t = Tutorial.create(sim.f[0].moves)
	t.idx = ids.find("breaker")
	var best := 0
	for k in 900:
		var d2: Dictionary = t.dummy_input(sim)
		sim.tick([idle(), d2])
		best = maxi(best, sim.f[0].combo_hits)
		sim.f[0].hp = sim.f[0].max_hp
	check(best >= 2, "o boneco consegue combo de 2+ golpes (%d)" % best)
	print("TUTORIAL DEFESA: %d ok, %d falhas" % [ok, bad])
	quit()
