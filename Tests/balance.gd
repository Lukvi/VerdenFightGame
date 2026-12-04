extends SceneTree
## Balanceamento: N partidas IA x IA (lados trocados). godot --headless --path . -s Tests/balance.gd -- [N] [nivel]
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const FighterAI = preload("res://Game/AI/FighterAI.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var n := int(a[0]) if a.size() > 0 else 30
	var lvl := int(a[1]) if a.size() > 1 else 1
	var wins := {"trinity": 0, "dan": 0, "draw": 0}
	var ults := {"trinity": 0, "dan": 0}
	var dmg := {"trinity": 0, "dan": 0}
	var mv := {"trinity": {}, "dan": {}}
	var frames := 0
	for k in n:
		var swap := k % 2 == 1
		var ids := ["dan", "trinity"] if swap else ["trinity", "dan"]
		var sim = FightSim.new(CharacterDB.load_character(ids[0]), CharacterDB.load_character(ids[1]))
		sim.f[0].ult_seed = 7919 + k
		sim.f[1].ult_seed = 104729 + k
		var ais := [FighterAI.new(0, lvl, 100 + k), FighterAI.new(1, lvl, 100 + k)]
		var g := 0
		while sim.winner == -1 and g < 99 * 60 + 600:
			sim.tick([ais[0].decide(sim), ais[1].decide(sim)])
			for ev in sim.last_events:
				var who: String = ids[ev["attacker"]]
				if ev["type"] in ["hit", "ult_hit"]:
					dmg[who] += int(ev["damage"])
					var m: String = ev["move"]
					mv[who][m] = int(mv[who].get(m, 0)) + int(ev["damage"])
				if ev["type"] == "ult_start":
					ults[who] += 1
			g += 1
		frames += sim.frame
		if sim.winner == 2:
			wins["draw"] += 1
		else:
			wins[ids[sim.winner]] += 1
	print("N=%d nivel=%d  Trinity %d  Dan %d  empate %d  | dano T %d D %d | ults T %d D %d | quadros médios %d" % [n, lvl, wins["trinity"], wins["dan"], wins["draw"], dmg["trinity"], dmg["dan"], ults["trinity"], ults["dan"], frames / n])
	for who in mv:
		var arr: Array = []
		for m in mv[who]:
			arr.append([m, mv[who][m]])
		arr.sort_custom(func(x, y): return x[1] > y[1])
		print("  ", who, ": ", arr.slice(0, 8))
	quit(0)
