extends RefCounted
## Poses estáticas de referência (Etapa 2). Animações completas: Etapa 3.
const PoseUtil = preload("res://Game/Characters/PoseUtil.gd")

## Guarda de luta. Direções (modelo olha +Z): rotação em X negativa leva membros para frente.
static func combat_stance(style: String) -> Dictionary:
	var d := {
		"Hips": PoseUtil.eul(-6, -28, 0),
		"Spine": PoseUtil.eul(-4, -6, 0),
		"Chest": PoseUtil.eul(-4, -10, 0),
		"Head": PoseUtil.eul(2, 24, 0),
		"LeftUpperLeg": PoseUtil.eul(-22, 10, -8),
		"LeftLowerLeg": PoseUtil.eul(8, 10, -4),
		"LeftFoot": PoseUtil.eul(-12, 10, 0),
		"RightUpperLeg": PoseUtil.eul(16, -14, 8),
		"RightLowerLeg": PoseUtil.eul(40, -14, 4),
		"RightFoot": PoseUtil.eul(-10, -10, 0),
	}
	if style == "sword":
		d["RightUpperArm"] = PoseUtil.eul(-42, -8, 14)
		d["RightLowerArm"] = PoseUtil.eul(-108, -4, 4)
		d["RightHand"] = PoseUtil.eul(-24, 0, 0)
		d["LeftUpperArm"] = PoseUtil.eul(-30, 10, -22)
		d["LeftLowerArm"] = PoseUtil.eul(-132, 10, -8)
		d["LeftHand"] = PoseUtil.eul(-60, 0, 0)
	else:  # punhos
		d["RightUpperArm"] = PoseUtil.eul(-34, 0, 16)
		d["RightLowerArm"] = PoseUtil.eul(-150, 0, 22)
		d["RightHand"] = PoseUtil.eul(-90, 0, 0)
		d["LeftUpperArm"] = PoseUtil.eul(-36, 10, -20)
		d["LeftLowerArm"] = PoseUtil.eul(-146, 10, -22)
		d["LeftHand"] = PoseUtil.eul(-90, 0, 0)
	return d


static func combat_offsets() -> Dictionary:
	return {"Hips": Vector3(0, -0.13, 0.04)}
