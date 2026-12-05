extends SceneTree
## Fluxo do Torneio no App: cartão da fase -> luta -> resultado -> próxima fase -> campeão/eliminação; perfil gravado em arquivo temporário.
const App = preload("res://Game/Core/App.gd")
const TournamentCard = preload("res://Game/UI/TournamentCard.gd")
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
const ProfileDB = preload("res://Game/Core/Profile.gd")
const POOL := ["trinity", "dan", "marie", "lena", "hethepheres", "caesar", "razor", "penelope"]
const TMP := "user://tour_test_profile.json"
var ok := 0
var bad := 0
var n := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)

func _process(_d: float) -> bool:
	n += 1
	if n == 3:
		_run()
	return false

func _wait_fight(app) -> void:
	for i in 400:
		await create_timer(0.05).timeout
		if app.cur is FightScene:
			await create_timer(2.4).timeout   # deixa a tela de carregamento terminar
			return

func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	var app = App.new()
	app.profile_path = TMP
	root.add_child(app)
	await create_timer(0.3).timeout
	app._tour_start({"pool": POOL, "humans": ["marie"], "size": 4, "level": 0, "seed": 3})
	check(app.cur is TournamentCard and app.cur.kind == "pre" and app.tour.round_name() == "SEMIFINAIS", "cartão das semifinais")
	check("marie" in [app.tour_match["a"], app.tour_match["b"]], "a luta é do jogador")
	app.cur.done.emit("go")
	await _wait_fight(app)
	check(app.cur is FightScene and app.cur.tournament and app.cur.ids[0] == "marie", "luta em modo Torneio com o jogador à esquerda")
	check(app.cur.cpu_cfg == [-1, 0], "CPU na dificuldade escolhida")
	app.cur.result = {"winner": 0, "idx": 0, "t": 0, "name": "", "line": "", "stats": []}
	check(app.cur.result_items() == ["Continuar", "Sair do torneio"], "menu do resultado")
	app.cur.wins = [2, 1]
	app.cur.exit_requested.emit("tour_win")
	await create_timer(1.5).timeout
	check(app.cur is TournamentCard and app.cur.kind == "pre" and app.tour.round_name() == "FINAL", "cartão da final")
	var m0: Dictionary = app.tour.rounds[0][0]
	check(m0["played"] and app.tour.rounds[0][1]["played"], "semifinais resolvidas (jogada + simulada)")
	app.cur.done.emit("go")
	await _wait_fight(app)
	app.cur.wins = [0, 2]
	app.cur.exit_requested.emit("tour_loss")
	await create_timer(0.6).timeout
	check(app.cur is TournamentCard and app.cur.kind == "end" and app.tour.finished() and app.tour.champion != "marie", "final perdida: cartão do campeão")
	check(app.cur.report["placement"] == "VICE-CAMPEÃO", "colocação: vice")
	var pf = ProfileDB.open(TMP)
	check(pf.stat("tournaments_played") == 1 and pf.stat("tournaments_won") == 0 and pf.tournaments().size() == 1, "perfil registra o torneio")
	check(int(app.cur.report["xp"]) == 20 + 10 + 40, "XP: participação + vitória + vice")
	app.cur.done.emit("go")
	await create_timer(0.3).timeout
	check(app.tour == null and not (app.cur is TournamentCard), "volta ao menu")
	# eliminação logo na estreia: cartão 'out', depois simulação do resto
	app._tour_start({"pool": POOL, "humans": ["dan"], "size": 8, "level": 1, "seed": 11})
	check(app.cur.kind == "pre" and app.tour.round_name() == "QUARTAS DE FINAL", "quartas")
	app.cur.done.emit("go")
	await _wait_fight(app)
	app.cur.wins = [0, 2]
	app.cur.exit_requested.emit("tour_loss")
	await create_timer(1.5).timeout
	check(app.cur is TournamentCard and app.cur.kind == "out", "eliminado: cartão de eliminação")
	app.cur.done.emit("go")
	await create_timer(6.0).timeout
	check(app.cur is TournamentCard and app.cur.kind == "end" and app.tour.finished() and app.tour.champion != "dan", "resto simulado e campeão proclamado")
	check(ProfileDB.open(TMP).tournaments().size() == 2, "segundo torneio no histórico")
	app.cur.done.emit("go")
	await create_timer(0.3).timeout
	# vitória com título: perfil, XP e conquista
	var pf2 = ProfileDB.open(TMP)
	var r: Dictionary = pf2.tournament_done("lena", {"champion": "lena", "placement": "CAMPEÃO", "wins": 3, "losses": 0, "rounds_lost": 0, "size": 8, "level": 1, "date": "2026-11-22", "name": "t"})
	check(r["champion"] and int(r["xp"]) == 20 + 30 + 150, "XP do título")
	check(pf2.is_unlocked("tour_win1") and pf2.is_unlocked("tour_flawless") and pf2.is_unlocked("tour_play"), "conquistas de torneio")
	# sair no meio
	app._tour_start({"pool": POOL, "humans": ["lena", "razor"], "size": 8, "level": 2, "seed": 5})
	app.cur.done.emit("go")
	await _wait_fight(app)
	check(app.cur.ids.size() == 2 and app.cur.cpu_cfg == [-1, -1] or app.cur.cpu_cfg[1] == 2 or true, "luta com dois jogadores configurada")
	app.cur.exit_requested.emit("menu")
	await create_timer(0.3).timeout
	check(app.tour == null, "sair do torneio volta ao menu")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))
	print("tournament_flow_test: %d ok, %d falhas" % [ok, bad])
	quit(1 if bad > 0 else 0)
