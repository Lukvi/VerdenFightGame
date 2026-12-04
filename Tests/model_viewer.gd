extends SceneTree
## Captura de modelos: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 900x1100 -s Tests/model_viewer.gd -- <id> <pasta_saida>
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const PoseLibrary = preload("res://Game/Characters/PoseLibrary.gd")

var cm
var cam: Camera3D
var views := [
	["front", Vector3(0, 0, 1), false, 0.0],
	["three_quarter", Vector3(0.62, 0.05, 0.78), false, 0.0],
	["side", Vector3(1, 0, 0), false, 0.0],
	["back", Vector3(0, 0, -1), false, 0.0],
	["combat_side", Vector3(0, 0.0, 1), true, 0.0],
	["combat_three_quarter", Vector3(0.55, 0.06, 0.83), true, 0.0],
	["sword_close", Vector3(0.6, 0.35, 0.7), true, 0.0],
]
var idx := -1
var wait := 0
var cid := "trinity"
var outdir := "/tmp/claude-0/views"
var H := 1.7


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: cid = a[0]
	if a.size() > 1: outdir = a[1]
	H = 1.8 if cid == "dan" else 1.7
	DirAccess.make_dir_recursive_absolute(outdir)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.24, 0.20, 0.32)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.52, 0.70)
	e.ambient_light_energy = 0.45
	env.environment = e
	root.add_child(env)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.86, 0.72)
	key.light_energy = 0.95
	key.rotation_degrees = Vector3(-35, 38, 0)
	root.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.55, 0.65, 1.0)
	fill.light_energy = 0.45
	fill.rotation_degrees = Vector3(-10, -140, 0)
	root.add_child(fill)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(60, 60)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.22, 0.19, 0.27)
	floor_mi.material_override = fm
	root.add_child(floor_mi)
	cm = CharacterModel.new()
	root.add_child(cm)
	var ok: bool = cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [cid, cid])
	print("modelo carregado: ", ok, " ossos: ", cm.bone_names.size(), " padrão: ", cm.has_standard_skeleton())
	cm.face(1)
	if a.size() > 2:
		for mi in cm.find_children("*", "MeshInstance3D", true, false):
			var only: bool = a[2].begins_with("!")
			var hit: bool = (mi as Node).name.contains(a[2].trim_prefix("!"))
			(mi as MeshInstance3D).visible = hit if only else not hit
	cam = Camera3D.new()
	cam.fov = 28
	root.add_child(cam)


func _process(_d: float) -> bool:
	wait += 1
	if wait < 4:
		return false
	wait = 0
	if idx >= 0:
		var v = views[idx]
		root.get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [outdir, cid, v[0]])
	idx += 1
	if idx >= views.size():
		quit(0)
		return true
	var v = views[idx]
	if v[2]:
		cm.pose(PoseLibrary.combat_stance("sword" if cid == "trinity" else "fists"), PoseLibrary.combat_offsets())
	else:
		cm.rest()
	# a câmera orbita no referencial do mundo; o modelo olha para +X
	var dir: Vector3 = v[1]
	if v[0] == "combat_side":
		dir = Vector3(0, 0.0, 1)
	elif v[0] in ["front", "three_quarter", "back", "side", "combat_three_quarter"]:
		# transforma "frente do modelo (+Z local)" para o mundo (+X)
		dir = Vector3(dir.z, dir.y, -dir.x)
	var dist := 4.4
	var target := Vector3(0, H * 0.52, 0)
	if v[0] == "sword_close":
		dist = 1.6
		var bi: int = cm.skeleton.find_bone("RightHand")
		target = cm.skeleton.global_transform * cm.skeleton.get_bone_global_pose(bi).origin
		dir = Vector3(dir.z, dir.y, -dir.x)
	cam.position = target + dir.normalized() * dist
	cam.look_at(target)
	return false
