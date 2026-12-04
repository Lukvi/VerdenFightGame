extends SceneTree
## IA diante do Manto de Dores: não ataca nem encosta no alvo; com o manto, a Penélope se aproxima.
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const FighterAI = preload("res://Game/AI/FighterAI.gd")
var passed := 0
var failed := 0
func check(c: bool, l: String) -> void:
	if c: passed += 1
	else:
		failed += 1; print("  FAIL ", l)

func _init() -> void:
	var sim = FightSim.new(CharacterDB.load_character("dan"), CharacterDB.load_character("penelope"))
	sim.f[0].x = -1.0; sim.f[1].x = 1.0
	sim.f[1].manto_left = 300
	var ai := FighterAI.new(0, 2, 7)
	var attacked := false
	var idle := {"x": 0, "up": false, "down": false, "light": false, "heavy": false, "grab": false}
	for i in 90:
		var o: Dictionary = ai.decide(sim)
		if o.get("light", false) or o.get("heavy", false) or o.get("special", false) or o.get("grab", false): attacked = true
		sim.tick([o, idle])
	check(not attacked, "IA não ataca quem está com manto")
	check(absf(sim.f[0].x - sim.f[1].x) > 3.5, "IA se afasta além do raio da onda (%.2f)" % absf(sim.f[0].x - sim.f[1].x))
	var s2 = FightSim.new(CharacterDB.load_character("penelope"), CharacterDB.load_character("dan"))
	s2.f[0].x = -3.0; s2.f[1].x = 0.5
	s2.f[0].manto_left = 300
	var ai2 := FighterAI.new(0, 2, 7)
	for i in 60:
		s2.tick([ai2.decide(s2), idle])
	check(absf(s2.f[0].x - s2.f[1].x) < 3.0, "Penélope com manto se aproxima (%.2f)" % absf(s2.f[0].x - s2.f[1].x))
	print("IA MANTO: %d passaram, %d falharam" % [passed, failed])
	quit()
