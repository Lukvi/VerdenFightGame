extends SceneTree
## Luta real em um cenário: -- <arena_id> <pasta> [ult]. Captura quadros de golpes e (opcional) ultimate. Erros vão para o log.
var scene
var n := 0
var a: Array
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	scene = (load("res://Game/Core/Main.tscn") as PackedScene).instantiate()
	scene.ids = ["trinity", "dan"]
	scene.arena_id = a[0]
	root.add_child(scene)
	scene.scripted = Callable(self, "_in")
func _in(prefix: String) -> Dictionary:
	var d := {"x": 0}
	if prefix == "p1":
		if n > 150 and n % 14 == 0: d["light"] = true
		if n > 150 and n % 50 == 0: d["heavy"] = true
		if a.size() > 2 and n == 330: d["ult"] = true
		d["x"] = 1 if n % 90 < 45 else 0
	return d
func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 140:
		scene.sim.f[0].x = -0.6; scene.sim.f[1].x = 0.6; scene.sim.f[0].meter = 100.0
		if a.size() > 2: scene.sim.f[0].ult_force = "ult_t1"
	if n in [200, 260, 345, 380, 420]:
		root.get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [a[1], a[0], n])
	return n > 425
