extends SceneTree
## Vistas do modelo em repouso (frente/lado/costas) para inspeção de malha/pesos. Uso: -- <id> <pasta> [clip:frac]
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const KinemIQ = preload("res://Game/Characters/KinemIQ.gd")
var n := 0
var a: Array
var cms := []
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.25, 0.2, 0.35)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(1, 1, 1); env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new(); we.environment = env; root.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, -30, 0); root.add_child(l)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 28
	for i in 3:
		var cm = CharacterModel.new(); root.add_child(cm)
		cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [a[0], a[0]])
		cm.position = Vector3((i - 1) * 1.8, 0, 0)
		cm.rotation.y = [0.0, PI * 0.5, PI][i]
		cms.append(cm)
	cam.look_at_from_position(Vector3(0, 1.2, 7.0), Vector3(0, 1.1, 0))
func _physics_process(_dt: float) -> bool:
	n += 1
	if a.size() > 2:
		var pr: PackedStringArray = a[2].split(":")
		var r := KinemIQ.sample(a[0], pr[0], float(pr[1]) * KinemIQ.length(a[0], pr[0]), false)
		for cm in cms: cm.pose(r["deltas"], r["offsets"])
	if n == 40: root.get_viewport().get_texture().get_image().save_png("%s/views.png" % a[1])
	return n > 42
