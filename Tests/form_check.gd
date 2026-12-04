extends SceneTree
## Verifica orientação/escala dos corpos rígidos das formas (Pantera/Ave) ao lado do humano. Uso: -- <arquivo.png>
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const ToonMaterialFactory = preload("res://Game/Rendering/ToonMaterialFactory.gd")
var n := 0
var a: Array
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.25, 0.2, 0.35)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(1, 1, 1); env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new(); we.environment = env; root.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, -30, 0); root.add_child(l)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 28
	var cm = CharacterModel.new(); root.add_child(cm); cm.position.x = -1.2
	cm.load_model("res://Assets/Characters/caesar/Model/caesar.glb")
	cm.rotation.y = PI * 0.5
	var k := 0
	for f in ["pantera", "ave"]:
		var node: Node3D = CharacterModel.load_scene("res://Assets/Characters/caesar/Forms/%s.glb" % f)
		ToonMaterialFactory.apply(node)
		node.position.x = 0.2 + k * 1.4
		root.add_child(node)
		k += 1
	cam.look_at_from_position(Vector3(0.3, 0.9, 5.0), Vector3(0.3, 0.7, 0))
func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 8:
		root.get_viewport().get_texture().get_image().save_png(a[0])
	return n > 10
