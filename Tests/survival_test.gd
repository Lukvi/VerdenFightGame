extends SceneTree
## Sobrevivência: lógica pura (SurvivalRun) + fluxo no App (cartão -> luta com vida carregada -> vitória -> próxima -> derrota -> recorde).
const App = preload("res://Game/Core/App.gd")
const SurvivalRun = preload("res://Game/Modes/SurvivalRun.gd")
const SurvivalCard = preload("res://Game/UI/SurvivalCard.gd")
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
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
			return

func _logic() -> void:
	var ids := ["caesar", "dan", "hethepheres", "lena", "marie", "penelope", "razor", "trinity"]
	var s = SurvivalRun.create("dan", ids, ["a", "b", "c"], 5)
	check(s.opponent() != "dan" and s.opponent() != "", "adversário válido")
	check(s.ai_level() == 0 and s.carry == 1.0, "começa fácil e com vida cheia")
	var seen := {}
	var prev: String = s.opponent()
	for i in 20:
		seen[s.opponent()] = true
		check(s.opponent() != "dan", "nunca o próprio jogador")
		var r: String = s.report(true, 0.1)
		check(r == "next", "vitória segue")
		check(s.opponent() != prev, "não repete adversário em seguida")
		prev = s.opponent()
	check(seen.size() == 7, "todos os 7 adversários aparecem")
	check(s.wins == 20 and s.ai_level() == 2, "nível sobe até difícil")
	s.carry = 0.0
	s.report(true, 0.1)
	check(is_equal_approx(s.carry, 0.45), "carry mínimo 45%% (%f)" % s.carry)
	s.report(true, 0.5)
	check(is_equal_approx(s.carry, 0.8), "recupera 30%%")
	s.report(true, 0.9)
	check(is_equal_approx(s.carry, 1.0), "carry limitado a 100%")
	check(s.report(false, 0.0) == "over" and s.over, "derrota encerra")

func _run() -> void:
	_logic()
	var app = App.new()
	app.profile_path = "user://survival_test_profile.json"
	if FileAccess.file_exists(app.profile_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(app.profile_path))
	root.add_child(app)
	await create_timer(0.3).timeout
	app._surv_start("trinity")
	check(app.cur is SurvivalCard and app.surv.wins == 0, "cartão da luta 1")
	app.cur.done.emit("go")
	await _wait_fight(app)
	check(app.cur is FightScene and app.cur.survival and not app.cur.tower, "luta em modo Sobrevivência")
	check(app.cur.sim.f[0].hp == app.cur.sim.f[0].max_hp, "vida cheia na primeira")
	app.cur.result = {"winner": 1, "idx": 0, "t": 0}
	check(app.cur.result_items() == ["Ver resultado", "Desistir"], "menu de derrota")
	app.cur.result = {"winner": 0, "idx": 0, "t": 0}
	check(app.cur.result_items() == ["Continuar", "Desistir"], "menu de vitória")
	# vitória com 20% de vida -> próxima começa com 50%
	var f0 = app.cur.sim.f[0]
	f0.hp = int(f0.max_hp * 0.2)
	app.cur.exit_requested.emit("surv_win")
	await create_timer(0.3).timeout
	check(app.cur is SurvivalCard and app.surv.wins == 1, "cartão da luta 2")
	check(absf(app.surv.carry - 0.5) < 0.02, "carry 50%% (%f)" % app.surv.carry)
	app.cur.done.emit("go")
	await _wait_fight(app)
	var h: float = float(app.cur.sim.f[0].hp) / float(app.cur.sim.f[0].max_hp)
	check(absf(h - 0.5) < 0.02, "vida carregada aplicada (%f)" % h)
	check(app.cur.sim.f[1].hp == app.cur.sim.f[1].max_hp, "CPU com vida cheia")
	# derrota -> fim, recorde 1
	app.cur.exit_requested.emit("surv_loss")
	await create_timer(0.3).timeout
	check(app.cur is SurvivalCard and app.cur.kind == "ending" and app.cur.new_best, "fim com novo recorde")
	check(app.surv.over, "corrida encerrada")
	check(ProfileDB().stat("survival_best") == 1, "recorde salvo")
	app.cur.done.emit("menu")
	await create_timer(0.3).timeout
	check(app.surv == null and not (app.cur is SurvivalCard), "volta ao menu")
	# desistir no meio
	app._surv_start("dan")
	app.cur.done.emit("go")
	await _wait_fight(app)
	app.cur.exit_requested.emit("menu")
	await create_timer(0.3).timeout
	check(app.surv == null, "sair limpa a corrida")
	print("survival_test: ok=%d bad=%d" % [ok, bad])
	quit(1 if bad > 0 else 0)

func ProfileDB():
	return load("res://Game/Core/Profile.gd").open("user://survival_test_profile.json")
