extends SceneTree
## Gera Assets/Characters/<id>/Portrait/portrait.png (256x256) a partir do modelo real, na pose de descanso.
## Uso: -- <id> <altura_da_câmera> <distância> [fov]   (render com --resolution 256x256)
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
var args: Array
var n := 0
var cm
func _initialize() -> void:
	args = OS.get_cmdline_user_args()
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.16, 0.12, 0.2)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(1, 1, 1); e.ambient_light_energy = 0.75
	env.environment = e; root.add_child(env)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-25, 25, 0); root.add_child(l)
	var cam := Camera3D.new(); cam.fov = float(args[3]) if args.size() > 3 else 18.0; root.add_child(cam)
	var h := float(args[1]); var d := float(args[2])
	cam.look_at_from_position(Vector3(0.12, h, d), Vector3(0, h - 0.02, 0), Vector3.UP); cam.make_current()
	cm = CharacterModel.new(); root.add_child(cm)
	cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [args[0], args[0]], OS.get_environment("NOTOON") == "")
	cm.rotation.y = deg_to_rad(12.0)
func _physics_process(_d: float) -> bool:
	n += 1
	if n == 6:
		var p := "res://Assets/Characters/%s/Portrait/portrait.png" % args[0]
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(p).get_base_dir())
		root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(p))
		quit()
	return false
