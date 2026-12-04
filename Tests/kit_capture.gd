extends SceneTree
## Captura roteirizada dos kits e ultimates na cena 3D real.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s Tests/kit_capture.gd -- <cenario> <pasta> [passo]
## cenarios: trinity | dan | t3 | d1 . Com [passo] N grava um quadro a cada N ticks (para montar vídeo).
var scene
var out := "/tmp/claude-0/kits"
var scen := "trinity"
var n := 0
var p2 := {}
var p1 := {}      ## quadro -> input
var holds := []   ## [ini, fim, chave, valor]
var shots := {}
var step := 0
var last := 0
var ids := ["trinity", "dan"]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: scen = a[0]
	if a.size() > 1: out = a[1]
	if a.size() > 2: step = int(a[2])
	DirAccess.make_dir_recursive_absolute(out)
	var packed: PackedScene = load("res://Game/Core/Main.tscn")
	scene = packed.instantiate()
	if scen in ["dan", "d1", "d2", "d3"]:
		scene.ids = ["dan", "trinity"]
	root.add_child(scene)
	scene.scripted = Callable(self, "_in")
	match scen:
		"trinity":
			p1 = {140: {"special": true}, 175: {"x": 1}, 215: {"down": true, "special": true}, 270: {"medium": true}, 310: {"x": 1, "special": true}}
			holds = [[176, 205, "x", 1], [215, 216, "down", true], [300, 309, "x", 1]]
			shots = {150: "vindheed_cast", 162: "vindheed_fly", 224: "blade_zone", 280: "medium", 322: "lunge_or_aura"}
			last = 360
		"dan":
			p1 = {140: {"special": true}, 190: {"special": true}, 230: {"down": true, "special": true}, 290: {"x": 1, "special": true}}
			holds = [[230, 231, "down", true], [280, 289, "x", 1]]
			shots = {152: "darts", 160: "darts_fly", 246: "steam", 296: "wingdash"}
			last = 340
		"cpu":
			last = 118 + 1500
		"help_ult", "help_special", "help_basic", "help_cpu":
			shots = {135: scen}
			last = 140
		"t3", "d1", "t1", "t2", "d2", "d3":
			holds = [[125, 175, "x", 1]]
			p1 = {180: {"ult": true}}
			if scen in ["t1", "d3"]:
				p1 = {180: {"ult": true, "down": true}}
				holds.append([180, 181, "down", true])
			if scen in ["t2", "d2"]:
				p1 = {180: {"ult": true, "x": 1}}
				holds.append([180, 181, "x", 1])
			if scen == "d3":
				p2 = {200: {"heavy": true}}
			last = 125 + 560
			shots = {}
	if scen in ["t3", "d1", "t1", "t2", "d2", "d3"]:
		for f in [200, 230, 260, 300, 330, 345, 360, 390, 440, 470, 500, 520, 535, 545, 560, 575, 590, 610, 640]:
			shots[f] = "%s_%03d" % [scen, f]


func _in(prefix: String) -> Dictionary:
	if prefix == "p2":
		var q := {"x": 0}
		if p2.has(n):
			q.merge(p2[n], true)
		return q
	var d := {"x": 0}
	if p1.has(n):
		d.merge(p1[n], true)
	for h in holds:
		if n >= h[0] and n <= h[1]:
			d[h[2]] = h[3]
	return d


func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 130 and scen.begins_with("help"):
		scene.help.on[scen.substr(5)] = true
		scene.sim.f[0].meter = 70.0
	if n == 2 and scen == "cpu":
		scene.set_cpu(0, true, 1)
		scene.set_cpu(1, true, 2)
	if n == 126 and scen in ["t3", "d1", "t1", "t2", "d2", "d3"]:
		scene.sim.f[0].ult_force = "ult_" + ("t3" if scen == "t3" else scen)
		for fl in scene.sim.f:
			fl.meter = 100.0
			for k in fl.res: fl.res[k] = fl.res_max[k]
	if n == 130 and scen in ["trinity", "dan"]:
		for fl in scene.sim.f:
			fl.meter = 100.0
			for k in fl.res: fl.res[k] = fl.res_max[k]
	return false


func _walk(nd: Node, acc: Array) -> void:
	if nd is MeshInstance3D and nd.mesh != null:
		var m = nd.material_override
		var aabb: AABB = nd.global_transform * nd.get_aabb()
		if aabb.size.x > 0.9 and aabb.size.x < 8 and nd.is_visible_in_tree() and m is StandardMaterial3D and m.albedo_color.r > 0.8 and m.albedo_color.b < 0.6:
			acc.append("%s %s %s %s" % [nd.mesh.get_class(), aabb.position, aabb.size, m.albedo_color if m is StandardMaterial3D else "-"])
	for c in nd.get_children():
		_walk(c, acc)


func _process(_dt: float) -> bool:
	if n == 200 and scen == "t3":
		var h: String = OS.get_environment("HIDE")
		if h == "views":
			scene.views[0].visible = false
			scene.views[1].visible = false
		for c in scene.vfx.get_children():
			if c is MeshInstance3D and h == c.mesh.get_class():
				c.visible = false
		if h == "vfx":
			scene.vfx.visible = false
		if h == "arena":
			scene.arena.visible = false
	if n == 200 and scen == "t3":
		var v = scene.views[0]
		var sk: Skeleton3D = v.cm.skeleton
		for bn in ["Head", "Hips", "RightHand"]:
			print("BONE ", bn, sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bn)).origin)
		print("CAM ", scene.cam.global_position, " fov ", scene.cam.fov, " cine ", scene.sim.cine["frame"] if scene.sim.cine else -1, " vpos ", v.position)
	if n == 252 and scen == "d1":
		root.get_viewport().get_texture().get_image().save_png("%s/hide_%s.png" % [out, OS.get_environment("HIDE")])
	for k in shots.keys():
		if n >= k:
			root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shots[k]])
			shots.erase(k)
	if step > 0 and n % step == 0 and n > 118:
		root.get_viewport().get_texture().get_image().save_png("%s/f_%04d.png" % [out, n])
	if n > last:
		quit(0)
	return false
