extends SceneTree
## Validação visual por estado, na cena real. -- <char_p1> <pasta>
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
	POS = {125: [-1.6, 1.6], 285: [-1.6, 1.6], 420: [-0.55, 0.55], 545: [-0.7, 0.7], 640: [-0.7, 0.7], 760: [-0.6, 0.6]}
	HOLD = [[160, 205, "x", 1], [206, 218, "x", -1], [310, 312, "x", 0]]
	# dash para frente (toque duplo) e para trás
	P1 = {225: {"x": 1}, 231: {"x": 1}, 255: {"x": -1}, 261: {"x": -1}, 300: {"up": true}, 380: {"down": true}, 430: {"light": true}, 470: {"medium": true}, 510: {"heavy": true}}
	HOLD += [[225, 225, "x", 1], [231, 240, "x", 1], [255, 255, "x", -1], [261, 270, "x", -1], [300, 302, "up", true], [380, 410, "down", true], [560, 612, "x", -1]]
	P2 = {570: {"heavy": true}, 650: {"heavy": true}, 770: {"heavy": true}}
	for f in [140, 175, 195, 212, 233, 238, 264, 268, 302, 312, 322, 332, 344, 352, 395, 436, 442, 476, 482, 518, 526, 576, 590, 656, 664, 676, 700, 716, 740, 776, 786, 800, 830, 860]:
		SHOTS[f] = true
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
	if n == 755:
		scene.sim.f[0].hp = 40
	if SHOTS.has(n):
		root.get_viewport().get_texture().get_image().save_png("%s/m_%04d.png" % [a[1], n])
	return n > 862
