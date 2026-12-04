extends RefCounted
## Refaz o REPOUSO dos antebraços de um modelo cuja malha foi gerada com os antebraços para frente enquanto o esqueleto-padrão
## (usado pelos retargets de animação) tem os antebraços descendo. Sem isso, toda animação dobrava o cotovelo no lugar
## errado e a malha esticava ("rig distorcido"). Receita medida na malha (Tools: eixo principal dos vértices do antebraço):
## 1) o osso LowerArm vai para o cotovelo real da malha; 2) a Hand vai para o punho na direção padrão do esqueleto;
## 3) os vértices dos antebraços/mãos são girados em torno do cotovelo para essa direção (mistura pelos pesos);
## 4) bind pose do skin atualizado, de modo que a malha em repouso == esqueleto em repouso.
const RECIPES := {
	"hethepheres": {
		# medidas na malha (lado esquerdo, x>0; o direito é espelhado em x): ombro, cotovelo, punho e ponta da mão
		"shoulder": Vector3(0.104, 1.189, 0.0),
		"elbow": Vector3(0.285, 1.0, -0.075),
		"wrist": Vector3(0.452, 1.123, 0.185),
		"tip": Vector3(0.508, 1.149, 0.269),
		"upper_r": 0.10, "fore_r": 0.11,   # raios das cápsulas de reatribuição de pesos
		# a malha de origem tem braços/antebraços ~1.5x longos demais (aspecto "esticado"): encurta ao longo do eixo
		"upper_len": 0.80, "fore_len": 0.58,
		"upper_thick": 1.10, "fore_thick": 1.30,   # massa muscular (build bruta)
	},
	"razor": {
		# medidas na malha (Godot, lado esquerdo x>0): braço para fora e antebraço para frente; mangas/luva com pesos errados
		"shoulder": Vector3(0.17, 1.27, 0.03),
		"elbow": Vector3(0.27, 1.06, 0.10),
		"wrist": Vector3(0.46, 1.20, 0.22),
		"tip": Vector3(0.58, 1.215, 0.25),
		"upper_r": 0.12, "fore_r": 0.15,
		"upper_len": 0.82, "fore_len": 0.50,
		"upper_thick": 1.0, "fore_thick": 1.0,
	},
}


static func apply(model: Node, skeleton: Skeleton3D, fid: String) -> void:
	if not RECIPES.has(fid):
		return
	var meshes: Array = []
	_collect(model, meshes)
	var rec: Dictionary = RECIPES[fid]
	for side in [1.0, -1.0]:
		var pre := "Left" if side > 0 else "Right"
		var ua := skeleton.find_bone(pre + "UpperArm")
		var lo := skeleton.find_bone(pre + "LowerArm")
		var ha := skeleton.find_bone(pre + "Hand")
		if ua < 0 or lo < 0 or ha < 0:
			continue
		var sx := Vector3(side, 1, 1)
		var sh: Vector3 = rec["shoulder"] * sx
		var e: Vector3 = rec["elbow"] * sx
		var w: Vector3 = rec["wrist"] * sx
		var g_ua := skeleton.get_bone_global_rest(ua)
		var g_lo := skeleton.get_bone_global_rest(lo)
		var g_ha := skeleton.get_bone_global_rest(ha)
		# direções do esqueleto-padrão (o que as animações assumem no repouso)
		var du := (g_lo.origin - g_ua.origin).normalized()
		var df := (g_ha.origin - g_lo.origin).normalized()
		var au := (e - sh).normalized()
		var r_u := Basis(Quaternion(au, du))
		var e2 := sh + r_u * (e - sh)
		var af := (r_u * (w - e)).normalized()
		var r_f := Basis(Quaternion(af, df))
		var flen := (w - e).length()
		var lu := (e - sh).length()
		var ku: float = rec.get("upper_len", 1.0)
		var kf: float = rec.get("fore_len", 1.0)
		var e2c := sh + du * lu * ku
		for mi in meshes:
			_reweight(mi, skeleton, rec, side, lo, ua)
			_bake_mesh(mi, {"sh": sh, "r_u": r_u, "du": du, "lu": lu, "ku": ku, "e2": e2, "e2c": e2c, "r_f": r_f, "df": df, "flen": flen, "kf": kf,
				"ut": float(rec.get("upper_thick", 1.0)), "ft": float(rec.get("fore_thick", 1.0))}, [ua, lo, ha], [lo, ha])
		_set_global(skeleton, lo, Transform3D(g_lo.basis, e2c))
		_set_global(skeleton, ha, Transform3D(g_ha.basis, e2c + df * flen * kf))
		for mi in meshes:
			_update_bind(mi, skeleton, [lo, ha])


static func _set_global(sk: Skeleton3D, bone: int, g: Transform3D) -> void:
	var p := sk.get_bone_parent(bone)
	var loc := g if p < 0 else sk.get_bone_global_rest(p).affine_inverse() * g
	# filhos mantêm a posição global
	var kids: Array = []
	for i in sk.get_bone_count():
		if sk.get_bone_parent(i) == bone:
			kids.append([i, sk.get_bone_global_rest(i)])
	sk.set_bone_rest(bone, loc)
	sk.set_bone_pose_position(bone, loc.origin)
	sk.set_bone_pose_rotation(bone, loc.basis.get_rotation_quaternion())
	sk.set_bone_pose_scale(bone, loc.basis.get_scale())
	for k in kids:
		var kl := g.affine_inverse() * (k[1] as Transform3D)
		sk.set_bone_rest(k[0], kl)
		sk.set_bone_pose_position(k[0], kl.origin)
		sk.set_bone_pose_rotation(k[0], kl.basis.get_rotation_quaternion())
		sk.set_bone_pose_scale(k[0], kl.basis.get_scale())


static func _update_bind(mi: MeshInstance3D, sk: Skeleton3D, bones: Array) -> void:
	var skin: Skin = mi.skin
	if skin == null:
		return
	for i in skin.get_bind_count():
		var bi := skin.get_bind_bone(i)
		if bi < 0 and skin.get_bind_name(i) != "":
			bi = sk.find_bone(skin.get_bind_name(i))
		if bi in bones:
			skin.set_bind_pose(i, sk.get_bone_global_rest(bi).affine_inverse())


static func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh and (n as MeshInstance3D).skin != null:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)


static func _bake_mesh(mi: MeshInstance3D, c: Dictionary, arm_bones: Array, fore_bones: Array) -> void:
	var m: ArrayMesh = mi.mesh
	var sh: Vector3 = c["sh"]
	var r_u: Basis = c["r_u"]
	var du: Vector3 = c["du"]
	var lu: float = c["lu"]
	var ku: float = c["ku"]
	var e2: Vector3 = c["e2"]
	var e2c: Vector3 = c["e2c"]
	var r_f: Basis = c["r_f"]
	var df: Vector3 = c["df"]
	var flen: float = c["flen"]
	var kf: float = c["kf"]
	var ut: float = c["ut"]
	var ft: float = c["ft"]
	var surfaces: Array = []
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nr = arr[Mesh.ARRAY_NORMAL]
		var bi = arr[Mesh.ARRAY_BONES]
		var bw = arr[Mesh.ARRAY_WEIGHTS]
		if bi != null and bw != null and v.size() > 0:
			var per: int = bi.size() / v.size()
			for i in v.size():
				var wa := 0.0
				var wf := 0.0
				for k in per:
					var bk := int(bi[i * per + k])
					if bk in arm_bones:
						wa += bw[i * per + k]
					if bk in fore_bones:
						wf += bw[i * per + k]
				if wa <= 0.0:
					continue
				wa = minf(wa, 1.0)
				wf = minf(wf, 1.0)
				var p: Vector3 = v[i]
				# 1) braço para a direção padrão do esqueleto
				var p1 := p.lerp(sh + r_u * (p - sh), wa)
				# 2) braço encurtado ao longo do eixo (e tudo que está depois do cotovelo acompanha)
				var q := (p1 - sh).dot(du)
				var dq := (minf(q, lu) * (ku - 1.0)) if q > 0.0 else 0.0
				p1 += du * dq * wa
				# espessura do braço (massa)
				var perp_u := (p1 - sh) - du * (p1 - sh).dot(du)
				p1 += perp_u * (ut - 1.0) * wa * (1.0 - wf)
				# 3) antebraço para a direção padrão, em torno do cotovelo já encurtado
				var p2 := p1.lerp(e2c + r_f * (p1 - e2c), wf)
				# 4) antebraço encurtado + mais grosso
				var q2 := (p2 - e2c).dot(df)
				var dq2 := (minf(q2, flen) * (kf - 1.0)) if q2 > 0.0 else 0.0
				p2 += df * dq2 * wf
				var perp := (p2 - e2c) - df * (p2 - e2c).dot(df)
				p2 += perp * (ft - 1.0) * wf * smoothstep(0.0, 0.25 * flen * kf, q2)
				v[i] = p2
				if nr != null:
					var n: Vector3 = nr[i]
					var n1 := n.lerp(r_u * n, wa)
					nr[i] = n1.lerp(r_f * n1, wf).normalized()
			arr[Mesh.ARRAY_VERTEX] = v
			if nr != null:
				arr[Mesh.ARRAY_NORMAL] = nr
		surfaces.append([arr, m.surface_get_material(s), m.surface_get_name(s)])
	m.clear_surfaces()
	for ent in surfaces:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ent[0])
		var idx := m.get_surface_count() - 1
		m.surface_set_material(idx, ent[1])
		if String(ent[2]) != "":
			m.surface_set_name(idx, ent[2])


## Os antebraços/mãos/mangas da malha estavam pesados em Chest/Cape (não seguiam o braço). Reatribui por cápsula.
static func _reweight(mi: MeshInstance3D, sk: Skeleton3D, rec: Dictionary, side: float, lo: int, ua: int) -> void:
	var m: ArrayMesh = mi.mesh
	var steal: Array = []
	for nme in ["Chest", "Spine", "Cape_1", "Cape_2", "Cape_3", "LeftShoulder", "RightShoulder", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand"]:
		var bi := sk.find_bone(nme)
		if bi >= 0:
			steal.append(bi)
	var sx := Vector3(side, 1, 1)
	var e: Vector3 = rec["elbow"] * sx
	var tip: Vector3 = rec["tip"] * sx
	var sh: Vector3 = rec["shoulder"] * sx
	var fr: float = rec["fore_r"]
	var ur: float = rec["upper_r"]
	var surfaces: Array = []
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bi = arr[Mesh.ARRAY_BONES]
		var bw = arr[Mesh.ARRAY_WEIGHTS]
		if bi != null and bw != null:
			var per: int = bi.size() / v.size()
			for i in v.size():
				var p := v[i]
				# domínio atual: só mexe em vértices dominados por tronco/capa/braço
				var dom := -1
				var dw := 0.0
				for k in per:
					if bw[i * per + k] > dw:
						dw = bw[i * per + k]
						dom = int(bi[i * per + k])
				if not (dom in steal):
					continue
				var wl := 0.0
				var wu := 0.0
				# antebraço (cotovelo -> ponta da mão)
				var ab := tip - e
				var t := clampf((p - e).dot(ab) / ab.length_squared(), 0.0, 1.2)
				var d := (p - (e + ab * minf(t, 1.0))).length()
				if t > 0.0 and d < fr:
					wl = smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(fr * 0.75, fr, d))
				# braço (ombro -> cotovelo)
				var ab2 := e - sh
				var t2 := clampf((p - sh).dot(ab2) / ab2.length_squared(), 0.0, 1.0)
				var d2 := (p - (sh + ab2 * t2)).length()
				if d2 < ur and t2 > 0.12 and wl < 1.0:
					wu = smoothstep(0.12, 0.35, t2) * (1.0 - smoothstep(ur * 0.75, ur, d2))
				if wl <= 0.0 and wu <= 0.0:
					continue
				var keep := maxf(0.0, 1.0 - wl - wu)
				var slots: Dictionary = {}
				for k in per:
					var wv: float = bw[i * per + k] * keep
					if wv > 0.0:
						slots[int(bi[i * per + k])] = slots.get(int(bi[i * per + k]), 0.0) + wv
				if wl > 0.0:
					slots[lo] = slots.get(lo, 0.0) + wl
				if wu > 0.0:
					slots[ua] = slots.get(ua, 0.0) + wu
				var keys := slots.keys()
				keys.sort_custom(func(a, b): return slots[a] > slots[b])
				var tot := 0.0
				for k in mini(per, keys.size()):
					tot += slots[keys[k]]
				for k in per:
					if k < keys.size():
						bi[i * per + k] = keys[k]
						bw[i * per + k] = slots[keys[k]] / tot
					else:
						bi[i * per + k] = 0
						bw[i * per + k] = 0.0
			arr[Mesh.ARRAY_BONES] = bi
			arr[Mesh.ARRAY_WEIGHTS] = bw
		surfaces.append([arr, m.surface_get_material(s), m.surface_get_name(s)])
	m.clear_surfaces()
	for ent in surfaces:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ent[0])
		var idx := m.get_surface_count() - 1
		m.surface_set_material(idx, ent[1])
		if String(ent[2]) != "":
			m.surface_set_name(idx, ent[2])
