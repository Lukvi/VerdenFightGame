extends SceneTree
## Intro, vitória e derrota de <p1> contra <p2> (p2 com 1 de vida). Uso: -- <p1> <p2> <pasta>
var scene
var n := 0
var a: Array
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[2])
	scene = (load("res://Game/Core/Main.tscn") as PackedScene).instantiate()
	scene.ids = [a[0], a[1]]
	root.add_child(scene)
	scene.scripted = Callable(self, "_in")
func _in(prefix: String) -> Dictionary:
	var d := {"x": 0}
	if prefix == "p1" and n in [200, 201, 202]: d["light"] = true
	return d
func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 190:
		scene.sim.f[0].x = -0.5; scene.sim.f[1].x = 0.5; scene.sim.f[1].hp = 2.0
	if n in [10, 40, 80, 110, 150, 230, 260, 300, 340, 400, 470, 560, 640]:
		root.get_viewport().get_texture().get_image().save_png("%s/w_%04d.png" % [a[2], n])
	return n > 650
