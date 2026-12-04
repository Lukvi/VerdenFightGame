extends SceneTree
## Balanceamento completo: todas as duplas IA x IA, lados trocados.
## godot --headless --path . -s Tests/balance_all.gd -- <jogos_por_dupla> <nivel> [id_a] [id_b]
## Imprime linhas "PAIR a b vit_a vit_b empates quadros" e "ULT id usos dano_total cancel" (agregar com Tools/balance_report.py).
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const FighterAI = preload("res://Game/AI/FighterAI.gd")
const IDS := ["caesar", "dan", "hethepheres", "lena", "marie", "penelope", "razor", "trinity"]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var n := int(a[0]) if a.size() > 0 else 6
	var lvl := int(a[1]) if a.size() > 1 else 2
	var pairs := []
	if a.size() > 3:
		pairs.append([a[2], a[3]])
	else:
		for i in IDS.size():
			for j in range(i + 1, IDS.size()):
				pairs.append([IDS[i], IDS[j]])
	var ult := {}
	for p in pairs:
		var wa := 0
		var wb := 0
		var dr := 0
		var frames := 0
		for k in n:
			var ids: Array = [p[1], p[0]] if k % 2 == 1 else [p[0], p[1]]
			var sim = FightSim.new(CharacterDB.load_character(ids[0]), CharacterDB.load_character(ids[1]))
			sim.f[0].ult_seed = 7919 + k * 31
			sim.f[1].ult_seed = 104729 + k * 17
			var ais := [FighterAI.new(0, lvl, 100 + k), FighterAI.new(1, lvl, 500 + k)]
			var cur := ["", ""]
			var g := 0
			while sim.winner == -1 and g < 99 * 60 + 600:
				sim.tick([ais[0].decide(sim), ais[1].decide(sim)])
				for ev in sim.last_events:
					var t: String = ev.get("type", "")
					var at: int = int(ev.get("attacker", 0))
					if t == "ult_start":
						cur[at] = String(ev["move"])
						var u: Dictionary = ult.get(cur[at], {"n": 0, "dmg": 0, "cancel": 0})
						u["n"] += 1
						ult[cur[at]] = u
					elif t == "ult_hit" and cur[at] != "":
						ult[cur[at]]["dmg"] += int(ev.get("damage", 0))
					elif t == "manto_release":
						var u2: Dictionary = ult.get("p3_manto", {"n": 0, "dmg": 0, "cancel": 0})
						u2["dmg"] += int(ev.get("damage", 0))
						ult["p3_manto"] = u2
					elif t == "ult_cancel" and cur[at] != "":
						ult[cur[at]]["cancel"] += 1
				g += 1
			frames += sim.frame
			if sim.winner == 2:
				dr += 1
			elif ids[sim.winner] == p[0]:
				wa += 1
			else:
				wb += 1
		print("PAIR %s %s %d %d %d %d" % [p[0], p[1], wa, wb, dr, frames / n])
	for id in ult:
		print("ULT %s %d %d %d" % [id, ult[id]["n"], ult[id]["dmg"], ult[id]["cancel"]])
	quit(0)
