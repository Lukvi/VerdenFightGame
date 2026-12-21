extends SceneTree
## Lutas em dupla CPU x CPU em massa: todas terminam, houve trocas e assistências, sem estados quebrados.
func _init():
	var DB = load("res://Game/Core/CharacterDB.gd")
	var FS = load("res://Game/Combat/FightSim.gd")
	var AI = load("res://Game/AI/FighterAI.gd")
	var ids := ["trinity", "dan", "caesar", "hethepheres", "lena", "marie", "penelope", "razor", "varhen"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var N := 40
	var finished := 0
	var tags := 0
	var kos := 0
	var assists := 0
	var wins := [0, 0]
	var draws := 0
	var fr_total := 0
	var bad := 0
	var team_end := 0
	for m in N:
		var pool := ids.duplicate()
		pool.shuffle()
		var sim = FS.new(DB.load_character(pool[0]), DB.load_character(pool[1]))
		sim.set_partners(DB.load_character(pool[2]), DB.load_character(pool[3]))
		var ais = [AI.new(0, 2, 100 + m), AI.new(1, 2, 900 + m)]
		var fr := 0
		while sim.winner == -1 and fr < 9000:
			sim.tick([ais[0].decide(sim), ais[1].decide(sim)])
			fr += 1
			for e in sim.last_events:
				if e["type"] == "tag":
					if e["move"] == "ko": kos += 1
					elif e["move"] == "assist": assists += 1
					if e["move"] != "assist_end": tags += 1
			if sim.f[0].meter < -0.01 or sim.f[0].meter > 100.01: bad += 1
		fr_total += fr
		if sim.winner != -1 or sim.frames_left <= 0:
			finished += 1
		if sim.winner == 0: wins[0] += 1
		elif sim.winner == 1: wins[1] += 1
		else: draws += 1
		if sim.winner != -1 and sim.f[1 - sim.winner].hp <= 0 and (sim.bench[1 - sim.winner] == null or sim.bench[1 - sim.winner].hp <= 0): team_end += 1
	print("team_sim: lutas=%d terminaram=%d trocas=%d (por KO %d, assistências %d) vitórias P1/P2/empate=%d/%d/%d média=%d quadros, fim por dupla inteira=%d, medidor fora do intervalo=%d" % [N, finished, tags, kos, assists, wins[0], wins[1], draws, fr_total / N, team_end, bad])
	quit()
