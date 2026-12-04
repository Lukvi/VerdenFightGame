extends SceneTree
## Transição entre rounds: movimento real (sem teletransporte, sem cruzar), levantar do derrotado, preparação, trava de comandos,
## integridade de vida/placar, empate, lados invertidos e integração na cena (round seguinte começa certo).
const FightSim = preload("res://Game/Combat/FightSim.gd")
const FighterLogic = preload("res://Game/Combat/FighterLogic.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const RoundTransition = preload("res://Game/Combat/RoundTransition.gd")
const KinemIQ = preload("res://Game/Characters/KinemIQ.gd")
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
const IDS := ["trinity", "dan", "marie", "lena", "hethepheres", "caesar", "razor", "penelope"]
var ok := 0
var bad := 0
var f = null
var n := 0
var NEUTRAL := {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false, "form_a": false, "form_b": false}
var maxjump := 0.0
var last_x := [0.0, 0.0]
var seen_getup := false
var seen_walk := false
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)

## Roda a transição inteira e valida o caminho quadro a quadro.
func _scenario(a: String, b: String, ax: float, bx: float, winner: int, kos: Array, label: String) -> int:
	var sim = FightSim.new(CharacterDB.load_character(a), CharacterDB.load_character(b))
	sim.f[0].x = ax
	sim.f[1].x = bx
	for i in kos:
		sim.f[i].hp = 0
		sim.f[i]._set_state(FighterLogic.S.KO)
	sim.winner = winner
	var hp0 := [sim.f[0].hp, sim.f[1].hp]
	var tr = RoundTransition.new(sim, winner, [a, b])
	var left := 0 if ax <= bx else 1
	var px := [ax, bx]
	var frames := 0
	var getup_ok := true
	var saw_getup := [false, false]
	var saw_walk := false
	var max_step := 0.0
	var min_gap := 99.0
	var order_ok := true
	while not tr.tick():
		frames += 1
		for i in 2:
			max_step = maxf(max_step, absf(sim.f[i].x - px[i]))
			px[i] = sim.f[i].x
			if sim.f[i].state == FighterLogic.S.GETUP: saw_getup[i] = true
			if sim.f[i].state == FighterLogic.S.WALK: saw_walk = true
			# comandos de combate nunca aparecem: estados de ataque/bloqueio/pulo são impossíveis
			if sim.f[i].state in [FighterLogic.S.ATTACK, FighterLogic.S.JUMP, FighterLogic.S.BLOCK, FighterLogic.S.DASH, FighterLogic.S.HITSTUN]:
				getup_ok = false
		var d: float = sim.f[1 - left].x - sim.f[left].x
		min_gap = minf(min_gap, d)
		if d <= 0.0: order_ok = false
		if frames > 1000: break
	check(frames < 900, "%s: termina (%d quadros)" % [label, frames])
	check(max_step < 0.12, "%s: sem teletransporte (maior passo %.3f)" % [label, max_step])
	check(order_ok, "%s: os lutadores nunca se cruzam" % label)
	check(min_gap >= 0.9 or min_gap >= minf(absf(ax - bx), 0.9) - 0.01, "%s: distância mínima respeitada (%.2f)" % [label, min_gap])
	check(absf(sim.f[left].x + 2.0) < 0.001 and absf(sim.f[1 - left].x - 2.0) < 0.001, "%s: termina nas posições iniciais" % label)
	check(sim.f[0].state == FighterLogic.S.IDLE and sim.f[1].state == FighterLogic.S.IDLE, "%s: termina em IDLE" % label)
	check(getup_ok, "%s: nenhum estado de combate durante a transição" % label)
	check(sim.f[0].hp == hp0[0] and sim.f[1].hp == hp0[1], "%s: vida intacta" % label)
	check(sim.winner == winner, "%s: resultado intacto" % label)
	for i in kos:
		check(saw_getup[i], "%s: derrotado %d se levanta" % [label, i])
	check(saw_walk or (absf(ax + 2.0) < 0.05 and absf(bx - 2.0) < 0.05), "%s: houve caminhada real" % label)
	check(tr.swapped == (ax > bx), "%s: lados %s" % [label, "invertidos preservados" if ax > bx else "normais"])
	return frames

func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		# todos os personagens como derrotados e vencedores, em posições variadas
		var xs := [[-1.0, 3.0], [-5.5, -2.5], [4.0, 6.5], [0.2, 0.9], [-6.8, 6.8], [1.5, 4.5]]
		var k := 0
		for a in IDS:
			var b: String = IDS[(IDS.find(a) + 3) % 8]
			var p: Array = xs[k % xs.size()]
			_scenario(a, b, p[0], p[1], 0, [1], "%s venceu %s" % [a, b])
			_scenario(a, b, p[0], p[1], 1, [0], "%s caiu para %s" % [a, b])
			k += 1
		# lados invertidos (jogador 0 à direita)
		_scenario("marie", "razor", 3.0, -1.0, 0, [1], "lados invertidos")
		# empate: ambos de pé; empate com os dois no chão; vitória por tempo (derrotado de pé)
		_scenario("trinity", "dan", -1.0, 1.0, 2, [], "empate de pé")
		_scenario("lena", "caesar", -3.0, 3.0, 2, [0, 1], "duplo K.O.")
		_scenario("hethepheres", "penelope", -2.5, 0.5, 0, [], "vitória por tempo")
		# personalidades distintas: perfis e clipes de preparação existentes
		var geto := {}
		var walks := {}
		for id in IDS:
			var pf: Dictionary = RoundTransition.profile(id)
			geto[pf["getup_delay"]] = true
			walks[pf["walk_mult"]] = true
			check(KinemIQ.MAP.get(id, {}).has(String(pf["prep"])), "%s: clipe de preparação '%s' existe" % [id, pf["prep"]])
		check(geto.size() >= 6 and walks.size() >= 5, "perfis diferentes entre os oito lutadores (%d/%d)" % [geto.size(), walks.size()])
		# duração: Caesar (nervoso, demora) x Dan (enérgico)
		var fc := _scenario("caesar", "dan", -1.0, 1.0, 1, [0], "Caesar derrotado por Dan")
		var fd := _scenario("dan", "caesar", -1.0, 1.0, 0, [1], "Caesar derrotado (Dan vence)")
		var fd2 := _scenario("dan", "caesar", -1.0, 1.0, 1, [0], "Dan derrotado por Caesar")
		check(fc > fd2, "derrotado nervoso demora mais que o enérgico (%d > %d)" % [fc, fd2])
		# cena real
		f = FightScene.new()
		f.ids = ["marie", "razor"]; f.mode = "versus"; f.arena_id = "cemetery"; f.cpu_cfg = [-1, -1]
		f.scripted = func(_p): return {"x": 1, "up": false, "down": false, "light": true, "medium": false, "heavy": true, "special": true, "ult": false, "grab": false, "form_a": false, "form_b": false}
		f.show_intro = false
		root.add_child(f)
		return false
	if n == 20:
		f.intro = 0
		f.sim.f[0].x = -1.0
		f.sim.f[1].x = 3.0
		f.sim.f[1].hp = 0
		f.sim.f[1]._set_state(FighterLogic.S.KO)
		f.sim.winner = 0
		f.after = f.END_FRAMES - 1
		last_x = [f.sim.f[0].x, f.sim.f[1].x]
		return false
	if n > 20 and n < 1500:
		if f.rt != null:
			var vx: float = f.views[1].position.x
			var vx0: float = f.views[0].position.x
			maxjump = maxf(maxjump, maxf(absf(vx - last_x[1]), absf(vx0 - last_x[0])))
			last_x = [vx0, vx]
			if f.sim.f[1].state == FighterLogic.S.GETUP: seen_getup = true
			if f.sim.f[0].state == FighterLogic.S.WALK or f.sim.f[1].state == FighterLogic.S.WALK: seen_walk = true
			# placar na tela só atualiza ao fim
			check(f.hud.wins[0] == 0 and f.wins[0] == 1, "placar da tela adiado durante a transição (n=%d)" % n) if n % 40 == 0 else null
			check(f.sim.f[0].state != FighterLogic.S.ATTACK and f.sim.f[1].state != FighterLogic.S.ATTACK, "comandos ignorados durante a transição") if n % 7 == 0 else null
			check(f.sim.f[1].hp == 0 and f.sim.f[0].hp == f.sim.f[0].max_hp, "vida intacta na cena") if n % 50 == 0 else null
		elif f.round_no == 2 and f.intro > 0:
			check(absf(f.sim.f[0].x + 2.0) < 0.01 and absf(f.sim.f[1].x - 2.0) < 0.01, "round 2 começa nas posições iniciais")
			check(f.sim.winner == -1 and f.sim.f[0].hp == f.sim.f[0].max_hp and f.sim.f[1].hp == f.sim.f[1].max_hp, "round 2 com vida cheia")
			check(f.hud.wins[0] == 1 and f.wins == [1, 0], "placar atualizado no início do round 2")
			check(seen_getup and seen_walk, "derrotado levantou e houve caminhada na cena")
			check(maxjump < 0.2, "câmera/visual sem salto de posição (%.3f)" % maxjump)
			check(not f.match_over and f.result.is_empty(), "partida segue (sem tela de resultado)")
			print("round_transition_test: %d ok, %d falhas" % [ok, bad])
			quit(1 if bad > 0 else 0)
	if n >= 1500:
		check(false, "round 2 nunca começou (rt=%s round=%d)" % [str(f.rt != null), f.round_no])
		print("round_transition_test: %d ok, %d falhas" % [ok, bad])
		quit(1)
	return false
