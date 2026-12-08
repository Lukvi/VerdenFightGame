extends SceneTree
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const FighterAI = preload("res://Game/AI/FighterAI.gd")
func _init() -> void:
	var cnt := {}
	var first := {}
	for k in 3:
		var sim = FightSim.new(CharacterDB.load_character("varhen"), CharacterDB.load_character("dan"))
		var ais := [FighterAI.new(0, 2, 100 + k), FighterAI.new(1, 2, 100 + k)]
		var g := 0
		while sim.winner == -1 and g < 3600:
			sim.tick([ais[0].decide(sim), ais[1].decide(sim)])
			for ev in sim.last_events:
				if int(ev["attacker"]) == 0 and ev["type"] in ["spawn", "ult_start", "hit"]:
					var key := "%s:%s" % [ev["type"], ev["move"]]
					cnt[key] = int(cnt.get(key, 0)) + 1
					if not first.has(key): first[key] = g
			g += 1
	print("PROBE ", cnt)
	print("FIRST ", first)
	quit()
