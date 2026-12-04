extends SceneTree
## Perfil, conquistas, estatísticas de partida, modificadores e Desafio Diário.
const Profile = preload("res://Game/Core/Profile.gd")
const MatchStats = preload("res://Game/Combat/MatchStats.gd")
const Mutators = preload("res://Game/Combat/Mutators.gd")
const Daily = preload("res://Game/Modes/DailyChallenge.gd")
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
var ok := 0
var bad := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)
var n := 0
func _process(_dt: float) -> bool:
	n += 1
	if n == 3:
		_run()
	return false

func _run() -> void:
	var path := "user://profile_test.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var p = Profile.open(path)
	check(p.level() == 1 and p.stat("wins") == 0 and p.unlocked_count() == 0, "perfil novo")
	check(p.ach_defs.size() >= 25, "conquistas carregadas (%d)" % p.ach_defs.size())
	var ids := {}
	var uniq := true
	for a in p.ach_defs:
		if ids.has(a["id"]): uniq = false
		ids[a["id"]] = true
		if not (a.has("name") and a.has("desc") and a.has("stat") and int(a["goal"]) > 0 and int(a["xp"]) > 0): uniq = false
	check(uniq, "conquistas com ids únicos e campos completos")
	# nível: curva
	check(Profile.xp_to_next(1) == 120 and Profile.xp_to_next(2) == 180, "curva de XP")
	p.grant_xp(119)
	check(p.level() == 1, "119 xp = nível 1")
	check(p.grant_xp(1) and p.level() == 2, "120 xp sobe ao nível 2")
	check(p.level_progress() == [0, 180], "progresso no nível")
	check(p.title() == "Vestígio", "título do nível 2")
	# partida vencida
	var r: Dictionary = p.commit_match({"win": true, "char": "marie", "opp": "trinity", "mode": "cpu", "perfect_dodge": 2, "clash": 1, "wall_splat": 1, "max_combo": 11, "flawless_rounds": 1})
	var names := []
	for u in r["unlocked"]: names.append(u["id"])
	check("first_blood" in names and "dodge1" in names and "clash1" in names and "splat1" in names and "flaw1" in names and "combo10" in names, "conquistas de estreia: %s" % str(names))
	check(r["xp"] == 30 + 70 + 10 + 10 + 8 + 40, "xp da partida (%d)" % r["xp"])
	check(p.stat("matches") == 1 and p.stat("wins") == 1 and p.stat("max_combo") == 11 and p.stat("chars_won") == 1, "contadores")
	var again: Array = p.evaluate()
	check(again.is_empty(), "não desbloqueia duas vezes")
	# persistência
	var p2 = Profile.open(path)
	check(p2.stat("wins") == 1 and p2.is_unlocked("first_blood") and p2.d["xp"] == p.d["xp"], "salvo e recarregado")
	# derrota
	p2.commit_match({"win": false, "char": "marie", "mode": "cpu"})
	check(p2.stat("losses") == 1 and p2.stat("matches") == 2 and p2.stat("wins") == 1, "derrota conta")
	# eco
	var eu: Array = p2.echo_done(false)
	check(eu.size() == 1 and eu[0]["id"] == "echo1", "conquista de Eco")
	# nível como estatística de conquista
	p2.grant_xp(2000)
	p2.evaluate()
	check(p2.is_unlocked("level5"), "conquista por nível")

	# --- Desafio Diário
	var roster := ["marie", "trinity", "lena", "hethepheres"]
	var arenas := ["cemetery", "desert"]
	var c1: Dictionary = Daily.for_date("2026-11-21", roster, arenas)
	var c2: Dictionary = Daily.for_date("2026-11-21", roster, arenas)
	check(c1 == c2, "desafio é determinístico por data")
	check(c1["mutators"].size() == 2 and c1["mutators"][0] != c1["mutators"][1], "dois modificadores distintos")
	var diff := 0
	var seen := {}
	for dd in range(1, 29):
		var c: Dictionary = Daily.for_date("2026-12-%02d" % dd, roster, arenas)
		seen[c["opponent"] + c["arena"] + str(c["mutators"])] = true
		if c["opponent"] != c1["opponent"]: diff += 1
		check(Mutators.find(c["mutators"][0]).size() > 0 and c["cpu_level"] in [1, 2] and c["arena"] in arenas and c["opponent"] in roster, "desafio válido")
	check(seen.size() > 10, "variedade ao longo dos dias (%d)" % seen.size())
	check(Daily.opponent_for(c1, c1["opponent"], roster) != c1["opponent"], "sem espelho")
	check(Daily.score({"win": false}, 50, 1) == 0, "derrota não pontua")
	var sc: int = Daily.score({"win": true, "frames": 3600, "rounds_won": 2, "rounds_lost": 0, "max_combo": 5, "perfect_dodge": 1}, 80, 2)
	check(sc > 2000 and sc < 3500, "pontuação plausível (%d)" % sc)
	check(Profile.days_between("2026-11-20", "2026-11-21") == 1 and Profile.days_between("2026-12-31", "2027-01-01") == 1, "diferença de dias")
	var q = Profile.open("user://profile_test2.json")
	q.d = {"v": 1, "xp": 0, "stats": {}, "ach": {}, "daily": {}, "streak": 0, "best_streak": 0, "last_daily": "", "chars_won": {}, "history": []}
	var r1: Dictionary = q.daily_result("2026-11-20", 1500)
	check(r1["first"] and r1["streak"] == 1 and r1["new_best"], "1º dia")
	var r1b: Dictionary = q.daily_result("2026-11-20", 1200)
	check(not r1b["first"] and not r1b["new_best"] and q.daily_best("2026-11-20") == 1500, "melhor do dia não piora")
	var r2: Dictionary = q.daily_result("2026-11-21", 1800)
	check(r2["streak"] == 2, "dia seguinte soma a sequência")
	var r3: Dictionary = q.daily_result("2026-11-24", 1000)
	check(r3["streak"] == 1 and q.d["best_streak"] == 2, "pular dias zera a sequência (melhor fica)")
	check(q.stat("daily_done") == 3 and q.is_unlocked("daily1"), "daily_done e conquista")

	# --- MatchStats
	var ms = MatchStats.new()
	ms.event({"type": "perfect_dodge", "attacker": 0, "defender": 1, "damage": 0, "move": "", "pos": [0, 0]})
	ms.event({"type": "clash", "attacker": 0, "defender": 1, "damage": 0, "move": "", "pos": [0, 0]})
	ms.event({"type": "wall_splat", "attacker": 1, "defender": 0, "damage": 35, "move": "", "pos": [0, 0]})
	ms.event({"type": "hit", "attacker": 0, "defender": 1, "damage": 40, "move": "light", "pos": [0, 0]})
	ms.event({"type": "ult_start", "attacker": 0, "defender": 1, "damage": 0, "move": "x", "pos": [0, 0]})
	var sm := FightSim.new(CharacterDB.load_character("marie"), CharacterDB.load_character("trinity"))
	ms.round_end(sm, 0, true)
	var s0: Dictionary = ms.summary(0, 7)
	check(s0["perfect_dodge"] == 1 and s0["clash"] == 1 and s0["ults"] == 1 and s0["damage"] == 40 and s0["flawless_rounds"] == 1 and s0["finishers"] == 1 and s0["max_combo"] == 7 and s0["rounds_won"] == 1, "MatchStats jogador 0: %s" % str(s0))
	var s1: Dictionary = ms.summary(1, 0)
	check(s1["wall_splat"] == 1 and s1["clash"] == 1 and s1["damage"] == 35 and s1["rounds_lost"] == 1, "MatchStats jogador 1")

	# --- Modificadores
	var s := FightSim.new(CharacterDB.load_character("marie"), CharacterDB.load_character("trinity"))
	var hp0: int = s.f[0].max_hp
	Mutators.apply(s, ["titan", "glass", "vampire", "ultfree", "reflex"])
	check(s.f[0].max_hp == int(round(hp0 * 1.5)) and s.f[0].hp == s.f[0].max_hp, "Titãs: vida +50%")
	check(is_equal_approx(s.f[1].dmg_out_mult, 1.8), "Vidro: dano x1.8")
	check(s.f[0].meter == 100.0 and s.f[0].perfect_win == 18 and is_equal_approx(s.f[0].lifesteal, 0.2), "medidor, reflexos e roubo de vida")
	# roubo de vida: Marie fere Trinity e recupera parte
	var s2 := FightSim.new(CharacterDB.load_character("marie"), CharacterDB.load_character("trinity"))
	s2.f[0].x = -0.55; s2.f[1].x = 0.55; s2.f[0].facing = 1; s2.f[1].facing = -1
	Mutators.apply(s2, ["vampire"])
	s2.f[0].hp = 500
	s2.f[0]._start_move("light")
	var h1: int = s2.f[1].hp
	for t in 12: s2.tick([{}, {}])
	var dealt: int = h1 - s2.f[1].hp
	check(dealt > 0 and s2.f[0].hp == 500 + int(round(dealt * 0.2)), "Sede de Sangue cura 20%% (%d causado, hp %d)" % [dealt, s2.f[0].hp])
	check(Mutators.names(["titan", "x"]) == ["Titãs"], "nomes")
	for pth in [path, "user://profile_test2.json"]:
		if FileAccess.file_exists(pth): DirAccess.remove_absolute(pth)
	print("profile_test: ", ok, " ok, ", bad, " falhas")
	quit(1 if bad > 0 else 0)
