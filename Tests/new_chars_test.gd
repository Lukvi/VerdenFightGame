extends SceneTree
## Simulação dos novos personagens (Marie, Lena, Hethephéres): todo golpe e as 9 ultimates executam na simulação.
## Execução: godot --headless --path . -s Tests/new_chars_test.gd
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
var passed := 0
var failed := 0
const NEW := ["marie", "lena", "hethepheres", "caesar", "razor", "penelope"]
const FOES := ["trinity", "dan", "marie", "lena", "hethepheres", "caesar", "razor", "penelope"]

func check(c: bool, l: String) -> void:
	if c: passed += 1
	else:
		failed += 1; print("  FAIL ", l)

func _init() -> void:
	var idle := {"x": 0, "up": false, "down": false, "light": false, "heavy": false, "grab": false}
	for cid in NEW:
		var d: Dictionary = CharacterDB.load_character(cid)
		check(not d.is_empty() and d.has("moves"), cid + ": dados carregam")
		for foe in FOES:
			# 1) normais e especiais causam dano ou geram projétil/estado
			var tests := {"light": {"light": true}, "medium": {"medium": true}, "heavy": {"heavy": true}, "grab": {"grab": true},
				"special_n": {"special": true}, "special_fwd": {"special": true, "x": 1}, "special_down": {"special": true, "down": true}}
			for t in tests:
				var sim = FightSim.new(d, CharacterDB.load_character(foe))
				sim.f[0].x = -0.6; sim.f[1].x = 0.6
				sim.f[0].meter = 100.0
				var inp: Dictionary = idle.duplicate(); inp.merge(tests[t], true)
				var ok := false; var hp0: int = sim.f[1].hp
				for i in 140:
					sim.tick([inp if i == 0 else idle, idle])
					if sim.f[1].hp < hp0 or sim.projs.size() > 0 or sim.f[0].state != 0:
						ok = true
				check(ok, "%s vs %s: %s executa" % [cid, foe, t])
				check(sim.f[0].hp > 0 and sim.f[1].hp >= 0, "%s vs %s: %s sem estado inválido" % [cid, foe, t])
			# 2) as 3 ultimates
			for un in d["ults"].values():
				var sim = FightSim.new(d, CharacterDB.load_character(foe))
				sim.f[0].x = -0.6; sim.f[1].x = 0.6
				sim.f[0].meter = 100.0
				sim.f[0].ult_force = un
				var mvu: Dictionary = d["moves"][un]
				var cm: Dictionary = mvu["cinematic"] if mvu.has("cinematic") else mvu["cinematic_counter"]
				var total := 0
				for h in cm["hits"]: total += int(h["dmg"])
				var started := false
				if mvu.has("cinematic"):
					var i2 := idle.duplicate(); i2["ult"] = true
					sim.tick([i2, idle])
					for i in 700:
						sim.tick([idle, idle])
						if sim.cine != null: started = true
						if started and sim.cine == null: break
					check(started, "%s vs %s: %s inicia" % [cid, foe, un])
					check(sim.f[1].max_hp - sim.f[1].hp == total or sim.f[1].hp == 0, "%s vs %s: %s dano %d" % [cid, foe, un, total])
				else:
					check(cm["frames"] > 0, "%s: %s (contra-ataque) definida" % [cid, un])
	print("NOVOS PERSONAGENS: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)
