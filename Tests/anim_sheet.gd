extends SceneTree
## Folha de poses: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 360x480 -s Tests/anim_sheet.gd -- <id> <pasta>
## Gera PNGs <clip>_<n>.png em vários pontos de progresso de cada clipe.
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const AnimLibrary = preload("res://Game/Characters/AnimLibrary.gd")
const PoseUtil = preload("res://Game/Characters/PoseUtil.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const PresentationMap = preload("res://Game/Combat/PresentationMap.gd")

var cm
var cam: Camera3D
var jobs: Array = []
var j := -1
var wait := 0
var outdir := "/tmp/claude-0/anim"
var style := "sword"
var data: Dictionary


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var cid: String = a[0]
	if a.size() > 1: outdir = a[1]
	DirAccess.make_dir_recursive_absolute(outdir)
	data = CharacterDB.load_character(cid)
	style = data.get("style", "sword")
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
	key.rotation_degrees = Vector3(-35, 38, 0)
	root.add_child(key)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(30, 30)
	fl.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.22, 0.19, 0.27)
	fl.material_override = fm
	root.add_child(fl)
	cm = CharacterModel.new()
	root.add_child(cm)
	cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [cid, cid])
	cm.face(1)
	cam = Camera3D.new()
	cam.fov = 34
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0.4, 1.15, 5.2), Vector3(0.1, 0.95, 0))
	var moves: Dictionary = data["moves"]
	for clip in PresentationMap.CLIPS:
		var ps := [0.0, 0.5, 1.0]
		var info := {}
		if moves.has(clip):
			var m: Dictionary = moves[clip]
			var tot := float(m["startup"] + m["active"] + m["recovery"])
			info = {"s": m["startup"] / tot, "a": m["active"] / tot}
			ps = [info["s"] * 0.85, info["s"] + info["a"] * 0.5, 0.9]
		elif clip in ["idle", "walk_fwd", "walk_back", "crouch", "jump_rise", "jump_fall", "win", "intro"]:
			ps = [0.0, 0.3, 0.6]
		elif clip in ["ko", "grabbed"]:
			ps = [0.25, 0.6, 1.0]
		for k in ps.size():
			jobs.append({"clip": clip, "p": ps[k], "n": k, "info": info})


func _process(_d: float) -> bool:
	if wait > 0:
		wait -= 1
		return false
	if j >= 0:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png("%s/%s_%d.png" % [outdir, jobs[j]["clip"], jobs[j]["n"]])
	j += 1
	if j >= jobs.size():
		quit(0)
		return false
	var jb: Dictionary = jobs[j]
	PoseUtil.reset(cm.skeleton)
	var pose := AnimLibrary.sample(jb["clip"], jb["p"], 0.35 * (jb["n"] + 1), style, jb["info"])
	var ap := AnimLibrary.to_apply(pose, 0.35 * (jb["n"] + 1), 0.0, cm.bone_names)
	PoseUtil.apply(cm.skeleton, ap["deltas"], ap["offsets"])
	wait = 2
	return false
