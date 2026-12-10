extends SceneTree
## Esquiva Espectral, Purificação Arcana e queimadura do Rubrum reforçado (Varhen).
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
	# Esquiva Espectral
	var sim = FS.new(DB.load_character("varhen"), DB.load_character("dan"))
	sim.f[0].x = -0.4; sim.f[1].x = 0.4
	var seen := false
	var back := idle(); back["x"] = -1
	var hit := idle(); hit["light"] = true
	for fr in 90:
		sim.tick([back if fr >= 6 and fr < 20 else idle(), hit if fr == 4 else idle()])
		for ev in sim.last_events:
			if ev["type"] == "spectral": seen = true
	chk(seen, "evento spectral")
	chk(sim.f[0].x > sim.f[1].x - 0.001 or sim.f[0].x > 0.4, "varhen reaparece atrás do atacante (x=%s dan=%s)" % [sim.f[0].x, sim.f[1].x])
	chk(sim.f[0].hp == sim.f[0].max_hp, "sem dano na esquiva")
	# Purificação Arcana
	var s2 = FS.new(DB.load_character("varhen"), DB.load_character("dan"))
	var v = s2.f[0]
	v.meter = 50.0; v.dot_left = 200; v.dot_amt = 5
	var pg := idle(); pg["special"] = true; pg["grab"] = true
	for fr in 30:
		s2.tick([pg if fr == 3 else idle(), idle()])
	chk(v.dot_left == 0, "purificação limpa queimadura")
	chk(absf(v.meter - 25.0) < 0.5, "custa 25 de medidor (%s)" % v.meter)
	var s3 = FS.new(DB.load_character("varhen"), DB.load_character("dan"))
	s3.f[0].meter = 50.0
	for fr in 30:
		s3.tick([pg if fr == 3 else idle(), idle()])
	chk(s3.f[0].meter >= 49.5, "sem efeito negativo não gasta medidor (%s)" % s3.f[0].meter)
	print("varhen_spectral_test: ok=%d bad=%d" % [ok, bad])
	quit()
