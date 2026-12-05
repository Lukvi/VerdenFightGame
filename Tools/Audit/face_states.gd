extends SceneTree
## Captura de prova das expressões: godot --rendering-driver opengl3 --resolution 480x480 -s Tools/Audit/face_states.gd -- <id> <saida_dir> [dist] [yaw]
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const FaceAnim = preload("res://Game/Characters/FaceAnim.gd")
var args: Array
var n := 0
var cm
var fa
var cam: Camera3D
var states := [["neutro", 0.0, 0.0, 0], ["glare", 1.0, 0.0, 0], ["piscada", 0.0, 1.0, 0], ["fala_A", 0.0, 0.0, 1], ["fala_B", 0.0, 0.0, 2], ["fala_O", 0.0, 0.0, 3]]
func _initialize() -> void:
	args = OS.get_cmdline_user_args()
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.18, 0.19, 0.24)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(1, 1, 1); e.ambient_light_energy = 0.7
	env.environment = e; root.add_child(env)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-30, 20, 0); l.light_energy = 0.9; root.add_child(l)
	cm = CharacterModel.new(); root.add_child(cm)
	var id: String = args[0]
	cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [id, id], true)
	fa = FaceAnim.new(); fa.manual = true; root.add_child(fa)
	print("FACE setup: ", fa.setup(cm, id))
	fa.auto_blink = false
	cam = Camera3D.new(); cam.fov = 20.0; root.add_child(cam); cam.make_current()
func _process(d: float) -> bool:
	n += 1
	var sk: Skeleton3D = cm.skeleton
	var head: Vector3 = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))).origin + Vector3(0, float(OS.get_environment("FS_UP") if OS.get_environment("FS_UP") != "" else "0.1"), 0)
	var dist := float(args[2]) if args.size() > 2 else 0.8
	var yaw := deg_to_rad(float(args[3])) if args.size() > 3 else 0.0
	cam.look_at_from_position(head + Vector3(sin(yaw), 0.0, cos(yaw)) * dist, head, Vector3.UP)
	var k := (n - 4) / 6
	if n >= 4 and k < states.size():
		var s: Array = states[k]
		fa.glare = s[1]
		fa.closed_cur = 0.0
		fa.blink_t = -1.0
		fa.mouth_hold = int(s[3])
		if float(s[2]) > 0.5:
			fa.blink_t = fa.BLINK_LEN * 0.5   # no meio da piscada = olho fechado
		fa.tick(1.0 / 60.0 if n % 6 != 0 else 0.0)
		if (n - 4) % 6 == 5:
			root.get_viewport().get_texture().get_image().save_png("%s/%s_face_%s.png" % [args[1], args[0], s[0]])
	if k >= states.size():
		quit(); return true
	return false
