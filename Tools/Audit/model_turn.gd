extends SceneTree
## Turntable de auditoria: corpo inteiro (4 ângulos) + cabeça (3 ângulos) com o toon do jogo.
## godot --rendering-driver opengl3 --resolution 480x720 -s Tools/Audit/model_turn.gd -- <id> <saida_dir>
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
var args: Array
var n := 0
var cm
var cam: Camera3D
var shots: Array = []
func _initialize() -> void:
	args = OS.get_cmdline_user_args()
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.18, 0.19, 0.24)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(1, 1, 1); e.ambient_light_energy = 0.7
	env.environment = e; root.add_child(env)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-35, 25, 0); l.light_energy = 0.9; root.add_child(l)
	cm = CharacterModel.new(); root.add_child(cm)
	cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [args[0], args[0]], true)
	cam = Camera3D.new(); root.add_child(cam); cam.make_current()
func _process(_d: float) -> bool:
	n += 1
	var sk: Skeleton3D = cm.skeleton
	var hb := sk.find_bone("Head")
	var head: Vector3 = (sk.global_transform * sk.get_bone_global_pose(hb)).origin
	if n == 1:
		for a in [0, 90, 180, 270]:
			shots.append({"n": "body_%d" % a, "yaw": a, "tgt": Vector3(0, head.y * 0.55, 0), "dist": head.y * 2.6, "fov": 30.0})
		for a in [0, 40, 90]:
			shots.append({"n": "head_%d" % a, "yaw": a, "tgt": head + Vector3(0, 0.04, 0), "dist": 0.9, "fov": 22.0})
	var k := (n - 4) / 4
	if n >= 4 and (n - 4) % 4 == 0 and k < shots.size():
		var s: Dictionary = shots[k]
		var y := deg_to_rad(float(s["yaw"]))
		cam.fov = s["fov"]
		cam.look_at_from_position((s["tgt"] as Vector3) + Vector3(sin(y), 0.05, cos(y)) * float(s["dist"]), s["tgt"], Vector3.UP)
	if n >= 7 and (n - 7) % 4 == 0:
		var i := (n - 7) / 4
		if i < shots.size():
			root.get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [args[1], args[0], shots[i]["n"]])
		if i >= shots.size() - 1:
			quit(); return true
	return false
