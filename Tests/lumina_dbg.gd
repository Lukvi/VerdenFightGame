extends SceneTree
## Debug: Lumina presa ao RightHand em pose de repouso. -- <out.png> rx ry rz px py pz scale
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const Lumina = preload("res://Game/Characters/Lumina.gd")
var n := 0
var a := []
var cm
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.25,0.25,0.3)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(1,1,1); e.ambient_light_energy = 0.8
	env.environment = e; root.add_child(env)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-30,20,0); root.add_child(l)
	cm = CharacterModel.new(); root.add_child(cm)
	cm.load_model("res://Assets/Characters/trinity/Model/trinity.glb", false)
	var sk: Skeleton3D = cm.skeleton
	var bi := sk.find_bone("RightHand")
	print("hand rest global ", sk.get_bone_global_rest(bi))
	var ba := BoneAttachment3D.new(); ba.bone_name = "RightHand"; sk.add_child(ba)
	var lum := Lumina.create(float(a[7]) if a.size()>7 else 1.0)
	lum.rotation_degrees = Vector3(float(a[1]),float(a[2]),float(a[3]))
	lum.position = Vector3(float(a[4]),float(a[5]),float(a[6]))
	ba.add_child(lum)
	var cam := Camera3D.new(); cam.fov = 30; root.add_child(cam)
	cam.position = Vector3(0.9, 1.1, 2.4); cam.look_at(Vector3(0.0, 0.95, 0.0))
func _physics_process(_d: float) -> bool:
	n += 1
	if n == 8:
		root.get_viewport().get_texture().get_image().save_png(a[0]); quit()
	return false
