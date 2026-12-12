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
	# Despertar: projétil duplo, espectros automáticos na esquiva
	var s4 = FS.new(DB.load_character("varhen"), DB.load_character("dan"))
	s4.f[0].awake_left = 600
	s4.f[0].res["fulgor"] = 100.0
	var spc := idle(); spc["special"] = true
	var n := 0
	for fr in 40:
		s4.tick([spc if fr == 2 else idle(), idle()])
		for ev in s4.last_events:
			if ev["type"] == "spawn": n += 1
		if n == 1 and fr == 16: break
	chk(n == 1 and s4.projs.size() >= 2, "despertar: projétil duplo (proj=%d)" % s4.projs.size())
	var s5 = FS.new(DB.load_character("varhen"), DB.load_character("dan"))
	s5.f[0].awake_left = 600
	s5.f[0].res["fulgor"] = 100.0
	var bk := idle(); bk["x"] = -1; bk["special"] = true
	var specs := 0
	for fr in 30:
		s5.tick([bk if fr == 2 else idle(), idle()])
	for p in s5.projs:
		if p["kind"] == "specters": specs += 1
	chk(specs >= 1, "despertar: espectros cobrem o passo (%d)" % specs)
	# IA nível 2 do Varhen usa a Esquiva Espectral contra um adversário agressivo
	var AI = load("res://Game/AI/FighterAI.gd")
	var uses := 0
	for sd in 6:
		var s6 = FS.new(DB.load_character("varhen"), DB.load_character("dan"))
		s6.f[0].x = -0.5; s6.f[1].x = 0.5
		var ai0 = AI.new(0, 2, 100 + sd)
		var atk := idle(); atk["light"] = true
		for fr in 400:
			var i1 := atk if fr % 40 == 5 else idle()
			s6.tick([ai0.decide(s6), i1])
			for ev in s6.last_events:
				if ev["type"] == "spectral": uses += 1
	chk(uses >= 1, "IA do Varhen usa a Esquiva Espectral (%d)" % uses)
	var s7 = FS.new(DB.load_character("varhen"), DB.load_character("dan"))
	s7.f[0].meter = 60.0; s7.f[0].dot_left = 400; s7.f[0].dot_amt = 1
	var ai7 = AI.new(0, 2, 3)
	var purged := false
	for fr in 300:
		s7.tick([ai7.decide(s7), idle()])
		if s7.f[0].purge_just: purged = true
	chk(purged, "IA do Varhen usa a Purificação Arcana")
	# SFX próprios existem
	var CS = load("res://Game/Core/CharSfx.gd")
	var pal: Dictionary = CS.PAL["varhen"]
	var names := [pal["hit_light"][0], pal["swing"][0], pal["ult_charge"][0], pal["ult_hit"][0], pal["ult_boom"][0], "var_fold", "var_purge"]
	for k in pal["move"]: names.append(pal["move"][k][0])
	for nm in names:
		chk(FileAccess.file_exists("res://Assets/Audio/sfx/%s.wav" % nm), "sfx " + String(nm))
	print("varhen_spectral_test: ok=%d bad=%d" % [ok, bad])
	quit()
