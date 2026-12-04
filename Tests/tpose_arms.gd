extends SceneTree
## Detector de "T-pose de braços" em todos os clipes da galeria/menu para todos os personagens. Uso: -- [ids...]
func _arms_t(sk: Skeleton3D) -> bool:
	## "pose de descanso": desvio total dos ossos principais contra o descanso do esqueleto
	var s := 0.0
	for nme in ["RightUpperArm", "LeftUpperArm", "RightLowerArm", "LeftLowerArm", "RightUpperLeg", "LeftUpperLeg", "Spine"]:
		var i := sk.find_bone(nme)
		if i < 0: continue
		s += sk.get_bone_pose_rotation(i).angle_to(sk.get_bone_rest(i).basis.get_rotation_quaternion())
	return s < 0.05
func _initialize() -> void:
	var ids: Array = OS.get_cmdline_user_args()
	if ids.is_empty(): ids = ["trinity", "dan", "marie", "lena", "hethepheres"]
	var MS = load("res://Game/UI/MenuScene.gd")
	var PM = load("res://Game/Combat/PresentationMap.gd")
	var bad := {}
	var tot := 0
	for id in ids:
		var dj = JSON.parse_string(FileAccess.get_file_as_string("res://Game/Data/Characters/%s.json" % id)) if FileAccess.file_exists("res://Game/Data/Characters/%s.json" % id) else {}
		var sf = MS.ShowFighter.new()
		root.add_child(sf)
		sf.setup(id, dj if dj is Dictionary else {})
		print("TARMS sanidade (descanso, deve ser true) ", id, " ", _arms_t(sf.cm.skeleton))
		for c in PM.CLIPS:
			sf.clip = c
			for pr in [0.1, 0.5, 0.9]:
				sf.t = 0.0
				sf.tick(0.2, pr)
				tot += 1
				if _arms_t(sf.cm.skeleton):
					bad["%s/%s" % [id, c]] = bad.get("%s/%s" % [id, c], 0) + 1
		sf.queue_free()
	print("TARMS total=", tot, " T-pose=", bad)
	quit()
