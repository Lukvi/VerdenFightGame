extends SceneTree
## Ultimates com escolha: Dan "Invisível" (agarrão do alvo) e Caesar "Queda da Muralha" (Pantera/Águia).
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const FighterAI = preload("res://Game/AI/FighterAI.gd")
var passed := 0
var failed := 0
func check(c: bool, l: String) -> void:
	if c: passed += 1
	else:
		failed += 1; print("  FAIL ", l)

func _run(att: String, mv_ult: String, press: Dictionary, press_frame: int, who: int) -> Dictionary:
	var idle := {"x": 0, "up": false, "down": false, "light": false, "heavy": false, "grab": false}
	var sim = FightSim.new(CharacterDB.load_character(att), CharacterDB.load_character("trinity"))
	sim.f[0].x = -0.5; sim.f[1].x = 0.5
	sim.f[0].meter = 100.0
	sim.f[0].ult_force = mv_ult
	var u := idle.duplicate(); u["ult"] = true
	var hp0: int = sim.f[1].hp
	var started := false
	var ch := -1
	var n := 0
	var kd_after := false
	for i in 900:
		var ins := [idle, idle]
		if i == 0:
			ins[0] = u
		if sim.cine != null:
			started = true
			if int(sim.cine["frame"]) == press_frame:
				ins[who] = press
		sim.tick(ins)
		for e in sim.last_events:
			if String(e.get("type", "")) == "ult_choice":
				ch = int(e.get("a", e.get("amount", -1)))
		if started and sim.cine == null:
			kd_after = sim.f[1].kd
			break
		n += 1
	return {"dmg": hp0 - int(sim.f[1].hp), "choice": ch, "kd": kd_after, "ended": started and sim.cine == null}

func _init() -> void:
	var lt := {"x": 0, "up": false, "down": false, "light": true, "heavy": false, "grab": false}
	var idle := {"x": 0, "up": false, "down": false, "light": false, "heavy": false, "grab": false}
	# Dan: sem reação do alvo => 6 socos de 14 + final 55
	var r1 := _run("dan", "ult_d1", idle, -1, 1)
	check(r1["ended"], "dan: ultimate termina")
	check(r1["dmg"] == 6 * 24 + 130, "dan sem agarrão: 274 de dano (%d)" % r1["dmg"])
	check(r1["kd"], "dan sem agarrão: alvo cai")
	# Dan: alvo aperta um ataque dentro da janela (f205-245) => agarra: 6 socos + 12, sem queda
	var r2 := _run("dan", "ult_d1", lt, 215, 1)
	check(r2["dmg"] == 6 * 24 + 25, "dan agarrado: 169 de dano (%d)" % r2["dmg"])
	check(not r2["kd"], "dan agarrado: alvo não cai")
	# apertar cedo demais (antes da janela) não conta
	var r3 := _run("dan", "ult_d1", lt, 180, 1)
	check(r3["dmg"] == 6 * 24 + 130, "dan: apertar antes da janela não agarra (%d)" % r3["dmg"])
	# o atacante apertando um ataque não decide nada
	var r4 := _run("dan", "ult_d1", lt, 215, 0)
	check(r4["dmg"] == 6 * 24 + 130, "dan: só o alvo agarra (%d)" % r4["dmg"])
	# Caesar: H = pantera (5x32 + 115), G = águia (3x50 + 125)
	var fa := idle.duplicate(); fa["form_a"] = true
	var fb := idle.duplicate(); fb["form_b"] = true
	var c1 := _run("caesar", "ult_c1", fa, 150, 0)
	check(c1["dmg"] == 5 * 32 + 115, "caesar H: pantera 275 (%d)" % c1["dmg"])
	var c2 := _run("caesar", "ult_c1", fb, 150, 0)
	check(c2["dmg"] == 3 * 50 + 125, "caesar G: águia 275 (%d)" % c2["dmg"])
	# IA decide a reação de forma determinística por nível
	var ai1 := FighterAI.new(1, 2, 7)
	var ai2 := FighterAI.new(1, 2, 7)
	check(ai1.rng.randf() == ai2.rng.randf(), "IA: sorteio reprodutível com a mesma semente")
	# Heth: contra-ataque Runa da Fúria (P2 ataca, P1 aperta ult na janela) => 268 de dano e guarda quebrada
	var sim = FightSim.new(CharacterDB.load_character("hethepheres"), CharacterDB.load_character("trinity"))
	sim.f[0].x = -0.45; sim.f[1].x = 0.45
	sim.f[0].meter = 100.0
	sim.f[0].ult_force = "ult_h1"
	var hp0: int = sim.f[1].hp
	var hv := {"x": 0, "up": false, "down": false, "light": false, "heavy": true, "grab": false}
	var uu := idle.duplicate(); uu["ult"] = true
	var started := false
	var gb := 0
	var ev_gb := false
	for i in 1200:
		var ins := [idle, idle]
		if i >= 7 and i <= 9: ins[1] = hv
		if i == 0: ins[0] = uu
		sim.tick(ins)
		for e in sim.last_events:
			if String(e.get("type", "")) == "guard_break": ev_gb = true
		if sim.cine != null: started = true
		if started and sim.cine == null:
			gb = int(sim.f[1].guard_broken)
			break
	check(started, "heth: contra-ataque dispara a ultimate")
	check(hp0 - int(sim.f[1].hp) == 268, "heth: 268 de dano (%d)" % (hp0 - int(sim.f[1].hp)))
	check(gb > 300 and ev_gb, "heth: guarda do alvo quebrada (%d)" % gb)
	# Dan: Escudo de Vento => 204 + 2x o dano do golpe recebido; também pega projéteis
	for modo in ["melee", "proj"]:
		var sd = FightSim.new(CharacterDB.load_character("dan"), CharacterDB.load_character("trinity"))
		sd.f[0].x = -0.45; sd.f[1].x = 0.45
		sd.f[0].meter = 100.0
		sd.f[0].ult_force = "ult_d2"
		var hpd: int = sd.f[1].hp
		var trig := 0
		var started_d := false
		for i in 1200:
			var ins2 := [idle, idle]
			if i == 0: ins2[0] = uu
			if modo == "melee":
				trig = int(sd.f[1].moves["heavy"]["damage"])
				if i >= 7 and i <= 9: ins2[1] = hv
			elif i == 10:
				trig = 50
				sd.f[1].x = 3.0
				sd.projs.append({"id": 99, "owner": 1, "dir": -1, "x": -0.3, "y": 1.1, "vx": 0.0, "vy": 0.0, "life": 60, "hits": 1, "cd": 0, "age": 0,
					"rate": 20, "kind": "orb", "radius": 0.3, "ry": 0.7, "name": "teste_proj",
					"move": {"damage": 50, "hitstun": 10, "blockstun": 8, "knockback": 0.1, "height": "mid", "meter": 0}})
			sd.tick(ins2)
			if sd.cine != null: started_d = true
			if started_d and sd.cine == null: break
		check(started_d, "dan vento (%s): contra-ataque dispara" % modo)
		check(hpd - int(sd.f[1].hp) == 204 + 2 * trig, "dan vento (%s): 204 + 2x%d (%d)" % [modo, trig, hpd - int(sd.f[1].hp)])
	# Razor: Não Consegue Me Tocar => 240 base; cada golpe do alvo na janela volta contra ele (35, máx. 3)
	for atq in [0, 1, 5]:
		var sr = FightSim.new(CharacterDB.load_character("razor"), CharacterDB.load_character("trinity"))
		sr.f[0].x = -0.8; sr.f[1].x = 0.8
		sr.f[0].meter = 100.0
		sr.f[0].ult_force = "ult_r1"
		var hpr: int = sr.f[1].hp
		var presses := 0
		var started_r := false
		for i in 1200:
			var insr := [idle, idle]
			if i == 0: insr[0] = uu
			if sr.cine != null and presses < atq and int(sr.cine["frame"]) >= 35 and int(sr.cine["frame"]) % 25 == 0:
				insr[1] = hv
				presses += 1
			sr.tick(insr)
			if sr.cine != null: started_r = true
			if started_r and sr.cine == null: break
		check(started_r, "razor intocável (%d ataques): inicia" % atq)
		check(hpr - int(sr.f[1].hp) == 240 + 35 * mini(atq, 3), "razor intocável (%d ataques): %d de dano" % [atq, hpr - int(sr.f[1].hp)])
	# Razor: O Estalo => luta fantasma sem dano; no estalo cobra 170 acumulados + 80; final 100 = 350
	var se = FightSim.new(CharacterDB.load_character("razor"), CharacterDB.load_character("trinity"))
	se.f[0].x = -0.6; se.f[1].x = 0.6
	se.f[0].meter = 100.0
	se.f[0].ult_force = "ult_r3"
	var hpe: int = se.f[1].hp
	var started_e := false
	var hp_ghost := -1
	var hp_snap := -1
	for i in 1200:
		se.tick([uu if i == 0 else idle, idle])
		if se.cine != null:
			started_e = true
			if int(se.cine["frame"]) == 220: hp_ghost = se.f[1].hp
			if int(se.cine["frame"]) == 251: hp_snap = se.f[1].hp
		if started_e and se.cine == null: break
	check(hp_ghost == hpe, "razor estalo: golpes fantasma não causam dano (%d)" % (hpe - hp_ghost))
	check(hpe - hp_snap == 250, "razor estalo: o estalo cobra 250 de uma vez (%d)" % (hpe - hp_snap))
	check(hpe - int(se.f[1].hp) == 350, "razor estalo: total 350 (%d)" % (hpe - int(se.f[1].hp)))
	# Caesar: Eu Não Vou Fugir Mais => contra-ataque (melee e projétil), 220 + 2x golpe; ele recebe metade do golpe
	for modo in ["melee", "proj"]:
		var sc3 = FightSim.new(CharacterDB.load_character("caesar"), CharacterDB.load_character("trinity"))
		sc3.f[0].x = -0.45; sc3.f[1].x = 0.45
		sc3.f[0].meter = 100.0
		sc3.f[0].ult_force = "ult_c3"
		var hp_v: int = sc3.f[1].hp
		var hp_c: int = sc3.f[0].hp
		var trig3 := 0
		var st3 := false
		for i in 1200:
			var ins3 := [idle, idle]
			if i == 0: ins3[0] = uu
			if modo == "melee":
				trig3 = int(sc3.f[1].moves["heavy"]["damage"])
				if i >= 7 and i <= 9: ins3[1] = hv
			elif i == 10:
				trig3 = 50
				sc3.f[1].x = 3.0
				sc3.projs.append({"id": 98, "owner": 1, "dir": -1, "x": -0.3, "y": 1.1, "vx": 0.0, "vy": 0.0, "life": 60, "hits": 1, "cd": 0, "age": 0,
					"rate": 20, "kind": "orb", "radius": 0.3, "ry": 0.7, "name": "teste_proj",
					"move": {"damage": 50, "hitstun": 10, "blockstun": 8, "knockback": 0.1, "height": "mid", "meter": 0}})
			sc3.tick(ins3)
			if sc3.cine != null: st3 = true
			if st3 and sc3.cine == null: break
		check(st3, "caesar escudo (%s): dispara" % modo)
		check(hp_v - int(sc3.f[1].hp) == 220 + 2 * trig3, "caesar escudo (%s): 220 + 2x%d (%d)" % [modo, trig3, hp_v - int(sc3.f[1].hp)])
		check(hp_c - int(sc3.f[0].hp) == int(round(trig3 * 0.5)), "caesar escudo (%s): recebe metade do golpe (%d)" % [modo, hp_c - int(sc3.f[0].hp)])
	# Trinity: Resposta ao Estalo => só contra ultimate; cancela a do rival, 300 de dano, zera o medidor dele e dá 50 a ela
	for modo in ["ult", "normal"]:
		var st = FightSim.new(CharacterDB.load_character("trinity"), CharacterDB.load_character("dan"))
		st.f[0].x = -0.45; st.f[1].x = 0.45
		st.f[0].meter = 0.0
		st.f[0].meter = 100.0
		st.f[1].meter = 100.0
		st.f[0].ult_force = "ult_t3"
		st.f[1].ult_force = "ult_d1"
		var hp_d: int = st.f[1].hp
		var cid_seen := ""
		for i in 700:
			var inst := [idle, idle]
			if i == 0: inst[0] = uu
			if modo == "ult" and i == 7: inst[1] = uu
			if modo == "normal" and i >= 7 and i <= 9: inst[1] = hv
			st.tick(inst)
			if st.cine != null: cid_seen = String(st.cine.get("id", cid_seen))
			if cid_seen != "" and st.cine == null: break
		if modo == "ult":
			check(cid_seen == "t3_resposta", "trinity resposta: cena dela substitui a do rival (%s)" % cid_seen)
			check(hp_d - int(st.f[1].hp) == 300, "trinity resposta: 300 de dano (%d)" % (hp_d - int(st.f[1].hp)))
			check(st.f[1].meter == 0.0 and st.f[0].meter >= 50.0, "trinity resposta: zera o medidor do rival e dá 50 a ela")
		else:
			check(cid_seen != "t3_resposta", "trinity resposta: golpe normal NÃO dispara (%s)" % cid_seen)
	# Lena: Todas as Coroas => ponto certo (truth) = 320; errado = 140; sem escolha = decidido pela sim
	for pick in [1, 2, 0]:
		var sl = FightSim.new(CharacterDB.load_character("lena"), CharacterDB.load_character("trinity"))
		sl.f[0].x = -0.7; sl.f[1].x = 0.7
		sl.f[0].meter = 100.0
		sl.f[0].ult_force = "ult_l1"
		var hpl: int = sl.f[1].hp
		var started_l := false
		var truth := 0
		for i in 1200:
			var insl := [idle, idle]
			if i == 0: insl[0] = uu
			if sl.cine != null:
				truth = int(sl.cine.get("truth", truth))
				if int(sl.cine["frame"]) == 105 and pick > 0:
					var fi: Dictionary = idle.duplicate(); fi["form_a" if pick == 1 else "form_b"] = true
					insl[0] = fi
			sl.tick(insl)
			if sl.cine != null: started_l = true
			if started_l and sl.cine == null: break
		var eff: int = pick if pick > 0 else int(sl.cine["choice"]) if sl.cine != null else pick
		check(started_l and truth in [1, 2], "lena coroas (escolha %d): inicia com ponto certo %d" % [pick, truth])
		if pick > 0:
			check(hpl - int(sl.f[1].hp) == (320 if pick == truth else 140), "lena coroas (escolha %d, certo %d): %d" % [pick, truth, hpl - int(sl.f[1].hp)])
		else:
			check(hpl - int(sl.f[1].hp) in [140, 320], "lena coroas (sem escolha): %d" % (hpl - int(sl.f[1].hp)))
	# Trinity: Vindheed Quebra-Correntes => só contra agarrão; 240 + guarda quebrada; golpe normal não dispara
	for modo in ["grab", "normal"]:
		var sg = FightSim.new(CharacterDB.load_character("trinity"), CharacterDB.load_character("dan"))
		sg.f[0].x = -0.4; sg.f[1].x = 0.4
		sg.f[0].meter = 100.0
		sg.f[0].ult_force = "ult_t1"
		var gbk: Dictionary = idle.duplicate(); gbk["grab"] = true
		var hpg: int = sg.f[1].hp
		var idg := ""
		for i in 700:
			var insg := [idle, idle]
			if i == 0: insg[0] = uu
			if i >= 8 and i <= 10: insg[1] = gbk if modo == "grab" else hv
			sg.tick(insg)
			if sg.cine != null: idg = String(sg.cine.get("id", idg))
			if idg != "" and sg.cine == null: break
		if modo == "grab":
			check(idg == "t1_correntes", "trinity correntes: agarrão dispara (%s)" % idg)
			check(hpg - int(sg.f[1].hp) == 240, "trinity correntes: 240 de dano (%d)" % (hpg - int(sg.f[1].hp)))
			check(sg.f[1].guard_broken > 0, "trinity correntes: guarda do rival quebrada")
		else:
			check(idg != "t1_correntes", "trinity correntes: golpe normal NÃO dispara (%s)" % idg)
	# Lena: Adaga => 255 + sangramento 72 (12 a cada 30 quadros por 180), nunca letal
	var sa = FightSim.new(CharacterDB.load_character("lena"), CharacterDB.load_character("trinity"))
	sa.f[0].x = -0.65; sa.f[1].x = 0.65
	sa.f[0].meter = 100.0
	sa.f[0].ult_force = "ult_l3"
	var hpa: int = sa.f[1].hp
	var ended := false
	var hp_end := 0
	for i in 1500:
		sa.tick([uu if i == 0 else idle, idle])
		if sa.cine != null: ended = true
		elif ended and hp_end == 0:
			hp_end = sa.f[1].hp
	check(hpa - hp_end <= 255 + 12, "lena adaga: dano da cena ~255 (%d)" % (hpa - hp_end))
	check(hpa - int(sa.f[1].hp) == 255 + 72, "lena adaga: sangramento soma 72 (total %d)" % (hpa - int(sa.f[1].hp)))
	# Marie: Esfera Negra => não fugiu = 280; fugiu (8 toques) = 90
	for fuga in [false, true]:
		var sm = FightSim.new(CharacterDB.load_character("marie"), CharacterDB.load_character("trinity"))
		sm.f[0].x = -0.9; sm.f[1].x = 0.9
		sm.f[0].meter = 100.0
		sm.f[0].ult_force = "ult_m3"
		var hpm: int = sm.f[1].hp
		var st_m := false
		var toques := 0
		for i in 1500:
			var insm := [idle, idle]
			if i == 0: insm[0] = uu
			if fuga and sm.cine != null and int(sm.cine["frame"]) >= 100 and int(sm.cine["frame"]) < 150:
				if int(sm.cine["frame"]) % 2 == 0:
					insm[1] = hv
			sm.tick(insm)
			if sm.cine != null: st_m = true
			if st_m and sm.cine == null: break
		check(st_m, "marie esfera (fuga=%s): inicia" % str(fuga))
		check(hpm - int(sm.f[1].hp) == (90 if fuga else 280), "marie esfera (fuga=%s): %d" % [str(fuga), hpm - int(sm.f[1].hp)])
	# Heth: Você Apenas Executa => 200 + 30 por repetição do golpe mais usado (últimos 8 golpes)
	for hist in [[], ["light", "medium", "heavy"], ["light", "light", "light", "light", "medium"]]:
		var sh = FightSim.new(CharacterDB.load_character("hethepheres"), CharacterDB.load_character("dan"))
		sh.f[0].x = -0.6; sh.f[1].x = 0.6
		sh.f[0].meter = 100.0
		sh.f[0].ult_force = "ult_h2"
		sh.f[1].move_hist = hist.duplicate()
		var hph: int = sh.f[1].hp
		var st_h := false
		var cnt := {}
		var best := 0
		for mn in hist:
			cnt[mn] = int(cnt.get(mn, 0)) + 1
			best = maxi(best, int(cnt[mn]))
		for i in 1500:
			sh.tick([uu if i == 0 else idle, idle])
			if sh.cine != null: st_h = true
			if st_h and sh.cine == null: break
		check(st_h, "heth executa (%s): inicia" % str(hist))
		check(hph - int(sh.f[1].hp) == 200 + 30 * best, "heth executa (%s): 200+30x%d (%d)" % [str(hist), best, hph - int(sh.f[1].hp)])
	# Dan: Asas de Mubarak => 240 e o chão encolhe (meia largura 3.5 por 720 quadros), empurrando os dois para dentro
	var sw = FightSim.new(CharacterDB.load_character("dan"), CharacterDB.load_character("trinity"))
	sw.f[0].x = -4.5; sw.f[1].x = -3.3
	sw.f[0].meter = 100.0
	sw.f[0].ult_force = "ult_d3"
	var hpw: int = sw.f[1].hp
	var st_w := false
	var hp_cine := 0
	for i in 1500:
		sw.tick([uu if i == 0 else idle, idle])
		if sw.cine != null: st_w = true
		elif st_w and hp_cine == 0: hp_cine = sw.f[1].hp
		if st_w and sw.cine == null and i > 200 and sw.arena_left > 0 and sw.arena_left < 600: break
	check(st_w and hpw - hp_cine == 240, "dan asas: 240 de dano (%d)" % (hpw - hp_cine))
	check(sw.arena_half == 3.5 and absf(sw.f[0].x) <= 3.5 + 0.01 and absf(sw.f[1].x) <= 3.5 + 0.01, "dan asas: chão encolhido e lutadores empurrados para dentro (%.2f / %.2f)" % [sw.f[0].x, sw.f[1].x])
	for i in 700: sw.tick([idle, idle])
	check(sw.arena_half == 7.0, "dan asas: palco volta ao normal depois de 720 quadros")
	# Penélope: Manto de Dores => a cena abre o manto sem dano; absorve tudo; no fim, onda = 60 + guardado
	for atacar in [false, true]:
		var sp = FightSim.new(CharacterDB.load_character("penelope"), CharacterDB.load_character("trinity"))
		sp.f[0].x = -0.6; sp.f[1].x = 0.6
		sp.f[0].meter = 100.0
		sp.f[0].ult_force = "ult_p3"
		var hpp: int = sp.f[1].hp
		var hpa_p: int = sp.f[0].hp
		var started_p := false
		var manto_on := false
		var wave := 0
		for i in 1500:
			var insp := [idle, idle]
			if i == 0: insp[0] = uu
			if atacar and manto_on and sp.f[0].manto_left > 200 and i % 30 == 0:
				insp[1] = hv
			sp.tick(insp)
			if sp.cine != null: started_p = true
			if started_p and sp.cine == null and sp.f[0].manto_left > 0: manto_on = true
			for ev in sp.last_events:
				if ev["type"] == "manto_release": wave = int(ev["damage"])
			if wave > 0 or (manto_on and sp.f[0].manto_left == 0 and not sp.f[0].manto_pending): break
		check(manto_on, "penélope manto (ataque=%s): manto abre" % str(atacar))
		check(sp.f[0].hp == hpa_p, "penélope manto (ataque=%s): ela não sofre dano (%d)" % [str(atacar), hpa_p - sp.f[0].hp])
		check(wave >= 60 and wave <= 420, "penélope manto (ataque=%s): onda de %d" % [str(atacar), wave])
		if atacar: check(wave > 60, "penélope manto: dano absorvido aumenta a onda (%d)" % wave)
		check(hpp - int(sp.f[1].hp) == wave, "penélope manto (ataque=%s): rival leva exatamente a onda (%d vs %d)" % [str(atacar), hpp - int(sp.f[1].hp), wave])
	# Lena: Chi Desacelerado => 280 de dano e exaustão (30 de dano nela + ela fica caída)
	var sl = FightSim.new(CharacterDB.load_character("lena"), CharacterDB.load_character("trinity"))
	sl.f[0].x = -0.45; sl.f[1].x = 0.45
	sl.f[0].meter = 100.0;
	sl.f[0].ult_force = "ult_l2"
	var la0: int = sl.f[0].hp
	var ld0: int = sl.f[1].hp
	var l_started := false
	var l_exh := false
	for i in 900:
		var ins2 := [idle, idle]
		if i == 0: ins2[0] = uu
		sl.tick(ins2)
		for e in sl.last_events:
			if String(e.get("type", "")) == "exhaust": l_exh = true
		if sl.cine != null: l_started = true
		if l_started and sl.cine == null: break
	check(l_started, "lena: ult_l2 inicia")
	check(ld0 - int(sl.f[1].hp) == 280, "lena: 280 de dano (%d)" % (ld0 - int(sl.f[1].hp)))
	check(l_exh and la0 - int(sl.f[0].hp) == 30 and sl.f[0].stun_left > 40, "lena: exaustão (-%d, stun %d)" % [la0 - int(sl.f[0].hp), sl.f[0].stun_left])
	# Trinity: Sangue e Água => custa 60 de HP dela; dano escala com a vida que falta (mais forte ferida)
	var tot: Array = []
	for start_hp in [1000, 300]:
		var st = FightSim.new(CharacterDB.load_character("trinity"), CharacterDB.load_character("dan"))
		st.f[0].x = -0.45; st.f[1].x = 0.45
		st.f[0].meter = 100.0
		st.f[0].ult_force = "ult_t2"
		st.f[0].hp = start_hp
		var td0: int = st.f[1].hp
		var t_started := false
		for i in 900:
			var ins3 := [idle, idle]
			if i == 0: ins3[0] = uu
			st.tick(ins3)
			if st.cine != null: t_started = true
			if t_started and st.cine == null: break
		tot.append([td0 - int(st.f[1].hp), int(st.f[0].hp)])
	check(tot[0][1] == 940 and tot[1][1] == 240, "trinity: custa 60 de HP (%s)" % str(tot))
	check(tot[0][0] >= 270 and tot[0][0] <= 300 and tot[1][0] > tot[0][0] + 100, "trinity: dano escala com HP baixo (%d vs %d)" % [tot[0][0], tot[1][0]])
	# Heth: Último Dever => dano base 270 com vida cheia; com vida baixa cresce (até +100%), sem custo de HP
	var hd: Array = []
	for hhp in [-1, 200]:
		var sh = FightSim.new(CharacterDB.load_character("hethepheres"), CharacterDB.load_character("trinity"))
		sh.f[0].x = -0.45; sh.f[1].x = 0.45
		sh.f[0].meter = 100.0
		sh.f[0].ult_force = "ult_h3"
		if hhp > 0: sh.f[0].hp = hhp
		var hd0: int = sh.f[1].hp
		var h_started := false
		for i in 900:
			var ins4 := [idle, idle]
			if i == 0: ins4[0] = uu
			sh.tick(ins4)
			if sh.cine != null: h_started = true
			if h_started and sh.cine == null: break
		hd.append([hd0 - int(sh.f[1].hp), int(sh.f[0].hp)])
	check(hd[0][0] == 270 and hd[1][1] == 200, "heth dever: sem custo de HP (%s)" % str(hd))
	check(hd[1][0] >= 450 and hd[1][0] <= 560, "heth dever: dano cresce com HP baixo (%d vs %d)" % [hd[0][0], hd[1][0]])
	# Caesar: Golpes Aleatórios => erros encadeados crescentes (4,10,18,30) + golpe limpo 220 = 282
	var sc = FightSim.new(CharacterDB.load_character("caesar"), CharacterDB.load_character("trinity"))
	sc.f[0].x = -0.45; sc.f[1].x = 0.45
	sc.f[0].meter = 100.0
	sc.f[0].ult_force = "ult_c2"
	var cd0: int = sc.f[1].hp
	var c_started := false
	var c_hits: Array = []
	for i in 900:
		var ins5 := [idle, idle]
		if i == 0: ins5[0] = uu
		sc.tick(ins5)
		for e in sc.last_events:
			if String(e.get("type", "")) == "ult_hit": c_hits.append(int(e["damage"]))
		if sc.cine != null: c_started = true
		if c_started and sc.cine == null: break
	check(c_hits == [4, 10, 18, 30, 220] and cd0 - int(sc.f[1].hp) == 282, "caesar: golpes aleatorios %s" % str(c_hits))
	# Marie: A Lâmina que Racha => 290 de dano e o alvo fica sem golpes especiais (1500 quadros)
	var sp_res: Array = []
	for broken in [true, false]:
		var sm = FightSim.new(CharacterDB.load_character("marie"), CharacterDB.load_character("trinity"))
		sm.f[0].x = -0.45; sm.f[1].x = 0.45
		sm.f[0].meter = 100.0
		sm.f[0].ult_force = "ult_m2"
		var md0: int = sm.f[1].hp
		var m_started := false
		for i in 900:
			var ins6 := [idle, idle]
			if i == 0: ins6[0] = uu
			sm.tick(ins6)
			if sm.cine != null: m_started = true
			if m_started and sm.cine == null: break
		var dmg_m: int = md0 - int(sm.f[1].hp)
		if not broken:
			sm.f[1].specials_broken = 0
		sm.f[1].meter = 100.0
		for rk in sm.f[1].res.keys():
			sm.f[1].res[rk] = 100.0
		var spv := idle.duplicate(); spv["special"] = true
		var moved := false
		for i in 400:
			var ins7 := [idle, idle]
			if i >= 300 and i < 306: ins7[1] = spv
			sm.tick(ins7)
			if i >= 300 and String(sm.f[1].move_name).begins_with("sp_"): moved = true
		sp_res.append([dmg_m, moved, int(sm.f[1].specials_broken)])
	check(sp_res[0][0] == 290 and sp_res[0][1] == false and sp_res[0][2] > 900, "marie: arma rachada bloqueia especiais %s" % str(sp_res))
	check(sp_res[1][1] == true, "marie: controle (sem quebra) usa especial %s" % str(sp_res))
	# Penélope: Correntes que Reaparecem => 318 de dano; VÍNCULO: o alvo sofre 60% do que causar a ela (nunca letal)
	var sb = FightSim.new(CharacterDB.load_character("penelope"), CharacterDB.load_character("trinity"))
	sb.f[0].x = -0.45; sb.f[1].x = 0.45
	sb.f[0].meter = 100.0
	sb.f[0].ult_force = "ult_p2"
	var bd0: int = sb.f[1].hp
	var b_started := false
	for i in 900:
		var ins8 := [idle, idle]
		if i == 0: ins8[0] = uu
		sb.tick(ins8)
		if sb.cine != null: b_started = true
		if b_started and sb.cine == null: break
	var b_dmg: int = bd0 - int(sb.f[1].hp)
	var b_bond: int = int(sb.f[1].bond)
	var echo_ev := false
	var pen_hp := 0
	var tri_hp := 0
	var lt2 := idle.duplicate(); lt2["light"] = true
	for i in 500:
		var ins9 := [idle, idle]
		if i == 300:
			sb.f[0].x = -0.3; sb.f[1].x = 0.3
			pen_hp = sb.f[0].hp; tri_hp = sb.f[1].hp
		if i >= 301 and i < 304: ins9[1] = lt2
		sb.tick(ins9)
		for e in sb.last_events:
			if String(e.get("type", "")) == "bond_echo": echo_ev = true
	var pen_loss: int = pen_hp - int(sb.f[0].hp)
	var tri_loss: int = tri_hp - int(sb.f[1].hp)
	check(b_dmg == 318 and b_bond > 800, "penelope: 318 de dano e vinculo (%d, %d)" % [b_dmg, b_bond])
	check(echo_ev and pen_loss > 0 and tri_loss == int(round(float(pen_loss) * 0.6)), "penelope: vinculo devolve 60%% (ela -%d, ele -%d)" % [pen_loss, tri_loss])
	print("ULTS COM ESCOLHA: %d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)
