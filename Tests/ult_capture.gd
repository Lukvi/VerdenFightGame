extends SceneTree
## Captura real de uma ultimate na cena de luta. Uso: -- <p1> <p2> <ult_id_move> <pasta> [passo=20]
var scene
var n := 0
var a: Array
var step := 20
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[3])
	if a.size() > 4: step = int(a[4])
	scene = (load("res://Game/Core/Main.tscn") as PackedScene).instantiate()
	scene.ids = [a[0], a[1]]
	root.add_child(scene)
	scene.scripted = Callable(self, "_in")
func _in(prefix: String) -> Dictionary:
	var d := {"x": 0}
	if prefix == "p1" and n >= 150 and n <= 153: d["ult"] = true
	if prefix == "p2" and a.size() > 5 and a[5] == "counter" and n >= 160 and n <= 163: d["light"] = true   # ult de contra-ataque: o oponente precisa atacar
	return d
func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 140:
		scene.sim.f[0].x = -0.8; scene.sim.f[1].x = 0.8
		for fl in scene.sim.f: fl.hp = fl.max_hp; fl.meter = 100.0
		for r in scene.sim.f[0].res: scene.sim.f[0].res[r] = float(scene.sim.f[0].data["resources"][r]["max"])
		scene.sim.f[0].ult_force = a[2]
	if n >= 150 and (n - 150) % step == 0 and n < 150 + 460:
		root.get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [a[3], a[2], n - 150])
	return n > 150 + 460
