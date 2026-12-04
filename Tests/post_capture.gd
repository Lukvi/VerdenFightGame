extends SceneTree
## Captura comparativa do pós-processamento. Uso: -- <p1> <p2> <pasta>   (env VERDEN_POST=0/1/2)
## Frames: neutro, golpes (impacto) e ultimate. Sem personagens fixos: usa o roster pedido.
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
	if prefix == "p1" and n >= 200 and n % 22 < 3: d["light"] = true
	if prefix == "p1" and n >= 330 and n <= 333: d["ult"] = true
	return d
func _shot(tag: String) -> void:
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[2], tag])
func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 60: _shot("1_neutro")
	if n == 190:
		scene.sim.f[0].x = -0.6; scene.sim.f[1].x = 0.6
	if n == 140:
		for fl in scene.sim.f: fl.meter = 100.0
	if n == 240: _shot("2_golpes")
	if n == 262: _shot("2b_golpes")
	if n == 330:
		for fl in scene.sim.f: fl.hp = fl.max_hp; fl.meter = 100.0
	if n == 390: _shot("3_ult_a")
	if n == 450: _shot("3_ult_b")
	return n > 470
