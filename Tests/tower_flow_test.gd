extends SceneTree
## Fluxo completo da Torre no App: cartão -> luta -> vitória -> cartão ... -> final; derrota repete; sair volta ao menu.
const App = preload("res://Game/Core/App.gd")
const TowerCard = preload("res://Game/UI/TowerCard.gd")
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

func _run() -> void:
	var app = App.new()
	root.add_child(app)
	await create_timer(0.3).timeout
	app._tower_start("trinity")
	check(app.cur is TowerCard and app.tower.step == 0, "cartão da luta 1")
	app.cur.done.emit("go")
	await _wait_fight(app)
	check(app.cur is FightScene and app.cur.tower, "luta em modo Torre")
	check(app.cur.ids == ["trinity", app.tower.opponent()], "lutadores certos")
	check(app.cur.cpu_cfg == [-1, 0], "CPU fácil na primeira luta")
	app.cur.result = {"winner": 1, "idx": 0, "t": 0}
	check(app.cur.result_items() == ["Tentar novamente", "Sair da torre"], "menu de derrota")
	app.cur.result = {"winner": 0, "idx": 0, "t": 0}
	check(app.cur.result_items() == ["Continuar", "Sair da torre"], "menu de vitória")
	# derrota: repete a mesma luta
	app.cur.exit_requested.emit("tower_retry")
	await _wait_fight(app)
	check(app.tower.step == 0 and app.tower.continues == 1 and app.cur is FightScene, "derrota repete a luta 1")
	# 7 vitórias
	for i in 7:
		app.cur.exit_requested.emit("tower_win")
		await create_timer(0.2).timeout
		if i < 6:
			check(app.cur is TowerCard and app.tower.step == i + 1, "cartão da luta %d" % (i + 2))
			app.cur.done.emit("go")
			await _wait_fight(app)
	check(app.cur is TowerCard and app.cur.kind == "ending" and app.tower.finished, "final da torre")
	app.cur.done.emit("go")
	await create_timer(0.3).timeout
	check(app.tower == null and not (app.cur is TowerCard), "volta ao menu")
	# sair da torre no meio
	app._tower_start("dan")
	app.cur.done.emit("go")
	await _wait_fight(app)
	app.cur.exit_requested.emit("menu")
	await create_timer(0.3).timeout
	check(app.tower == null, "sair encerra a torre")
	print("FLUXO TORRE: %d passaram, %d falharam" % [ok, bad])
	quit(1 if bad > 0 else 0)
