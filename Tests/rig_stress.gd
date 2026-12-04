extends SceneTree
## Mede torção/ângulo extremos dos ossos de membros em todos os clipes mapeados. Uso: -- [ids...]
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const KinemIQ = preload("res://Game/Characters/KinemIQ.gd")
const LIMBS := ["LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "Spine", "Neck", "Head"]
func _twist(q: Quaternion, axis: Vector3) -> float:
	var v := Vector3(q.x, q.y, q.z)
	var p := axis * v.dot(axis)
	var tw := Quaternion(p.x, p.y, p.z, q.w)
	if tw.length() < 1e-6: return 0.0
	tw = tw.normalized()
	var ang := 2.0 * atan2(Vector3(tw.x, tw.y, tw.z).dot(axis), tw.w)
	return absf(wrapf(ang, -PI, PI))
func _initialize() -> void:
	var ids: Array = OS.get_cmdline_user_args()
	if ids.is_empty(): ids = ["trinity", "dan", "marie", "lena", "hethepheres"]
	for id in ids:
		var cm = CharacterModel.new(); root.add_child(cm)
		cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [id, id], true)
		var sk: Skeleton3D = cm.skeleton
		var clips := {}
		for k in KinemIQ.MAP.get(id, {}):
			var e = KinemIQ.MAP[id][k]
			if e is Dictionary and e.has("clip"): clips[e["clip"]] = true
		var worst := {}
		for c in clips:
			var ln: float = KinemIQ.length(id, c)
			if ln <= 0.0: continue
			for f in 12:
				var r := KinemIQ.sample(id, c, ln * f / 11.0, false)
				cm.pose(r["deltas"], r["offsets"])
				for b in LIMBS:
					var bi := sk.find_bone(b)
					if bi < 0: continue
					var rel: Quaternion = sk.get_bone_rest(bi).basis.get_rotation_quaternion().inverse() * sk.get_bone_pose_rotation(bi)
					var ch := -1
					for cc in sk.get_bone_children(bi): ch = cc
					var axis := Vector3.UP
					if ch >= 0: axis = sk.get_bone_rest(ch).origin.normalized()
					var tw := rad_to_deg(_twist(rel, axis))
					var ang := rad_to_deg(rel.get_angle())
					var key: String = b
					if not worst.has(key) or tw > worst[key]["tw"]:
						worst[key] = {"tw": tw, "ang": ang, "clip": c}
		var line := ""
		for b in LIMBS:
			if worst.has(b): line += " %s:%d°(%s)" % [b, int(worst[b]["tw"]), worst[b]["clip"]]
		print("STRESS ", id, line)
		cm.queue_free()
	quit()
