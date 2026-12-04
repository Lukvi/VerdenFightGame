extends SceneTree
## Demonstração de VFX em partida real. -- <char_p1> <pasta> [special_down=0|1]
var scene
var n := 0
var a: Array
var P1 := {}
var P2 := {}
var HOLD := []
var POS := {}
var SHOTS := {}
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	var packed: PackedScene = load("res://Game/Core/Main.tscn")
	scene = packed.instantiate()
	scene.ids = [a[0], "trinity" if a[0] == "dan" else "dan"]
	root.add_child(scene)
	scene.scripted = Callable(self, "_in")
	POS = {125: [-0.7, 0.7], 330: [-1.6, 1.6], 395: [-0.65, 0.65], 480: [-1.6, 1.6], 555: [-1.0, 1.0]}
	P1 = {150: {"light": true}, 190: {"heavy": true}, 250: {"special": true}, 300: {"special": true, "down": true}, 335: {"up": true}, 482: {"x": -1}, 488: {"x": -1}}
	HOLD = [[300, 301, "down", true], [335, 337, "up", true], [396, 440, "x", -1], [482, 482, "x", -1], [488, 500, "x", -1]]
	P2 = {405: {"heavy": true}}
	for f in range(152, 176, 3): SHOTS[f] = true
	for f in range(194, 222, 3): SHOTS[f] = true
	for f in range(252, 290, 4): SHOTS[f] = true
	for f in range(302, 326, 4): SHOTS[f] = true
	for f in range(340, 392, 5): SHOTS[f] = true
	for f in range(408, 430, 3): SHOTS[f] = true
	for f in range(484, 506, 4): SHOTS[f] = true
	for f in range(562, 720, 12): SHOTS[f] = true
func _in(prefix: String) -> Dictionary:
	var d := {"x": 0}
	if prefix == "p2":
		if P2.has(n): d.merge(P2[n], true)
		return d
	if P1.has(n): d.merge(P1[n], true)
	for h in HOLD:
		if n >= h[0] and n <= h[1]: d[h[2]] = h[3]
	return d
func _physics_process(_dt: float) -> bool:
	n += 1
	if POS.has(n):
		scene.sim.f[0].x = POS[n][0]; scene.sim.f[1].x = POS[n][1]
	if n == 240 or n == 295:
		for fl in scene.sim.f:
			for k in fl.res: fl.res[k] = fl.res_max[k]
	if n == 556:
		scene.sim.f[0].meter = 100.0
		scene.sim.f[0].ult_force = "ult_t3" if a[0] == "trinity" else "ult_d2"
		P1[560] = {"ult": true}
	if SHOTS.has(n):
		root.get_viewport().get_texture().get_image().save_png("%s/v_%04d.png" % [a[1], n])
	return n > 722
