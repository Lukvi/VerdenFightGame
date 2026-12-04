extends SceneTree
## Prova de conceito: clipes KinemIQ retargetados em Trinity/Dan, pelo mesmo CharacterModel do jogo.
## Uso: -- <pasta_saida> <clip1,clip2> [frac1,frac2,...]  -> um PNG por personagem/clipe/fração
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const KinemIQ = preload("res://Game/Characters/KinemIQ.gd")
var args: Array
var jobs := []
var ji := 0
var n := 0
var cm
var cur_c := ""
var holder: Node3D
func _initialize() -> void:
	args = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.28, 0.26, 0.34)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(1, 1, 1); e.ambient_light_energy = 0.7
	env.environment = e; root.add_child(env)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-35, 40, 0); root.add_child(l)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(6, 6); fl.mesh = pm; root.add_child(fl)
	var cam := Camera3D.new(); cam.fov = 28; cam.far = 100.0; root.add_child(cam); cam.global_position = Vector3(0, 0.95, 5.0); cam.look_at_from_position(Vector3(0, 0.95, 5.0), Vector3(0, 0.8, 0), Vector3.UP); cam.make_current()
	var fr: PackedStringArray = PackedStringArray(["0.0", "0.5"]) if args.size() < 3 else args[2].split(",")
	for c in (OS.get_environment("CHARS").split(",") if OS.get_environment("CHARS") != "" else ["trinity", "dan"]):
		for k in args[1].split(","):
			for f in fr:
				jobs.append([c, k, float(f)])
func _physics_process(_d: float) -> bool:
	n += 1
	if ji >= jobs.size():
		quit(); return true
	var j: Array = jobs[ji]
	if n % 3 == 1:
		if cur_c != j[0]:
			if cm: cm.queue_free()
			cm = CharacterModel.new(); root.add_child(cm)
			cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [j[0], j[0]], OS.get_environment("NOTOON") == "")
			cur_c = j[0]
			cm.face(1)
		var ln: float = KinemIQ.length(j[0], j[1])
		var r := KinemIQ.sample(j[0], j[1], ln * j[2], false)
		cm.pose(r["deltas"], r["offsets"])
	elif n % 3 == 0:
		root.get_viewport().get_texture().get_image().save_png("%s/%s_%s_%d.png" % [args[0], j[0], j[1], int(j[2] * 100)])
		ji += 1
	return false
