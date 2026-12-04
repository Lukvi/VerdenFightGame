extends SceneTree
## Sonda de finalização: -- <p1> <p2> [down]  imprime visibilidade/escala/posição dos modelos durante a cinemática.
var scene
var n := 0
var a: Array
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	scene = (load("res://Game/Core/Main.tscn") as PackedScene).instantiate()
	scene.ids = [a[0], a[1]]
	root.add_child(scene)
	scene.scripted = Callable(self, "_in")
func _in(prefix: String) -> Dictionary:
	var d := {"x": 0}
	if prefix == "p1" and n >= 255 and n <= 262:
		d["ult"] = true
		if a.size() > 2: d["down"] = true
	return d
var bad := [[], []]
var cine_n := 0
func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 140:
		scene.sim.f[0].x = -0.8; scene.sim.f[1].x = 0.8
		scene.wins = [1, 0]
		scene.sim.f[1].hp = 0
		scene.sim.f[1]._set_state(scene.sim.f[1].S.KO)
		scene.sim.winner = 0
	if scene.sim.cine != null and scene.sim.cine.get("finisher", false):
		cine_n += 1
		var cam = scene.get_viewport().get_camera_3d()
		var sz: Vector2 = scene.get_viewport().get_visible_rect().size
		for i in 2:
			var v = scene.views[i]
			var p3: Vector3 = v.global_position + Vector3(0, 1.0, 0)
			var ok: bool = v.visible and not cam.is_position_behind(p3)
			if ok:
				var q: Vector2 = cam.unproject_position(p3)
				ok = q.x > 0 and q.x < sz.x and q.y > 0 and q.y < sz.y
			if not ok: bad[i].append(cine_n)
	var done: bool = n > 300 and scene.sim.cine == null and cine_n > 0
	if done or n > 1300:
		print("RES ", a[0], "/", a[1], " down=", a.size() > 2, " frames=", cine_n, " att_fora=", bad[0].size(), " vit_fora=", bad[1].size(), " vit_frames=", bad[1].slice(0, 3), "..", bad[1].slice(-2))
		return true
	return false
