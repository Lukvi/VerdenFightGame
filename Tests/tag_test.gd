extends SceneTree
## Duplas (Tag), camada de simulação: troca manual, troca no K.O., energia compartilhada, fim da luta.
var ok := 0
var bad := 0
func chk(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("FAIL ", m)
func idle() -> Dictionary:
	return {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false}
func mk(a: String, a2: String, b: String, b2: String):
	var DB = load("res://Game/Core/CharacterDB.gd")
	var FS = load("res://Game/Combat/FightSim.gd")
	var s = FS.new(DB.load_character(a), DB.load_character(b))
	s.set_partners(DB.load_character(a2) if a2 != "" else {}, DB.load_character(b2) if b2 != "" else {})
	return s
func _init():
	# 1v1 continua igual
	var s0 = mk("trinity", "", "dan", "")
	chk(not s0.has_partner(0) and not s0.can_tag(0), "sem parceiro não troca")
	var t := idle(); t["tag"] = true
	s0.tick([t, idle()])
	chk(s0.f[0].data["id"] == "trinity", "tag ignorado sem parceiro")
	# troca manual
	var s = mk("trinity", "lena", "dan", "razor")
	s.f[0].meter = 64.0; s.f[0].x = -1.0; s.f[1].x = 1.0
	for i in 5: s.tick([idle(), idle()])
	chk(s.can_tag(0), "pode trocar")
	s.tick([t, idle()])
	chk(s.f[0].data["id"] == "lena", "lena entrou")
	chk(s.bench[0].data["id"] == "trinity", "trinity no banco")
	chk(absf(s.f[0].meter - 64.0) < 1.0, "energia compartilhada (%s)" % s.f[0].meter)
	chk(absf(s.f[0].x + 1.0) < 0.2, "entra na posição de quem saiu")
	chk(s.f[0].inv_left > 0, "invulnerável ao entrar")
	chk(not s.can_tag(0), "recarga da troca")
	var evs: Array = s.last_events.filter(func(e): return e["type"] == "tag")
	chk(evs.size() == 1 and evs[0]["move"] == "manual", "evento tag manual")
	for i in 130: s.tick([idle(), idle()])
	chk(s.can_tag(0), "recarga termina")
	s.tick([t, idle()])
	chk(s.f[0].data["id"] == "trinity", "volta a trinity")
	# K.O. com parceiro: round continua e o parceiro entra
	var k = mk("trinity", "lena", "dan", "razor")
	k.f[1].hp = 0
	k.f[1]._set_state(load("res://Game/Combat/FighterLogic.gd").S.KO)
	var seen := false
	for i in 80:
		k.tick([idle(), idle()])
		if k.last_events.any(func(e): return e["type"] == "tag" and e["move"] == "ko"): seen = true
	chk(seen, "tag por K.O.")
	chk(k.winner == -1 and k.f[1].data["id"] == "razor" and k.f[1].hp > 0, "razor assume, luta segue")
	# dupla cai: fim
	k.f[1].hp = 0
	k.f[1]._set_state(load("res://Game/Combat/FighterLogic.gd").S.KO)
	for i in 5: k.tick([idle(), idle()])
	chk(k.winner == 0, "fim quando a dupla inteira cai")
	# tempo esgotado: vida total do lado decide
	var q = mk("trinity", "lena", "dan", "razor")
	q.f[0].hp = 100
	q.bench[0].hp = q.bench[0].max_hp
	q.f[1].hp = 700
	q.bench[1].hp = 50
	q.frames_left = 1
	q.tick([idle(), idle()])
	chk(q.winner == 0, "tempo: soma das vidas (%d x %d)" % [q.team_hp(0), q.team_hp(1)])
	# IA: com vida baixa e parceiro saudável, troca
	var AI = load("res://Game/AI/FighterAI.gd")
	var z = mk("trinity", "lena", "dan", "razor")
	z.f[0].hp = int(z.f[0].max_hp * 0.1)
	var ai = AI.new(0, 2, 99)
	var tagged := false
	for i in 300:
		var inp = ai.decide(z)
		z.tick([inp, idle()])
		if z.f[0].data["id"] == "lena": tagged = true; break
	chk(tagged, "IA troca com vida baixa")
	var z2 = mk("trinity", "lena", "dan", "razor")
	var ai2 = AI.new(0, 2, 99)
	var early := false
	for i in 200:
		z2.tick([ai2.decide(z2), idle()])
		if z2.f[0].data["id"] != "trinity": early = true
	chk(not early, "IA não troca com vida cheia")
	# assistência: todos os 9 como parceiro
	var FSc = load("res://Game/Combat/FightSim.gd")
	for pid in ["trinity", "dan", "caesar", "hethepheres", "lena", "marie", "penelope", "razor", "varhen"]:
		var host := "dan" if pid != "dan" else "trinity"
		var q2 = mk(host, pid, "razor" if pid != "razor" else "marie", "")
		q2.f[0].x = -3.0; q2.f[1].x = 3.0
		q2.f[0].meter = 80.0
		for i in 3: q2.tick([idle(), idle()])
		chk(FSc.assist_move_for(pid) != "" and q2.bench[0].moves.has(FSc.assist_move_for(pid)), pid + ": golpe de assistência existe")
		chk(q2.can_assist(0), pid + ": pode assistir")
		var ta := idle(); ta["tag"] = true; ta["down"] = true
		q2.tick([ta, idle()])
		chk(q2.f[0].data["id"] == pid and q2.f[0].move_name == FSc.assist_move_for(pid), pid + ": entra atacando (%s)" % q2.f[0].move_name)
		chk(absf(q2.f[0].meter - 55.0) < 1.5, pid + ": custa 25 (%s)" % q2.f[0].meter)
		var back := false
		for i in 120:
			q2.tick([idle(), idle()])
			if q2.f[0].data["id"] == host: back = true; break
		chk(back, pid + ": volta o titular")
	print("tag_test: ok=%d bad=%d" % [ok, bad])
	quit()
