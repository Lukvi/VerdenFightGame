extends RefCounted
## Perfil local do jogador (user://profile.json): XP e nível, contadores de estatística, conquistas e Desafio Diário. Sem rede, sem microtransações.
const PATH := "user://profile.json"
const ACH_PATH := "res://Game/Data/Achievements.json"
const TITLES := ["Vestígio", "Andarilho", "Sentinela", "Duelista", "Guardião", "Veterano de Verden", "Lenda Viva"]   # [O] títulos de nível, originais
var path := PATH
var d := {"v": 1, "xp": 0, "stats": {}, "ach": {}, "daily": {}, "streak": 0, "best_streak": 0, "last_daily": "", "chars_won": {}, "history": []}
var ach_defs: Array = []


static func open(p := PATH) -> RefCounted:
	var r = load("res://Game/Core/Profile.gd").new()
	r.path = p
	r.load_file()
	return r


func _init() -> void:
	var f := FileAccess.open(ACH_PATH, FileAccess.READ)
	if f != null:
		var j = JSON.parse_string(f.get_as_text())
		if j is Dictionary:
			ach_defs = j.get("achievements", [])


func load_file() -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var j = JSON.parse_string(f.get_as_text())
	if j is Dictionary:
		for k in j:
			d[k] = j[k]


func save() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d, " "))


# ---------------------------------------------------------------- nível
## XP necessário para ir do nível L para L+1.
static func xp_to_next(level: int) -> int:
	return 120 + 60 * (level - 1)


func level() -> int:
	var xp := int(d["xp"])
	var lv := 1
	while xp >= xp_to_next(lv):
		xp -= xp_to_next(lv)
		lv += 1
	return lv


## [xp dentro do nível, xp necessário]
func level_progress() -> Array:
	var xp := int(d["xp"])
	var lv := 1
	while xp >= xp_to_next(lv):
		xp -= xp_to_next(lv)
		lv += 1
	return [xp, xp_to_next(lv)]


func title() -> String:
	return String(TITLES[mini(level() / 5, TITLES.size() - 1)])


func grant_xp(n: int) -> bool:
	var before := level()
	d["xp"] = int(d["xp"]) + maxi(0, n)
	return level() > before


# ---------------------------------------------------------------- estatísticas
func stat(k: String) -> int:
	if k == "level":
		return level()
	if k == "chars_won":
		return (d["chars_won"] as Dictionary).size()
	return int((d["stats"] as Dictionary).get(k, 0))


func add(k: String, n := 1) -> void:
	d["stats"][k] = int(d["stats"].get(k, 0)) + n


func set_max(k: String, v: int) -> void:
	d["stats"][k] = maxi(int(d["stats"].get(k, 0)), v)


# ---------------------------------------------------------------- conquistas
func is_unlocked(id: String) -> bool:
	return (d["ach"] as Dictionary).has(id)


## Desbloqueia o que já bateu a meta; retorna as novas conquistas (com XP já concedido).
func evaluate() -> Array:
	var out: Array = []
	var again := true
	while again:                    # XP de conquista pode subir o nível e liberar outra
		again = false
		for a in ach_defs:
			if not is_unlocked(String(a["id"])) and stat(String(a["stat"])) >= int(a["goal"]):
				d["ach"][String(a["id"])] = Time.get_unix_time_from_system()
				grant_xp(int(a["xp"]))
				out.append(a)
				again = true
	return out


func progress_of(a: Dictionary) -> Array:
	return [mini(stat(String(a["stat"])), int(a["goal"])), int(a["goal"])]


func unlocked_count() -> int:
	return (d["ach"] as Dictionary).size()


# ---------------------------------------------------------------- partida
## summary: {win, mode, char, mutated, wins_rounds, perfect_dodge, clash, ult_clash, wall_splat, ults, finishers, flawless_rounds, comebacks, max_combo, damage}
## Retorna {xp, level_up, unlocked:Array}.
func commit_match(s: Dictionary) -> Dictionary:
	var lv0 := level()
	var win: bool = bool(s.get("win", false))
	add("matches")
	add("wins" if win else "losses")
	for k in ["perfect_dodge", "clash", "ult_clash", "wall_splat", "ults", "finishers", "flawless_rounds", "comebacks", "damage"]:
		if int(s.get(k, 0)) > 0:
			add(k, int(s[k]))
	set_max("max_combo", int(s.get("max_combo", 0)))
	var cid := String(s.get("char", ""))
	if win and cid != "":
		d["chars_won"][cid] = int(d["chars_won"].get(cid, 0)) + 1
	if win and bool(s.get("mutated", false)):
		add("mut_wins")
	var xp := 30 + (70 if win else 0) + 5 * int(s.get("perfect_dodge", 0)) + 10 * int(s.get("clash", 0)) + 8 * int(s.get("wall_splat", 0)) \
		+ 40 * int(s.get("flawless_rounds", 0)) + 50 * int(s.get("comebacks", 0)) + (60 if bool(s.get("mutated", false)) and win else 0)
	xp = mini(xp, 600)
	var up := grant_xp(xp)
	var hist: Array = d["history"]
	hist.push_front({"t": int(Time.get_unix_time_from_system()), "char": cid, "opp": String(s.get("opp", "")), "win": win, "mode": String(s.get("mode", "")), "score": int(s.get("score", 0))})
	if hist.size() > 30:
		hist.resize(30)
	var un := evaluate()
	save()
	return {"xp": xp, "level_up": up or level() > lv0, "level": level(), "unlocked": un}


## Registra um Eco concluído (modo história) para as conquistas.
func echo_done(alt: bool) -> Array:
	add("echo_alt_done" if alt else "echo_canon_done")
	var un := evaluate()
	save()
	return un


# ---------------------------------------------------------------- Torneio dos Reinos
## Registra um torneio concluído do ponto de vista do jogador `hero`. `sum`: {name, size, level, champion, placement,
## wins, losses, rounds_lost, date}. Devolve conquistas novas. Mantém os últimos 20 torneios (salão dos campeões).
func tournament_done(hero: String, sum: Dictionary) -> Dictionary:
	var champ: bool = String(sum.get("champion", "")) == hero
	add("tournaments_played")
	var xp := 20 + 10 * int(sum.get("wins", 0))
	if champ:
		add("tournaments_won")
		xp += 150
		if int(sum.get("rounds_lost", 0)) == 0:
			add("tournaments_flawless")
	elif String(sum.get("placement", "")) == "VICE-CAMPEÃO":
		xp += 40
	var lv0 := level()
	grant_xp(xp)
	var list: Array = d.get("tournaments", [])
	var row := sum.duplicate()
	row["hero"] = hero
	list.append(row)
	while list.size() > 20:
		list.remove_at(0)
	d["tournaments"] = list
	var un := evaluate()
	save()
	return {"xp": xp, "level_up": level() > lv0, "unlocked": un, "champion": champ}


func tournaments() -> Array:
	return d.get("tournaments", [])


# ---------------------------------------------------------------- Desafio Diário
static func days_between(a: String, b: String) -> int:
	var ua := Time.get_unix_time_from_datetime_string(a + "T00:00:00")
	var ub := Time.get_unix_time_from_datetime_string(b + "T00:00:00")
	return int(round(float(ub - ua) / 86400.0))


func daily_best(date: String) -> int:
	return int((d["daily"] as Dictionary).get(date, 0))


## Registra a pontuação do dia (só melhora); atualiza a sequência de dias seguidos. Retorna {new_best, streak, unlocked}.
func daily_result(date: String, score: int) -> Dictionary:
	var first: bool = not (d["daily"] as Dictionary).has(date)
	var prev := daily_best(date)
	var nb: bool = score > prev
	if nb:
		d["daily"][date] = score
	if first:
		add("daily_done")
		var last := String(d["last_daily"])
		if last != "" and days_between(last, date) == 1:
			d["streak"] = int(d["streak"]) + 1
		elif last != date:
			d["streak"] = 1
		d["last_daily"] = date
		d["best_streak"] = maxi(int(d["best_streak"]), int(d["streak"]))
		grant_xp(100)
	var un := evaluate()
	save()
	return {"new_best": nb, "first": first, "streak": int(d["streak"]), "unlocked": un}
