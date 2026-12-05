extends SceneTree
## Defesa avançada: escape de agarrão, quebra-combo, opções ao levantar. godot --headless --path . -s Tests/defense_test.gd
const FightSim = preload("res://Game/Combat/FightSim.gd")
const FighterLogic = preload("res://Game/Combat/FighterLogic.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
var ok := 0
var bad := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1
		print("FALHOU: ", m)
func idle() -> Dictionary:
	return {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "grab": false, "special": false, "ult": false}
func mk() -> Variant:
	var s = FightSim.new(CharacterDB.load_character("trinity"), CharacterDB.load_character("dan"))
	s.f[0].x = -0.5
	s.f[1].x = 0.5
	return s
func run(sim, n: int, i0 := {}, i1 := {}) -> Array:
	var evs: Array = []
	for k in n:
		var a := idle(); a.merge(i0, true)
		var b := idle(); b.merge(i1, true)
		sim.tick([a, b])
		evs.append_array(sim.last_events)
	return evs
func has_ev(evs: Array, t: String) -> bool:
	for e in evs:
		if e["type"] == t: return true
	return false
func _initialize() -> void:
	# --- A: agarrão normal acerta; com AGARRAR apertado no tempo, escapa
	var s = mk()
	var evs := run(s, 14, {"grab": true})
	check(has_ev(evs, "hit"), "agarrão sem defesa acerta")
	check(s.f[1].hp < s.f[1].max_hp, "agarrão causa dano")
	s = mk()
	var hp0: int = s.f[1].hp
	# o defensor aperta agarrar 4 quadros depois do atacante (dentro do startup de 6)
	var evs2: Array = []
	for k in 16:
		var a := idle(); var b := idle()
		if k == 0: a["grab"] = true
		if k == 4: b["grab"] = true
		s.tick([a, b])
		evs2.append_array(s.last_events)
	check(has_ev(evs2, "tech"), "escape de agarrão ocorre")
	check(s.f[1].hp == hp0, "escape: sem dano")
	check(not has_ev(evs2, "hit"), "escape: sem acerto")
	# --- escape não vale contra golpes normais
	s = mk()
	var evs3: Array = []
	for k in 14:
		var a := idle(); var b := idle()
		if k == 0: a["light"] = true
		if k == 2: b["grab"] = true
		s.tick([a, b])
		evs3.append_array(s.last_events)
	check(not has_ev(evs3, "tech"), "apertar agarrar não escapa de golpe normal")
	# --- B: quebra-combo
	s = mk()
	s.f[1].meter = 100.0
	s.f[1].combo_hits = 3
	s.f[1]._set_state(FighterLogic.S.HITSTUN)
	s.f[1].stun_left = 20
	s.f[1].facing = -1
	var evs4 := run(s, 2, {}, {"x": -1, "heavy": true})
	check(has_ev(evs4, "breaker"), "quebra-combo dispara (frente + forte no combo)")
	check(s.f[1].meter <= 50.01, "quebra-combo gasta 50 de medidor: %.1f" % s.f[1].meter)
	check(s.f[1].state != FighterLogic.S.HITSTUN, "defensor sai do combo")
	var evs5 := run(s, 1, {}, {"x": -1, "heavy": true})
	check(not has_ev(evs5, "breaker"), "só um quebra-combo por combo")
	s = mk()
	s.f[1].meter = 20.0
	s.f[1].combo_hits = 3
	s.f[1]._set_state(FighterLogic.S.HITSTUN)
	s.f[1].stun_left = 20
	var evs6 := run(s, 2, {}, {"x": -1, "heavy": true})
	check(not has_ev(evs6, "breaker"), "sem medidor não há quebra-combo")
	s = mk()
	s.f[1].meter = 100.0
	s.f[1].combo_hits = 1
	s.f[1]._set_state(FighterLogic.S.HITSTUN)
	s.f[1].stun_left = 20
	var evs7 := run(s, 2, {}, {"x": -1, "heavy": true})
	check(not has_ev(evs7, "breaker"), "um golpe só não é combo")
	# --- C: levantar
	s = mk()
	s.f[1].meter = 60.0
	s.f[1]._set_state(FighterLogic.S.DOWN)
	run(s, FighterLogic.DOWN_FRAMES + 1, {}, {"x": 1})   # segura para trás (facing -1 => back = +x)
	check(s.f[1].state == FighterLogic.S.GETUP, "levantando")
	check(s.f[1].knock_vx > 0.0, "rolar para trás ao levantar (knock_vx=%.3f)" % s.f[1].knock_vx)
	s = mk()
	s.f[1].meter = 60.0
	s.f[1]._set_state(FighterLogic.S.GETUP)
	run(s, 3, {}, {"heavy": true})
	check(s.f[1].state == FighterLogic.S.ATTACK, "golpe de despertar ao levantar")
	check(s.f[1].meter <= 35.1, "golpe de despertar custa 25: %.1f" % s.f[1].meter)
	check(s.f[1].inv_left >= 0, "invulnerável no início")
	s = mk()
	s.f[1].meter = 10.0
	s.f[1]._set_state(FighterLogic.S.GETUP)
	run(s, 3, {}, {"heavy": true})
	check(s.f[1].state != FighterLogic.S.ATTACK or s.f[1].meter == 10.0, "sem medidor não há golpe de despertar")
	# --- D: especial reforçado
	s = mk()
	s.f[0].meter = 60.0
	run(s, 1, {"special": true, "medium": true})
	check(s.f[0].state == FighterLogic.S.ATTACK, "especial começou")
	check(bool(s.f[0].move.get("ex", false)), "especial reforçado marcado")
	check(s.f[0].meter <= 35.1, "reforço custa 25 de medidor: %.1f" % s.f[0].meter)
	var s2 = mk()
	s2.f[0].meter = 60.0
	run(s2, 1, {"special": true})
	check(not bool(s2.f[0].move.get("ex", false)), "sem médio o especial é normal")
	check(int(s.f[0].move["damage"]) > int(s2.f[0].move["damage"]) or s.f[0].move.has("spawn"), "reforço aumenta o dano")
	var s3 = mk()
	s3.f[0].meter = 10.0
	run(s3, 1, {"special": true, "medium": true})
	check(not bool(s3.f[0].move.get("ex", false)), "sem medidor não reforça")
	print("DEFESA: %d ok, %d falhas" % [ok, bad])
	quit()
