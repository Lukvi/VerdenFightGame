extends SceneTree
## Contra-ataques novos: Sinal da Pérola (Caesar), Bote do Caçador Dourado (riposte da Penélope) e Marionete Licantropa (Razor).
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
var passed := 0
var failed := 0
func check(c: bool, l: String) -> void:
	if c: passed += 1
	else:
		failed += 1; print("  FAIL ", l)

func _init() -> void:
	var idle := {"x": 0, "up": false, "down": false, "light": false, "heavy": false, "grab": false}
	# Sinal da Pérola: Caesar (esq.) usa o especial agachado; o rival ataca de perto e leva o riposte, com Caesar atravessando para o outro lado
	var sim = FightSim.new(CharacterDB.load_character("caesar"), CharacterDB.load_character("trinity"))
	sim.f[0].x = -0.5; sim.f[1].x = 0.5
	sim.f[0].meter = 100.0
	var sp := idle.duplicate(); sp["special"] = true; sp["down"] = true
	var li := idle.duplicate(); li["light"] = true
	sim.tick([sp, idle])
	check(String(sim.f[0].move_name) == "sp_sinal", "caesar: especial agachado = sp_sinal (%s)" % sim.f[0].move_name)
	var hp0: int = sim.f[1].hp
	var crossed := false; var parried := false
	for i in 60:
		sim.tick([idle, li if i == 2 else idle])
		for e in sim.last_events:
			if String(e.get("type", "")) == "parry": parried = true
		if sim.f[0].x > sim.f[1].x: crossed = true
	check(parried, "sinal da pérola: parry registrado")
	check(crossed, "sinal da pérola: Caesar atravessa para trás do rival")
	check(sim.f[1].hp < hp0, "sinal da pérola: riposte causa dano (%d -> %d)" % [hp0, sim.f[1].hp])
	# Marionete Licantropa: absorve projétil
	var s2 = FightSim.new(CharacterDB.load_character("razor"), CharacterDB.load_character("caesar"))
	s2.f[0].x = -1.5; s2.f[1].x = 1.5
	s2.f[0].meter = 100.0
	var back := idle.duplicate(); back["special"] = true; back["x"] = -1
	s2.tick([back, idle])
	check(String(s2.f[0].move_name) == "sp_marionete", "razor: especial para trás = sp_marionete (%s)" % s2.f[0].move_name)
	var hpr: int = s2.f[0].hp
	var spn := idle.duplicate(); spn["special"] = true
	s2.f[1].meter = 100.0
	for i in 70:
		s2.tick([idle, spn if i == 0 else idle])
	check(s2.f[0].hp == hpr, "marionete: soldado bloqueia o projétil (hp %d -> %d)" % [hpr, s2.f[0].hp])
	# Marionete agarra de perto e puxa
	var s3 = FightSim.new(CharacterDB.load_character("razor"), CharacterDB.load_character("trinity"))
	s3.f[0].x = -0.8; s3.f[1].x = 0.8
	s3.f[0].meter = 100.0
	var d0: int = s3.f[1].hp
	s3.tick([back, idle])
	for i in 60: s3.tick([idle, idle])
	check(s3.f[1].hp < d0, "marionete: agarra o rival (%d -> %d)" % [d0, s3.f[1].hp])
	check(absf(s3.f[1].x - s3.f[0].x) < 1.6, "marionete: rival puxado (dist %.2f)" % absf(s3.f[1].x - s3.f[0].x))
	# Bote dourado (riposte da Penélope) existe e empurra
	var pm: Dictionary = CharacterDB.load_character("penelope")["moves"]["sp_riposte_p"]
	check(float(pm["knockback"]) >= 0.3, "bote dourado: empurra o rival")
	print("CONTRA-ATAQUES: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)
