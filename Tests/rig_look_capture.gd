extends SceneTree
## Contact sheet de luta real: p1 faz uma sequência de ações contra p2 (que também ataca), para inspecionar T-pose, rig e tecido.
## Uso: -- <p1> <p2> <pasta> [passo=18]
var scene
var n := 0
var a: Array
var step := 18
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
	var m := n % 240
	if prefix == "p1":
		if n >= 130 and n < 190: d["x"] = 1 if n < 160 else -1
		if m >= 40 and m < 43 and n > 200: d["light"] = true
		if m >= 90 and m < 93 and n > 200: d["heavy"] = true
		if m >= 140 and m < 143 and n > 200: d["special"] = true
		if n >= 200 and m >= 190 and m < 200: d["up"] = true
	if prefix == "p2":
		if n % 130 > 60 and n % 130 < 63 and n > 200: d["medium"] = true
		if n % 190 > 100 and n % 190 < 103 and n > 200: d["heavy"] = true
	return d
func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 150:
		scene.sim.f[0].x = -1.0; scene.sim.f[1].x = 1.0
	if n >= 60 and (n - 60) % step == 0 and n < 60 + 640:
		root.get_viewport().get_texture().get_image().save_png("%s/f_%04d.png" % [a[2], n])
		print("LOGF ", n, " p1 state=", scene.sim.f[0].state, " clip=", scene.views[0].clip, " | p2 state=", scene.sim.f[1].state, " clip=", scene.views[1].clip)
	return n > 700
