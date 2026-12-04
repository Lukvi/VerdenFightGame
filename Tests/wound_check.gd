extends SceneTree
## Teste visual dos ferimentos: aplica golpes em várias regiões e captura. Uso: -- <id> <arquivo.png>
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const WoundLayer = preload("res://Game/VFX/WoundLayer.gd")
var n := 0
var a: Array
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.25, 0.2, 0.35)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(1, 1, 1); env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new(); we.environment = env; root.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, -30, 0); root.add_child(l)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 26
	var cm = CharacterModel.new(); root.add_child(cm)
	cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [a[0], a[0]])
	cm.rotation.y = PI * 0.5
	var w = WoundLayer.new(); root.add_child(w); w.setup(cm)
	for fr in [0.9, 0.7, 0.6, 0.5, 0.45, 0.3, 0.15, 0.7, 0.9, 0.5]:
		w.hit(fr, 40 + randi() % 80, randf() < 0.4, fr > 0.5, "x")
	cam.look_at_from_position(Vector3(0, 0.9, 4.2), Vector3(0, 0.85, 0))
func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 6:
		root.get_viewport().get_texture().get_image().save_png(a[1])
	return n > 8
