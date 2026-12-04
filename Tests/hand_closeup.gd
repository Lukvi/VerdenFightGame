extends SceneTree
## Close-up das mãos de um personagem. Uso: -- <id> <pasta> [clip:frac]
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const KinemIQ = preload("res://Game/Characters/KinemIQ.gd")
var n := 0
var a: Array
var cm
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.3, 0.3, 0.4)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(1, 1, 1); env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new(); we.environment = env; root.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, -30, 0); root.add_child(l)
	cm = CharacterModel.new(); root.add_child(cm)
	cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [a[0], a[0]])
func _physics_process(_dt: float) -> bool:
	n += 1
	var clip: String = a[2] if a.size() > 2 else "Idle_relaxed:0.3"
	var pr: PackedStringArray = clip.split(":")
	var r := KinemIQ.sample(a[0], pr[0], float(pr[1]) * KinemIQ.length(a[0], pr[0]), false)
	cm.pose(r["deltas"], r["offsets"])
	var cam := root.get_node_or_null("hc") as Camera3D
	if cam == null:
		cam = Camera3D.new(); cam.name = "hc"; cam.fov = 20; root.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.0, 3.0), Vector3(0, 1.0, 0)) if n < 10 else null
	if n == 12:
		cam.look_at_from_position(Vector3(0, 1.2, 4.5), Vector3(0, 1.0, 0)); cam.fov = 30
	if n == 20: root.get_viewport().get_texture().get_image().save_png("%s/full.png" % a[1])
	if n == 22:
		var tg := Vector3(0.25, 0.95, 0.1)
		if a.size() > 3:
			var q: PackedStringArray = a[3].split(",")
			tg = Vector3(float(q[0]), float(q[1]), float(q[2]))
		var yaw := deg_to_rad(float(a[4])) if a.size() > 4 else 0.0
		cam.fov = float(a[5]) if a.size() > 5 else 14.0
		cam.look_at_from_position(tg + Vector3(sin(yaw), 0.15, cos(yaw)) * 3.0, tg)
	if n == 30: root.get_viewport().get_texture().get_image().save_png("%s/handA.png" % a[1])
	return n > 32
