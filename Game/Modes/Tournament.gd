extends RefCounted
## Torneio dos Reinos: lógica pura (sem cena). Chave de eliminação simples com 4 ou 8 lutadores.
## Participantes podem ser controlados por jogadores (`humans`) ou pela CPU. Lutas CPU x CPU são resolvidas por simulação
## real (FightSim + FighterAI, melhor de 3 rounds), determinística pela semente.
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const FighterAI = preload("res://Game/AI/FighterAI.gd")

const ROUND_NAMES := {2: "FINAL", 4: "SEMIFINAIS", 8: "QUARTAS DE FINAL", 16: "OITAVAS DE FINAL"}

var title := "TORNEIO DOS REINOS"
var size := 8
var level := 1
var seed := 1
var entrants: Array = []      ## ids na ordem da chave (posições 0..size-1)
var humans: Array = []        ## ids controlados por jogadores
var rounds: Array = []        ## rounds[r] = [ {a, b, winner, score:[ra, rb], played} ... ]
var round_idx := 0
var champion := ""
var stats := {}               ## id -> {wins, losses, rounds_won, rounds_lost, reached}


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = absi(s) + 17
	return r


## `pool`: ids disponíveis; `humans`: ids de jogadores (precisam estar na chave). Sorteio determinístico por `seed`.
static func create(pool: Array, humans_in: Array, size_in: int, level_in: int, seed_in: int) -> RefCounted:
	var t = load("res://Game/Modes/Tournament.gd").new()
	t.size = size_in if size_in in [4, 8, 16] else 8
	t.level = clampi(level_in, 0, 2)
	t.seed = seed_in
	var r := _rng(seed_in)
	var rest: Array = []
	for id in pool:
		if not (id in humans_in):
			rest.append(id)
	for i in range(rest.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp = rest[i]; rest[i] = rest[j]; rest[j] = tmp
	var field: Array = []
	for h in humans_in:
		if h in pool and not (h in field):
			field.append(h)
	for id in rest:
		if field.size() >= t.size:
			break
		field.append(id)
	t.size = mini(t.size, field.size())
	# a chave precisa ser potência de 2
	while t.size & (t.size - 1) != 0:
		t.size -= 1
	field = field.slice(0, t.size)
	t.humans = []
	for h in humans_in:
		if h in field:
			t.humans.append(h)
	# posições: humanos em metades opostas (só se encontram na final); o resto sorteado
	var hum: Array = t.humans.duplicate()
	var cpus: Array = []
	for id in field:
		if not (id in hum):
			cpus.append(id)
	for i in range(cpus.size() - 1, 0, -1):
		var j2 := r.randi_range(0, i)
		var tmp2 = cpus[i]; cpus[i] = cpus[j2]; cpus[j2] = tmp2
	var slots: Array = []
	slots.resize(t.size)
	slots.fill("")
	if hum.size() >= 1:
		slots[r.randi_range(0, t.size / 2 - 1)] = hum[0]
	if hum.size() >= 2:
		slots[t.size / 2 + r.randi_range(0, t.size / 2 - 1)] = hum[1]
	for h2 in range(2, hum.size()):
		for k in t.size:
			if slots[k] == "":
				slots[k] = hum[h2]
				break
	for k in t.size:
		if slots[k] == "":
			slots[k] = cpus.pop_back()
	t.entrants = slots
	for id in slots:
		t.stats[id] = {"wins": 0, "losses": 0, "rounds_won": 0, "rounds_lost": 0, "reached": 0}
	t._build_round(slots)
	return t


func _build_round(ids: Array) -> void:
	var ms: Array = []
	for i in range(0, ids.size(), 2):
		ms.append({"a": ids[i], "b": ids[i + 1], "winner": "", "score": [0, 0], "played": false})
	rounds.append(ms)


func round_name() -> String:
	return String(ROUND_NAMES.get(rounds[round_idx].size() * 2, "RODADA %d" % (round_idx + 1)))


func round_name_at(r: int) -> String:
	return String(ROUND_NAMES.get(size >> r, "RODADA %d" % (r + 1)))


func total_rounds() -> int:
	return int(round(log(float(size)) / log(2.0)))


func is_human(id: String) -> bool:
	return id in humans


func _is_cpu_match(m: Dictionary) -> bool:
	return not is_human(String(m["a"])) and not is_human(String(m["b"]))


## Melhor de 3 rounds por simulação real. Retorna {winner, score:[ra, rb]}.
static func sim_match(a: String, b: String, lvl: int, sd: int) -> Dictionary:
	var sc := [0, 0]
	var guard := 0
	while sc[0] < 2 and sc[1] < 2 and guard < 7:
		var sim = FightSim.new(CharacterDB.load_character(a), CharacterDB.load_character(b))
		sim.f[0].ult_seed = 7919 + sd + guard
		sim.f[1].ult_seed = 104729 + sd + guard
		var ais := [FighterAI.new(0, lvl, 100 + sd + guard), FighterAI.new(1, lvl, 100 + sd + guard)]
		var g := 0
		while sim.winner == -1 and g < 99 * 60 + 600:
			sim.tick([ais[0].decide(sim), ais[1].decide(sim)])
			g += 1
		if sim.winner == 0 or sim.winner == 1:
			sc[sim.winner] += 1
		guard += 1
	var w := 0 if sc[0] > sc[1] else (1 if sc[1] > sc[0] else 0)   # empates em série: favorece a posição de cima da chave
	return {"winner": a if w == 0 else b, "score": sc}


## Resolve todas as lutas CPU x CPU da rodada atual.
func advance_cpu() -> void:
	var ms: Array = rounds[round_idx]
	for i in ms.size():
		var m: Dictionary = ms[i]
		if m["played"] or not _is_cpu_match(m):
			continue
		var r := sim_match(String(m["a"]), String(m["b"]), level, seed * 31 + round_idx * 101 + i * 7)
		_record(m, String(r["winner"]), r["score"])


## Primeira luta pendente que envolve um jogador, ou {} se não houver.
func next_human_match() -> Dictionary:
	for m in rounds[round_idx]:
		if not m["played"] and not _is_cpu_match(m):
			return m
	return {}


func _record(m: Dictionary, winner: String, score: Array) -> void:
	m["winner"] = winner
	m["score"] = score
	m["played"] = true
	var a := String(m["a"])
	var b := String(m["b"])
	var loser := b if winner == a else a
	stats[winner]["wins"] += 1
	stats[loser]["losses"] += 1
	stats[a]["rounds_won"] += int(score[0]); stats[a]["rounds_lost"] += int(score[1])
	stats[b]["rounds_won"] += int(score[1]); stats[b]["rounds_lost"] += int(score[0])
	stats[winner]["reached"] = maxi(int(stats[winner]["reached"]), round_idx + 1)
	stats[loser]["reached"] = maxi(int(stats[loser]["reached"]), round_idx)


## Relata o resultado de uma luta jogada. `winner` = id do vencedor; `score` = rounds [a, b].
func report(m: Dictionary, winner: String, score: Array) -> void:
	_record(m, winner, score)


func round_complete() -> bool:
	for m in rounds[round_idx]:
		if not m["played"]:
			return false
	return true


## Fecha a rodada: monta a próxima ou proclama o campeão. Retorna "next" | "champion".
func next_round() -> String:
	if not round_complete():
		return "wait"
	var winners: Array = []
	for m in rounds[round_idx]:
		winners.append(m["winner"])
	if winners.size() == 1:
		champion = String(winners[0])
		stats[champion]["reached"] = total_rounds() + 1
		return "champion"
	round_idx += 1
	_build_round(winners)
	return "next"


func finished() -> bool:
	return champion != ""


## Jogador eliminado? (perdeu alguma luta já jogada)
func eliminated(id: String) -> bool:
	return int(stats.get(id, {}).get("losses", 0)) > 0


func humans_alive() -> bool:
	for h in humans:
		if not eliminated(h):
			return true
	return false


## Simula tudo que falta (usado quando os jogadores já foram eliminados).
func sim_rest() -> void:
	var guard := 0
	while not finished() and guard < 10:
		var ms: Array = rounds[round_idx]
		for i in ms.size():
			var m: Dictionary = ms[i]
			if not m["played"]:
				var r := sim_match(String(m["a"]), String(m["b"]), level, seed * 31 + round_idx * 101 + i * 7 + 3)
				_record(m, String(r["winner"]), r["score"])
		next_round()
		guard += 1


## Resumo de um participante para o histórico: até onde chegou.
func placement(id: String) -> String:
	if champion == id:
		return "CAMPEÃO"
	var r := int(stats.get(id, {}).get("reached", 0))
	var tr := total_rounds()
	if r >= tr - 1:
		return "VICE-CAMPEÃO"
	var nm := round_name_at(r)
	return ("ELIMINADO NAS " if (nm.begins_with("QUARTAS") or nm.begins_with("SEMI") or nm.begins_with("OITAVAS")) else "ELIMINADO NA ") + nm
