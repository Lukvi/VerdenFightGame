extends SceneTree
## IA contra IA (headless): detecta quadros em que o esqueleto fica na pose de descanso (T/A-pose). Uso: -- <p1> <p2> [quadros]
var scene
var n := 0
var a: Array
var flagged := {}
var total := 0
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	scene = (load("res://Game/Combat/FightScene3D.gd")).new()
	scene.ids = [a[0], a[1]]
	scene.cpu_cfg = [2, 2]
	root.add_child(scene)
func _dev(sk: Skeleton3D) -> float:
	var s := 0.0
	for nme in ["RightUpperArm", "LeftUpperArm", "RightUpperLeg", "LeftUpperLeg", "Spine"]:
		var i := sk.find_bone(nme)
		var q := sk.get_bone_pose_rotation(i)
		var r := sk.get_bone_rest(i).basis.get_rotation_quaternion()
		s += q.angle_to(r)
	return s
func _physics_process(_dt: float) -> bool:
	n += 1
	for i in 2:
		var v = scene.views[i]
		var d := _dev(v.cm.skeleton)
		total += 1
		if d < 0.02:
			var k := "p%d state=%s clip=%s" % [i, scene.sim.f[i].state, v.clip]
			flagged[k] = flagged.get(k, 0) + 1
	if n >= (int(a[2]) if a.size() > 2 else 4000):
		print("TPOSE quadros=", total, " marcados=", flagged)
		return true
	return false
