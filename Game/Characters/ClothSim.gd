extends RefCounted
## Simulação de tecido/cabelo em cadeias de ossos (Cape_*, Hair_back_*, Braid_*), só apresentação (não afeta a simulação de combate).
## Verlet em espaço de MUNDO com gravidade, amortecimento, mola até a pose da animação, restrição de comprimento e cone máximo
## em torno da direção animada (a capa não atravessa o corpo). Inércia vem do movimento do próprio personagem (andar, saltar,
## ser arremessado), então cair/saltar/ser golpeado balança o tecido sem nenhuma animação específica.
## Aplicada depois de PoseUtil.apply: define só a rotação local de cada osso da cadeia.
const GRAVITY := 9.0
const DT := 1.0 / 60.0
var sk: Skeleton3D
var chains: Array = []   # {bones:[idx], dir:[Vector3 local rest], len:[float], pos:[Vector3], prev:[Vector3], k, drag, cone}
var _ready_state := false
var garm_k := 0.08
var garm_drag := 0.25
var garm_cone := 50.0


static func _chain_names(sk: Skeleton3D, prefix: String) -> Array:
	var out := []
	for i in range(1, 9):
		var n := "%s%d" % [prefix, i]
		if sk.find_bone(n) >= 0:
			out.append(sk.find_bone(n))
		else:
			break
	return out


func setup(skel: Skeleton3D) -> void:
	sk = skel
	chains.clear()
	var specs_l: Array = [["Cape_", 0.060, 0.26, 38.0], ["Hair_back_", 0.080, 0.30, 28.0], ["Braid_", 0.080, 0.28, 34.0]]
	for gi in range(0, 16):   # roupas (ClothRig): casaco, saia, tabardo
		if sk.find_bone("Garm%d_1" % gi) >= 0:
			specs_l.append(["Garm%d_" % gi, garm_k, garm_drag, garm_cone])
	for hi in range(0, 4):   # cabelo longo (ClothRig.apply_hair)
		if sk.find_bone("HairR%d_1" % hi) >= 0:
			specs_l.append(["HairR%d_" % hi, 0.09, 0.30, 30.0])
	for spec in specs_l:
		var ids: Array = _chain_names(sk, spec[0])
		if ids.is_empty():
			continue
		var dirs := []
		var lens := []
		for j in ids.size():
			var g: Transform3D = sk.get_bone_global_rest(ids[j])
			var tail: Vector3
			if j + 1 < ids.size():
				tail = sk.get_bone_global_rest(ids[j + 1]).origin
			else:
				tail = g.origin + (g.origin - sk.get_bone_global_rest(ids[j - 1]).origin if j > 0 else Vector3(0, -0.1, 0))
			var v := tail - g.origin
			lens.append(maxf(v.length(), 0.02))
			dirs.append((g.basis.inverse() * v).normalized())
		chains.append({"bones": ids, "dir": dirs, "len": lens, "pos": [], "prev": [], "k": spec[1], "drag": spec[2], "cone": deg_to_rad(spec[3]), "qprev": {}})
	_ready_state = false


func step() -> void:
	if sk == null or chains.is_empty() or not sk.is_inside_tree():
		return
	var xf: Transform3D = sk.global_transform
	var sc: float = xf.basis.get_scale().x
	var inv := xf.affine_inverse()
	for ch in chains:
		var ids: Array = ch["bones"]
		var first: bool = ch["pos"].is_empty()
		for j in ids.size():
			var bi: int = ids[j]
			var par := sk.get_bone_parent(bi)
			var pg: Transform3D = sk.get_bone_global_pose(par) if par >= 0 else Transform3D.IDENTITY
			var rl: Transform3D = sk.get_bone_rest(bi)
			var base_basis: Basis = pg.basis * rl.basis                      # rotação animada sem simulação (espaço do modelo)
			var head_l: Vector3 = pg * rl.origin
			var head: Vector3 = xf * head_l
			var len_w: float = float(ch["len"][j]) * sc
			# direção da pose animada e ponto-alvo (mundo)
			var d_loc: Vector3 = ch["dir"][j]
			# d_loc foi medida na base GLOBAL de descanso; base_basis é essa base já com a pose do pai
			var anim_dir_m: Vector3 = (base_basis * d_loc).normalized()
			var anim_dir_w: Vector3 = (xf.basis * anim_dir_m).normalized()
			var target: Vector3 = head + anim_dir_w * len_w
			if first:
				ch["pos"].append(target)
				ch["prev"].append(target)
			var p: Vector3 = ch["pos"][j]
			var q: Vector3 = ch["prev"][j]
			if p.distance_to(target) > 3.0 * len_w + 0.5:   # teleporte (round novo, reposicionamento)
				p = target
				q = target
			var vel: Vector3 = (p - q) * (1.0 - float(ch["drag"]))
			if vel.length() > 0.35 * len_w:   # limita velocidade: sem chicotadas em teleporte/hitstop/arremesso
				vel = vel.normalized() * 0.35 * len_w
			var nxt: Vector3 = p + vel + Vector3(0, -GRAVITY * DT * DT, 0) * 1.0 + (target - p) * float(ch["k"])
			# comprimento e cone
			var dir_w := (nxt - head)
			if dir_w.length() < 0.0001:
				dir_w = anim_dir_w
			dir_w = dir_w.normalized()
			var ang := anim_dir_w.angle_to(dir_w)
			if ang > float(ch["cone"]):
				var axis := anim_dir_w.cross(dir_w)
				if axis.length() > 0.0001:
					dir_w = anim_dir_w.rotated(axis.normalized(), float(ch["cone"]))
			nxt = head + dir_w * len_w
			ch["prev"][j] = p
			ch["pos"][j] = nxt
			# rotação resultante: gira a direção animada até a simulada
			var dm: Vector3 = (xf.basis.inverse() * dir_w).normalized()
			var qrot := Quaternion(anim_dir_m, dm)
			var gb := Basis(qrot) * base_basis
			var lb: Basis = pg.basis.inverse() * gb
			var qn: Quaternion = lb.orthonormalized().get_rotation_quaternion()
			var qp: Dictionary = ch["qprev"]
			if qp.has(bi):
				qn = (qp[bi] as Quaternion).slerp(qn, 0.55)   # suaviza o jitter quadro a quadro
			qp[bi] = qn
			sk.set_bone_pose_rotation(bi, qn)
