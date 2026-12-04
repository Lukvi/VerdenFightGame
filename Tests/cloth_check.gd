extends SceneTree
## Teste visual do tecido: personagem corre/para/pula e se capturam quadros. Uso: -- <id> <pasta> [clip]
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const KinemIQ = preload("res://Game/Characters/KinemIQ.gd")
var n := 0
var a: Array
var cm
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.25, 0.2, 0.35)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(1, 1, 1); env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new(); we.environment = env; root.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, -30, 0); root.add_child(l)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 28
	cm = CharacterModel.new(); root.add_child(cm)
	cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [a[0], a[0]])
	cm.rotation.y = PI * 0.5
	print("cloth_vertices ", cm.cloth_vertices)
	cam.look_at_from_position(Vector3(0.6, 1.0, 5.2), Vector3(0.6, 0.95, 0))
func _physics_process(_dt: float) -> bool:
	n += 1
	var clip: String = a[2] if a.size() > 2 else "M_muay_guard"
	var r = KinemIQ.sample(a[0], clip, 0.0, false) if a[0] != "dan" else {"deltas": {}, "offsets": {}}
	cm.pose(r["deltas"], r["offsets"])
	# corre 18 quadros, para; depois salta
	var x := 0.0
	if n < 30: x = n * 0.07
	elif n < 60: x = 2.1
	cm.position = Vector3(x - 1.0, 0.0 if n < 60 or n > 100 else sin((n - 60) / 40.0 * PI) * 0.8, 0)
	if n in [20, 34, 50, 75, 90]:
		root.get_viewport().get_texture().get_image().save_png("%s/f%03d.png" % [a[1], n])
	return n > 92
