extends SceneTree
## Ecos de Verden: dados com proveniência, fases, marcos, pisos de vida, avanço por tempo, realidade alternativa, salvamento.
const EchoRun = preload("res://Game/Modes/EchoRun.gd")
const FightSim = preload("res://Game/Combat/FightSim.gd")
const FighterAI = preload("res://Game/AI/FighterAI.gd")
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
	if n == 4:
		_run()
	return false

func _sim():
	return FightSim.new(CharacterDB.load_character("marie"), CharacterDB.load_character("trinity"))

## Joga a luta como a cena: fases ocupadas avançam sem sim; fight roda o sim com as IAs (ou passivo).
func _play(r, passive: bool, max_frames := 9000) -> Dictionary:
	var sim = _sim()
	var ais := [FighterAI.new(0, 1, 11), FighterAI.new(1, 1, 12)]
	var log: Array = []
	var f := 0
	var guard := 0
	while guard < 40000 and r.phase != "ending" and f < max_frames:
		guard += 1
		if r.busy():
			var ev: String = r.step_busy(false)
			if ev != "":
				log.append(ev)
			if r.phase == "finale":
				r.finish()
			continue
		var ins := [{}, {}]
		if not passive:
			ins = [ais[0].decide(sim), ais[1].decide(sim)]
		else:
			ins = [{}, {}]
		sim.f[1].dmg_out_mult = r.dmg_mult("trinity") if r.fi.has("trinity") else 1.0
		sim.tick(ins)
		f += 1
		var ev2: String = r.after_tick(sim)
		if ev2 != "":
			log.append(ev2)
		if ev2 == "end_alt":
			r.finish()
	return {"log": log, "sim": sim, "frames": f}

func _run() -> void:
	var d := EchoRun.load_data()
	check(d.has("echoes") and d["echoes"].size() >= 1, "Echoes.json carrega")
	var e := EchoRun.find("camara_areia", d)
	check(not e.is_empty(), "find camara_areia")
	check(e["fighters"] == ["marie", "trinity"], "personagens")
	for k in ["title", "source", "arena", "place", "context", "intro_dialogue", "conditions", "beats", "objectives", "ending"]:
		check(e.has(k), "campo " + k)
	# toda entrada textual tem proveniência C/A/P
	var all_ok := true
	for k in ["context", "conditions"]:
		for x in e[k]:
			if String(x.get("tag", "")) not in ["C", "A", "P"]: all_ok = false
	for x in e["intro_dialogue"]:
		if String(x.get("tag", "")) not in ["C", "A", "P"]: all_ok = false
	check(all_ok, "toda entrada tem tag C/A/P")
	check(Arenas_has("camara_areia"), "arena existe em Arenas.json")
	# diálogos canônicos: nada de fala marcada A em intro
	var canon_lines := 0
	for x in e["intro_dialogue"]:
		if x["tag"] == "C": canon_lines += 1
	check(canon_lines == e["intro_dialogue"].size(), "intro_dialogue 100% canônico")

	# --- histórico, IAs lutando: ordem dos beats, final, resultado imutável
	var r = EchoRun.create("camara_areia", ["marie", "trinity"])
	var res := _play(r, false)
	check(r.phase == "ending", "histórico chega ao fim")
	var lg: Array = res["log"]
	check("talk_start" in lg and "fight_start" in lg, "title→talk→fight")
	check("beat:sword" in lg and "beat:pin" in lg, "beats sword e pin ocorrem")
	check(lg.find("beat:sword") < lg.find("beat:pin"), "ordem sword < pin")
	check("beat_end:pin" in lg, "pin termina")
	var sim = res["sim"]
	check(sim.f[0].hp >= int(0.1 * sim.f[0].max_hp) and sim.f[1].hp >= int(0.06 * sim.f[1].max_hp), "pisos de vida respeitados")
	check(sim.winner == -1, "ninguém é derrotado no histórico")
	check(r.dmg_mult("trinity") == 0.7 and r.dmg_mult("marie") == 1.0, "dano -30% de Trinity após a espada")
	check(r.sword_broken(), "espada partida")
	var c: Dictionary = r.ending_card()
	check(c["title"] == "O ECO SE CUMPRE", "ending canon")

	# --- passivo: ninguém ataca → o Eco avança por tempo (recompõe)
	var r2 = EchoRun.create("camara_areia", ["marie", "trinity"])
	var res2 := _play(r2, true)
	check("beat:sword" in res2["log"], "tempo força sword")
	check(r2.recomposed, "recomposed marcado ao forçar")
	check(r2.ending_card().has("note"), "cartão com nota de recomposição")

	# --- objetivos
	var o: Dictionary = r.objectives_for("marie")
	check(o["marcos"].size() == 3 and o["feitos"].size() == 2, "objetivos Marie")
	check(o["marcos"][0]["done"] and o["marcos"][1]["done"], "marcos sword/pin concluídos")
	var ot: Dictionary = r.objectives_for("trinity")
	check(ot["feitos"].size() == 2, "objetivos Trinity")

	# --- realidade alternativa: sem pisos, termina em K.O.
	var ra = EchoRun.create("camara_areia", ["marie", "trinity"], true)
	var resa := _play(ra, false, 20000)
	check("end_alt" in resa["log"], "alt termina por K.O.")
	check("beat:pin" not in resa["log"], "alt não força o pin")
	var ca: Dictionary = ra.ending_card()
	check(ca["tag"] == "P", "alt marcada como pendente (P)")
	check(ra.winner_id() in ["marie", "trinity"], "alt tem vencedor")

	# --- salvamento
	var path := "user://echo_test_save.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	r.save_result(path)
	ra.save_result(path)
	var sv := EchoRun.load_save(path)
	check(sv.has("camara_areia") and sv["camara_areia"]["canon_done"] and sv["camara_areia"]["alt_done"], "save canon+alt")
	check(int(sv["camara_areia"]["plays"]) == 2, "plays=2")
	check(int(sv["camara_areia"]["sides"]["marie"]["marcos"]) >= 2, "marcos salvos")
	DirAccess.remove_absolute(path)
	print("echo_test: ", ok, " ok, ", bad, " falhas")
	quit(1 if bad > 0 else 0)

func Arenas_has(id: String) -> bool:
	for a in JSON.parse_string(FileAccess.get_file_as_string("res://Game/Data/Arenas.json"))["arenas"]:
		if a["id"] == id: return true
	return false
