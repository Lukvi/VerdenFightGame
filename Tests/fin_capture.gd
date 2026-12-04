extends SceneTree
## Captura real de uma finalização (Brutality/Fatality). Uso: -- <p1> <p2> <pasta> [passo=30] [down]
var scene
var n := 0
var a: Array
var step := 30
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[2])
	if a.size() > 3: step = int(a[3])
	scene = (load("res://Game/Core/Main.tscn") as PackedScene).instantiate()
	scene.ids = [a[0], a[1]]
	root.add_child(scene)
	scene.scripted = Callable(self, "_in")
func _in(prefix: String) -> Dictionary:
	var d := {"x": 0}
	if prefix == "p1" and n >= 255 and n <= 262:
		d["ult"] = true
		if a.size() > 4: d["down"] = true
	return d
func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 140:
		scene.sim.f[0].x = -0.8; scene.sim.f[1].x = 0.8
		scene.wins = [1, 0]   # esta rodada decide a partida
		if a.size() > 5 and a[5] == "real":
			scene.sim.f[1].hp = 0
			scene.sim.f[1]._set_state(scene.sim.f[1].S.KO)   # derrotado de verdade, caído no chão
			scene.sim.winner = 0
		else:
			scene.sim.f[1].hp = 0
			scene.sim.winner = 0
	if n >= 250 and (n - 250) % step == 0 and n < 250 + 330:
		root.get_viewport().get_texture().get_image().save_png("%s/fin_%03d.png" % [a[2], n - 250])
	return n > 250 + 330
