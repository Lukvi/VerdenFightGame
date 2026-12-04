extends SceneTree
## Torneio dos Reinos: chave, sorteio, simulação CPU x CPU, avanço de rodadas, eliminação, campeão.
const Tournament = preload("res://Game/Modes/Tournament.gd")
const POOL := ["trinity", "dan", "marie", "lena", "hethepheres", "caesar", "razor", "penelope"]
var ok := 0
var bad := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)
func _process(_d: float) -> bool:
	var t = Tournament.create(POOL, ["marie"], 8, 1, 42)
	check(t.size == 8 and t.entrants.size() == 8, "chave de 8")
	check("marie" in t.entrants and t.entrants.count("marie") == 1, "humano na chave uma vez")
	var u := {}
	for e in t.entrants: u[e] = true
	check(u.size() == 8, "sem repetidos")
	check(t.round_name() == "QUARTAS DE FINAL" and t.total_rounds() == 3, "nome da rodada e total")
	var t2 = Tournament.create(POOL, ["marie"], 8, 1, 42)
	check(t2.entrants == t.entrants, "sorteio determinístico")
	check(Tournament.create(POOL, ["marie"], 8, 1, 43).entrants != t.entrants, "outra semente, outra chave")
	var t4 = Tournament.create(POOL, ["lena"], 4, 0, 5)
	check(t4.size == 4 and t4.round_name() == "SEMIFINAIS", "chave de 4")
	# dois humanos só se encontram na final
	var th = Tournament.create(POOL, ["dan", "razor"], 8, 1, 9)
	var pa: int = th.entrants.find("dan")
	var pb: int = th.entrants.find("razor")
	check((pa < 4) != (pb < 4), "humanos em metades opostas")
	# humano na chave de 4 com pool menor
	var tp = Tournament.create(["dan", "lena", "marie"], ["dan"], 8, 1, 1)
	check(tp.size == 2, "pool pequeno reduz a chave para potência de 2")
	# fluxo: simula CPU x CPU, joga as do humano
	var guard := 0
	while not t.finished() and guard < 8:
		t.advance_cpu()
		var m: Dictionary = t.next_human_match()
		while not m.is_empty():
			var me := "marie"
			t.report(m, me, [2, 0] if me == m["a"] else [0, 2])
			m = t.next_human_match()
		check(t.round_complete(), "rodada completa após jogar tudo (rodada %d)" % t.round_idx)
		t.next_round()
		guard += 1
	check(t.finished() and t.champion == "marie", "humano invicto é campeão")
	check(t.placement("marie") == "CAMPEÃO", "colocação do campeão")
	check(int(t.stats["marie"]["wins"]) == 3 and int(t.stats["marie"]["losses"]) == 0, "estatísticas do campeão 3-0")
	var total_w := 0
	var total_l := 0
	for id in POOL:
		total_w += int(t.stats[id]["wins"]); total_l += int(t.stats[id]["losses"])
	check(total_w == 7 and total_l == 7, "7 lutas no total")
	# eliminação do humano e simulação do resto
	var te = Tournament.create(POOL, ["dan"], 8, 1, 77)
	te.advance_cpu()
	var m2: Dictionary = te.next_human_match()
	var foe: String = String(m2["b"]) if m2["a"] == "dan" else String(m2["a"])
	te.report(m2, foe, [0, 2] if m2["a"] == "dan" else [2, 0])
	check(te.eliminated("dan") and not te.humans_alive(), "humano eliminado")
	check(te.placement("dan") == "ELIMINADO NAS QUARTAS DE FINAL", "colocação do eliminado: " + te.placement("dan"))
	te.next_round()
	te.sim_rest()
	check(te.finished() and te.champion != "" and te.champion != "dan", "resto simulado gera campeão")
	# simulação determinística de uma luta
	var a1 := Tournament.sim_match("trinity", "dan", 1, 5)
	var a2 := Tournament.sim_match("trinity", "dan", 1, 5)
	check(a1 == a2 and (a1["winner"] in ["trinity", "dan"]) and (max(a1["score"][0], a1["score"][1]) == 2), "sim_match determinística e decide 2 rounds")
	print("tournament_test: %d ok, %d falhas" % [ok, bad])
	quit(1 if bad > 0 else 0)
	return false
