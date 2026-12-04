extends SceneTree
## Verificação visual de skinning de um modelo novo em poses de teste (rest, passada, braços, torção).
## Uso: -- <pasta_saida> <id_personagem>
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const PoseUtil = preload("res://Game/Characters/PoseUtil.gd")
var args: Array
var jobs := []
var ji := 0
var n := 0
var cm
func _initialize() -> void:
	args = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.28, 0.26, 0.34)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(1, 1, 1); e.ambient_light_energy = 0.7
	env.environment = e; root.add_child(env)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-35, 40, 0); root.add_child(l)
	var cam := Camera3D.new(); cam.fov = 28; cam.far = 100.0; root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.95, 5.0), Vector3(0, 0.8, 0), Vector3.UP); cam.make_current()
	cm = CharacterModel.new(); root.add_child(cm)
	cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [args[1], args[1]], OS.get_environment("NOTOON") == "")
	var E = PoseUtil.eul
	var poses := {
		"rest": {}, "dagger_up": {"RightUpperArm": E.call(-100), "RightLowerArm": E.call(-60)},
		"stride": {"RightUpperLeg": E.call(-50), "RightLowerLeg": E.call(15), "LeftUpperLeg": E.call(28), "LeftLowerLeg": E.call(50), "LeftFoot": E.call(30)},
		"arms": {"RightUpperArm": E.call(-85), "LeftUpperArm": E.call(-60), "RightLowerArm": E.call(-90), "LeftLowerArm": E.call(-40), "Spine": E.call(8)},
		"twist": {"Spine": E.call(10, 25), "Chest": E.call(10, 25), "Head": E.call(0, -30), "Hips": E.call(0, -12), "RightUpperLeg": E.call(-75), "RightLowerLeg": E.call(80)},
	}
	for p in poses:
		for v in [90.0, 0.0]:
			jobs.append([p, poses[p], v])
func _physics_process(_d: float) -> bool:
	n += 1
	if ji >= jobs.size():
		quit(); return true
	var j: Array = jobs[ji]
	if n % 3 == 1:
		cm.rotation.y = deg_to_rad(j[2])
		cm.rest(); cm.pose(j[1], {})
	elif n % 3 == 0:
		root.get_viewport().get_texture().get_image().save_png("%s/%s_%s_%d.png" % [args[0], args[1], j[0], int(j[2])])
		ji += 1
	return false
