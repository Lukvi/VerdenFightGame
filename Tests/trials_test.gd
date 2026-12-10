extends SceneTree
## Desafios de Combo: cada lutador gera ao menos 1 desafio válido e o 1º é cumprível por entradas simples.
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const Tut = preload("res://Game/Modes/Tutorial.gd")
var ok := 0
var bad := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)
func _inp(b := "") -> Dictionary:
	var d := {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false}
	if b != "": d[b] = true
	return d
func _init() -> void:
	var ids := ["trinity", "dan", "marie", "lena", "hethepheres", "caesar", "razor", "penelope", "varhen"]
	var total_seq := 0
	for id in ids:
		var cd: Dictionary = CharacterDB.load_character(id)
		var t = Tut.create_trials(cd)
		check(t.lessons.size() >= 1, id + ": tem desafios")
		for l in t.lessons:
			if l["id"] != "seq": continue
			total_seq += 1
			var first := String(l["seq"][0])
			check(cd["moves"].has(first), "%s: primeiro golpe '%s' existe" % [id, first])
			check(int(l["goal"]) == (l["seq"] as Array).size(), id + ": meta = tamanho")
	print("  desafios gerados: ", total_seq)
	for pid in ids:
		var cd2: Dictionary = CharacterDB.load_character(pid)
		var t2 = Tut.create_trials(cd2)
		var sim = FightSim.new(cd2, CharacterDB.load_character("dan"))
		sim.f[0].x = -0.5; sim.f[1].x = 0.5
		var seq: Array = t2.lessons[0]["seq"]
		var sp: Dictionary = cd2["specials"]
		var tok := func(name: String) -> Dictionary:
			var d := _inp()
			if name in ["light", "medium", "heavy"]:
				d[name] = true
			elif name == "low":
				d["down"] = true; d["light"] = true
			else:
				d["special"] = true
				for slot in sp:
					var mvn := String(sp[slot])
					var pn: String = String(cd2["moves"][mvn]["spawn"][0]["name"]) if cd2["moves"][mvn].has("spawn") else mvn
					if pn == name:
						if slot == "fwd": d["x"] = 1
						if slot == "down": d["down"] = true
			return d
		var done := false
		var step := 0
		var armed := true
		for fr in 600:
			var press: Dictionary = _inp()
			if fr >= 3 and armed and step < seq.size():
				press = tok.call(String(seq[step]))
				armed = false
			sim.tick([press, _inp()])
			for ev in sim.last_events:
				if (ev["type"] == "hit" or ev["type"] == "spawn") and int(ev["attacker"]) == 0 and step < seq.size() and (String(ev["move"]) == String(seq[step]) or ev["type"] == "spawn"):
					if ev["type"] == "spawn" and step < seq.size() - 1: continue
					step += 1
					armed = true
			t2.feed(sim, sim.last_events)
			if t2.done_t >= 0 or t2.idx > 0:
				done = true
				break
		check(done, "%s: 1º desafio (%s) concluído por entradas simples" % [pid, ",".join(seq)])
	print("trials_test: ok=%d bad=%d" % [ok, bad])
	quit(1 if bad > 0 else 0)
