extends SceneTree
## Rotas de combo: cancel normal->normal, normal->especial por direção (dir_cancel), jump_cancel após acerto.
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
var passed := 0
var failed := 0
func check(c: bool, m: String) -> void:
	if c: passed += 1
	else:
		failed += 1; print("FALHA: ", m)
func _init() -> void:
	var idle := {"x": 0, "up": false, "down": false, "light": false, "heavy": false, "grab": false}
	for cid in ["caesar", "razor", "penelope", "trinity", "dan", "marie", "lena", "hethepheres"]:
		var d: Dictionary = CharacterDB.load_character(cid)
		# a) light -> medium no hit
		var sim = FightSim.new(d, CharacterDB.load_character("dan"))
		sim.f[0].x = -0.3; sim.f[1].x = 0.3
		var seen := false
		var inp: Dictionary = idle.duplicate(); inp["light"] = true
		var med: Dictionary = idle.duplicate(); med["medium"] = true
		for i in 80:
			var cur: Dictionary = inp if i == 0 else idle
			if sim.f[0].move_name == "light" and sim.f[0].move_has_hit:
				cur = med
			sim.tick([cur, idle])
			if sim.f[0].move_name == "medium": seen = true
		check(seen, cid + ": light cancela em medium")
		# b) pesado/lançador + cima => pulo (jump_cancel), quando o personagem tem
		for mname in d["moves"]:
			if not d["moves"][mname].get("jump_cancel", false): continue
			var s2 = FightSim.new(d, CharacterDB.load_character("dan"))
			s2.f[0].x = -0.3; s2.f[1].x = 0.3
			s2.f[0].meter = 100.0
			var trig: Dictionary = idle.duplicate()
			if mname == "heavy": trig["heavy"] = true
			elif mname == "fwd_h":
				trig["heavy"] = true
				trig["x"] = 1
			else: trig["special"] = true
			for sk in d["specials"]:
				if d["specials"][sk] == mname:
					if sk == "fwd": trig["x"] = 1
					elif sk == "back": trig["x"] = -1
					elif sk == "down": trig["down"] = true
			var up: Dictionary = idle.duplicate(); up["up"] = true
			var jumped := false
			for i in 120:
				var cur: Dictionary = trig if i == 0 else idle
				if s2.f[0].move_name == mname and s2.f[0].move_has_hit: cur = up
				s2.tick([cur, idle])
				if s2.f[0].state == 2 and s2.f[0].move_name == "" and i > 3: jumped = true
			check(jumped or s2.f[1].hp == s2.f[1].max_hp, "%s: %s jump_cancel (ou não conectou)" % [cid, mname])
	# despertar por vida baixa
	for cid in ["caesar", "razor", "penelope"]:
		var d2: Dictionary = CharacterDB.load_character(cid)
		var sm = FightSim.new(d2, CharacterDB.load_character("dan"))
		sm.f[0].hp = int(0.25 * sm.f[0].max_hp)
		sm.tick([idle, idle])
		check(sm.f[0].awake_left > 0 and sm.f[0].awake_used, cid + ": despertar ativa com <30% HP")
		check(sm.f[1].awake_left == 0, cid + ": oponente sem despertar")
		var left: int = sm.f[0].awake_left
		sm.tick([idle, idle])
		check(sm.f[0].awake_left == left - 1 and not sm.f[0].awake_just, cid + ": despertar conta frames")
		check(absf(sm.f[0].awake_mult("walk_mult") - float(d2["awakening"]["walk_mult"])) < 0.001, cid + ": multiplicador ativo")
	# finalizações (Brutality/Fatality)
	for cid in ["caesar", "razor", "penelope"]:
		var d3: Dictionary = CharacterDB.load_character(cid)
		for fk in d3["finishers"]:
			var fid: String = d3["finishers"][fk]
			var sf = FightSim.new(d3, CharacterDB.load_character("dan"))
			sf.f[1].hp = 0
			sf.winner = 0
			check(not sf.begin_finisher(1, fid), cid + ": perdedor não finaliza")
			check(sf.begin_finisher(0, fid), cid + ": " + fid + " inicia")
			var n := 0
			while sf.cine != null and n < 800:
				sf.tick([idle, idle]); n += 1
			check(sf.cine == null and sf.f[1].hp == 0 and sf.f[1].state == 8 and sf.winner == 0, cid + ": " + fid + " termina com vítima KO (%d frames)" % n)
			check(not sf.begin_finisher(0, fid), cid + ": " + fid + " só uma vez")
	# formas do Caesar: troca manual a qualquer momento, sem depender de vida
	var dc: Dictionary = CharacterDB.load_character("caesar")
	var sc = FightSim.new(dc, CharacterDB.load_character("dan"))
	check(sc.f[0].form == 0 and sc.f[0].hp == sc.f[0].max_hp, "caesar: começa humano, vida cheia")
	var fa: Dictionary = idle.duplicate(); fa["form_a"] = true
	var fb: Dictionary = idle.duplicate(); fb["form_b"] = true
	sc.tick([fa, idle])
	check(sc.f[0].form == 1 and sc.f[0].moves["light"] == dc["moves"]["p_light"], "caesar: form_a -> Pantera (golpes da forma)")
	check(sc.f[0].form_mult("walk_mult") > 1.0, "caesar: Pantera mais rápida")
	for i in 45: sc.tick([idle, idle])
	sc.tick([fb, idle])
	check(sc.f[0].form == 2 and sc.f[0].moves["light"] == dc["moves"]["a_light"], "caesar: form_b -> Ave direto da Pantera")
	check(sc.f[0].form_mult("gravity_mult") < 1.0, "caesar: Ave com queda lenta")
	for i in 45: sc.tick([idle, idle])
	sc.tick([fb, idle])
	check(sc.f[0].form == 0 and sc.f[0].moves["light"] == dc["moves"]["light"], "caesar: form_b de novo volta ao humano")
	var sc2 = FightSim.new(dc, CharacterDB.load_character("dan"))
	sc2.tick([fa, idle]); sc2.tick([fa, idle])
	check(sc2.f[0].form == 1, "caesar: recarga evita troca repetida imediata")
	var sn = FightSim.new(CharacterDB.load_character("razor"), CharacterDB.load_character("dan"))
	sn.tick([fa, idle])
	check(sn.f[0].form == 0, "razor: sem formas, comando ignorado")
	print("COMBOS: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)
