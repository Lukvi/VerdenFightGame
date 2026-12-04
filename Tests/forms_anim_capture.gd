extends SceneTree
## Captura as poses de esqueleto da Pantera/Ave Dourada. Uso: -- <pantera|ave> <pasta>
## Gera uma imagem por (ação, instante) e imprime erros de esqueleto. Câmera lateral (vendo o lado do animal).
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const ToonMaterialFactory = preload("res://Game/Rendering/ToonMaterialFactory.gd")
const CharacterTextures = preload("res://Game/Rendering/CharacterTextures.gd")
const FormRig = preload("res://Game/Combat/FormRig.gd")
var a: Array
var n := 0
var rig: FormRig
var node: Node3D
var cam: Camera3D
var plan: Array = []
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.25, 0.2, 0.35)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(1, 1, 1); env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new(); we.environment = env; root.add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, -30, 0); root.add_child(l)
	var nm: String = a[0]
	var form := 1 if nm == "pantera" else 2
	node = CharacterModel.load_scene("res://Assets/Characters/caesar/Forms/%s_rig.glb" % nm)
	ToonMaterialFactory.apply(node)
	CharacterTextures.apply(node, "caesar_" + nm, "res://Assets/Characters/caesar/Forms/%s_albedo" % nm)
	root.add_child(node)
	rig = FormRig.new(node)
	print("[FORMA] ", nm, " ossos ok=", rig.ok, " n=", rig.sk.get_bone_count() if rig.sk else 0)
	cam = Camera3D.new(); cam.fov = 30; root.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 0.7, 3.4), Vector3(0.0, 0.55, 0.0))
	plan = [["idle", 0.0, {}], ["idle", 1.0, {}], ["walk", 0.0, {}], ["walk", 0.25, {}], ["walk", 0.5, {}], ["dash", 0.3, {}],
		["jump", 0.3, {"vy": 0.2}], ["jump", 0.55, {"vy": -0.2}], ["attack", 0.3, {"wind": 1.0}], ["attack", 0.3, {"strike": 0.5, "big": true}],
		["attack", 0.3, {"rec": 0.3}], ["block", 0.3, {}], ["hurt", 0.3, {}], ["ko", 0.3, {"ko": 1.0}]]
func _physics_process(_dt: float) -> bool:
	n += 1
	var step := (n - 1) / 4 - 1
	if step < 0:
		return false
	if step >= plan.size():
		return true
	var p: Array = plan[step]
	var k: Dictionary = (p[2] as Dictionary).duplicate()
	k["kind"] = p[0]; k["t"] = p[1]
	var form := 1 if a[0] == "pantera" else 2
	rig.apply(FormRig.rots(form, k))
	if (n - 1) % 4 == 3:
		root.get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [a[1], step, p[0]])
	return false
