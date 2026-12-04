extends RefCounted
## Poses por rotação GLOBAL de ossos (espaço do modelo). Independe da orientação local dos ossos,
## então vale para qualquer modelo que siga os nomes do esqueleto padrão. Base das animações da Etapa 3.

## deltas: {nome_do_osso: Basis}  (rotação global aplicada sobre a rotação de descanso global)
## offsets: {nome_do_osso: Vector3} deslocamento em espaço do modelo (ex.: Hips)
static func apply(skel: Skeleton3D, deltas: Dictionary, offsets := {}, limit_twist := false) -> void:
	var order := _order(skel)
	for i in order:
		var name := skel.get_bone_name(i)
		var parent := skel.get_bone_parent(i)
		var rest_local: Transform3D = skel.get_bone_rest(i)
		var parent_pose := Transform3D.IDENTITY
		if parent >= 0:
			parent_pose = skel.get_bone_global_pose(parent)
		var pose_local := rest_local
		if deltas.has(name):
			var rest_global: Transform3D = skel.get_bone_global_rest(i)
			var desired: Basis = (deltas[name] as Basis) * rest_global.basis
			var local_basis: Basis = parent_pose.basis.inverse() * desired
			if limit_twist and TWIST_LIMIT.has(name):
				local_basis = _limit_twist(skel, i, rest_local.basis, local_basis.orthonormalized(), float(TWIST_LIMIT[name]))
			pose_local = Transform3D(local_basis.orthonormalized(), rest_local.origin)
		if offsets.has(name):
			var off: Vector3 = offsets[name]
			var local_off: Vector3 = parent_pose.basis.inverse() * off
			pose_local.origin += local_off
		skel.set_bone_pose_position(i, pose_local.origin)
		skel.set_bone_pose_rotation(i, pose_local.basis.get_rotation_quaternion())
		skel.set_bone_pose_scale(i, Vector3.ONE)


## Torção máxima (graus) em torno do eixo do osso. Clipes retargetados trazem torções de 60–120° em coluna/pescoço/cabeça
## que "embrulham" a malha (candy wrapper) — o limite mantém a pose, tirando só o excesso de torção.
const TWIST_LIMIT := {"Spine": 32.0, "Chest": 30.0, "UpperChest": 30.0, "Neck": 28.0, "Head": 38.0,
	"LeftUpperArm": 70.0, "RightUpperArm": 70.0, "LeftLowerArm": 55.0, "RightLowerArm": 55.0,
	"LeftUpperLeg": 55.0, "RightUpperLeg": 55.0}


static func _limit_twist(skel: Skeleton3D, bone: int, rest_basis: Basis, local_basis: Basis, max_deg: float) -> Basis:
	var axis := Vector3.UP
	var kids := skel.get_bone_children(bone)
	if kids.size() > 0:
		var best := Vector3.ZERO
		for c in kids:
			var o: Vector3 = skel.get_bone_rest(c).origin
			if o.length() > best.length():
				best = o
		if best.length() > 1e-5:
			axis = best.normalized()
	var rel: Quaternion = rest_basis.get_rotation_quaternion().inverse() * local_basis.get_rotation_quaternion()
	var v := Vector3(rel.x, rel.y, rel.z)
	var p := axis * v.dot(axis)
	var tw := Quaternion(p.x, p.y, p.z, rel.w)
	if tw.length() < 1e-6:
		return local_basis
	tw = tw.normalized()
	var ang := wrapf(2.0 * atan2(Vector3(tw.x, tw.y, tw.z).dot(axis), tw.w), -PI, PI)
	var lim := deg_to_rad(max_deg)
	if absf(ang) <= lim:
		return local_basis
	var swing: Quaternion = rel * tw.inverse()
	var tw2 := Quaternion(axis, signf(ang) * lim)
	return Basis(rest_basis.get_rotation_quaternion() * swing * tw2)


static func reset(skel: Skeleton3D) -> void:
	for i in skel.get_bone_count():
		skel.set_bone_pose_position(i, skel.get_bone_rest(i).origin)
		skel.set_bone_pose_rotation(i, skel.get_bone_rest(i).basis.get_rotation_quaternion())
		skel.set_bone_pose_scale(i, Vector3.ONE)


static func _order(skel: Skeleton3D) -> Array:
	var out: Array = []
	var seen := {}
	var pending := range(skel.get_bone_count())
	while pending.size() > 0:
		var next: Array = []
		for i in pending:
			var p := skel.get_bone_parent(i)
			if p < 0 or seen.has(p):
				out.append(i)
				seen[i] = true
			else:
				next.append(i)
		if next.size() == pending.size():
			break
		pending = next
	return out


## Rotação global por eixos (graus): ordem Y * X * Z.
static func eul(x: float, y := 0.0, z := 0.0) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(y)) * Basis(Vector3.RIGHT, deg_to_rad(x)) * Basis(Vector3.BACK, deg_to_rad(z))
