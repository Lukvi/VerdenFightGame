extends RefCounted
## Desafio Diário: a data decide, de forma determinística (igual para qualquer jogador no mesmo dia), o adversário, a arena, a dificuldade
## da IA e dois modificadores. Pontuação local; a sequência de dias seguidos fica no perfil.
const Mutators = preload("res://Game/Combat/Mutators.gd")


static func today() -> String:
	var t := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [t["year"], t["month"], t["day"]]


static func _hash(s: String) -> int:
	var h := 2166136261
	for i in s.length():
		h = ((h ^ s.unicode_at(i)) * 16777619) & 0xFFFFFFFF
	return h


## roster: ids dos lutadores; arenas: ids das arenas jogáveis.
static func for_date(date: String, roster: Array, arenas: Array) -> Dictionary:
	var h := _hash("verden|" + date)
	var muts: Array = Mutators.all()
	var m1 := int(h % muts.size())
	var m2 := int((h / 7) % (muts.size() - 1))
	if m2 >= m1:
		m2 += 1
	return {
		"date": date,
		"opponent": String(roster[(h / 3) % roster.size()]),
		"arena": String(arenas[(h / 11) % arenas.size()]),
		"cpu_level": 1 + int((h / 13) % 2),
		"mutators": [String(muts[m1]["id"]), String(muts[m2]["id"])],
	}


## Se o jogador escolheu o mesmo lutador do adversário do dia, o adversário passa para o próximo da lista (sem espelho).
static func opponent_for(ch: Dictionary, player: String, roster: Array) -> String:
	var o := String(ch["opponent"])
	if o != player:
		return o
	return String(roster[(roster.find(o) + 1) % roster.size()])


## Pontuação: só quem vence pontua.
static func score(s: Dictionary, hp_left_pct: int, cpu_level: int) -> int:
	if not bool(s.get("win", false)):
		return 0
	var secs := int(s.get("frames", 0)) / 60
	return 1000 + 300 * cpu_level + 6 * hp_left_pct + 150 * (int(s.get("rounds_won", 0)) - int(s.get("rounds_lost", 0))) \
		+ 20 * int(s.get("max_combo", 0)) + 30 * int(s.get("perfect_dodge", 0)) + 25 * int(s.get("wall_splat", 0)) + maxi(0, 400 - secs * 2)
