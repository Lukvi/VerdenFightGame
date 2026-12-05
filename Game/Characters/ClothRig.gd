extends RefCounted
## Cria, em tempo de carga, cadeias de ossos de TECIDO (Garm<k>_1..n) para roupas que o modelo traz soldadas ao corpo:
## casaco do Razor, saia da Penélope, tabardo do Dan. Os ossos novos são filhos de Hips; os vértices que são ROUPA
## (longe das pernas, abaixo da cintura, dominados por Hips/Spine/Pernas) passam a ser pesados nesses ossos por setor
## angular x altura. Depois, ClothSim (verlet) balança as cadeias com inércia, pulo, golpe e vento.
## Só apresentação. Não mexe em pernas/torso/braços: vértices perto das pernas continuam com os pesos originais.
const RECIPES := {
	"razor":    {"n_sectors": 8, "segs": 3, "leg_r": 0.105, "margin": 0.05, "top": 0.00, "bottom": 0.12, "angle": [-1.0, -1.0], "k": 0.075, "drag": 0.22, "cone": 52.0},
	"penelope": {"n_sectors": 8, "segs": 3, "leg_r": 0.085, "margin": 0.05, "top": 0.02, "bottom": 0.15, "angle": [-1.0, -1.0], "k": 0.085, "drag": 0.26, "cone": 46.0},
	# tabardo frontal do Dan: só o setor da frente, perto do corpo
	"dan":      {"n_sectors": 3, "segs": 3, "leg_r": 0.0, "margin": 0.02, "top": 0.00, "bottom": 0.45, "angle": [20.0, 160.0], "front_z": 0.09, "k": 0.09, "drag": 0.28, "cone": 55.0, "x_max": 0.16},
}
# cabelo longo: cadeias HairR<k>_1..n (3 setores em X), vértices escolhidos pela cor do cabelo na textura (matiz/saturação)
const HAIR := {
	"penelope": {"xs": [-0.09, 0.0, 0.09], "segs": 4, "bottom": 0.93, "back": 0.06, "zmax": 0.0, "hue": [0.83, 0.02], "sat": 0.43, "val": 0.43, "k": 0.09, "drag": 0.30, "cone": 30.0},
}
const SOURCE := ["Hips", "Spine", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg"]


static func specs(fid: String) -> Dictionary:
	return RECIPES.get(fid, {})


static func apply_hair(model: Node, sk: Skeleton3D, fid: String, path: String) -> int:
	if not HAIR.has(fid):
		return 0
	var rec: Dictionary = HAIR[fid]
	var head := sk.find_bone("Head")
	if head < 0:
		return 0
	var hg: Vector3 = sk.get_bone_global_rest(head).origin
	var y_top: float = hg.y
	var y_bot: float = float(rec["bottom"])
	var segs: int = rec["segs"]
	var xs: Array = rec["xs"]
	var bone_idx: Array = []
	var seg_h := (y_top - y_bot) / float(segs)
	for s in xs.size():
		var row := []
		var parent := head
		for j in segs:
			var bi := sk.add_bone("HairR%d_%d" % [s, j + 1])
			sk.set_bone_parent(bi, parent)
			var g := Transform3D(Basis.IDENTITY, Vector3(float(xs[s]), y_top - float(j) * seg_h, hg.z - float(rec["back"])))
			var loc := sk.get_bone_global_rest(parent).affine_inverse() * g
			sk.set_bone_rest(bi, loc)
			sk.set_bone_pose_position(bi, loc.origin)
			sk.set_bone_pose_rotation(bi, loc.basis.get_rotation_quaternion())
			row.append(bi)
			parent = bi
		bone_idx.append(row)
	var im := _hair_image(path)
	if im == null:
		return 0
	var meshes: Array = []
	_collect(model, meshes)
	var count := 0
	for mi in meshes:
		count += _bake_hair(mi, im, sk, rec, y_top, y_bot, bone_idx, hg.z + float(rec.get("zmax", 0.0)))
	return count


static func _hair_image(path: String) -> Image:
	for ext in ["png", "jpg"]:
		var f: String = path.get_basename() + "_albedo." + str(ext)
		if FileAccess.file_exists(f):
			var im := Image.new()
			if im.load(f) == OK:
				return im
	return null


static func _bake_hair(mi: MeshInstance3D, im: Image, sk: Skeleton3D, rec: Dictionary, y_top: float, y_bot: float, bone_idx: Array, z_max: float) -> int:
	var skin: Skin = mi.skin
	var m: ArrayMesh = mi.mesh
	var bind_of := {}
	for row in bone_idx:
		for bi in row:
			skin.add_bind(bi, sk.get_bone_global_rest(bi).affine_inverse())
			bind_of[bi] = skin.get_bind_count() - 1
	var xs: Array = rec["xs"]
	var segs: int = rec["segs"]
	var surfaces: Array = []
	var changed := 0
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv = arr[Mesh.ARRAY_TEX_UV]
		var bi = arr[Mesh.ARRAY_BONES]
		var bw = arr[Mesh.ARRAY_WEIGHTS]
		if bi != null and bw != null and uv != null and v.size() > 0:
			var per: int = bi.size() / v.size()
			var iw := im.get_width()
			var ih := im.get_height()
			for i in v.size():
				var p: Vector3 = v[i]
				if p.y > y_top or p.y < y_bot - 0.02 or p.z > z_max:   # só o cabelo de trás; as mechas da frente ficam rígidas
					continue
				var c := im.get_pixel(clampi(int(uv[i].x * iw), 0, iw - 1), clampi(int(uv[i].y * ih), 0, ih - 1))
				var hue_ok: bool = c.h >= float(rec["hue"][0]) or c.h <= float(rec["hue"][1])
				if not (hue_ok and c.s > float(rec["sat"]) and c.v > float(rec["val"])):
					continue
				var t := clampf((y_top - p.y) / maxf(y_top - y_bot, 0.001), 0.0, 0.999) * float(segs)
				var b := smoothstep(0.0, 0.5, t / float(segs) * 1.0) * 1.0
				if b <= 0.02:
					continue
				var cand: Array = []
				for sidx in xs.size():
					var wx := maxf(0.0, 1.0 - absf(p.x - float(xs[sidx])) / 0.09)
					if wx <= 0.0:
						continue
					for j in segs:
						var wj := maxf(0.0, 1.0 - absf(t - (float(j) + 0.5)))
						if wj > 0.0:
							cand.append([bind_of[bone_idx[sidx][j]], wx * wj])
				if cand.is_empty():
					continue
				var tot := 0.0
				for c2 in cand:
					tot += c2[1]
				var order: Array = []
				for c2 in cand:
					order.append([c2[0], c2[1] / tot * b])
				for k in per:
					if bw[i * per + k] > 0.0:
						order.append([int(bi[i * per + k]), float(bw[i * per + k]) * (1.0 - b)])
				order.sort_custom(func(a, b2): return a[1] > b2[1])
				if order.size() > per:
					order.resize(per)
				var tt := 0.0
				for c3 in order:
					tt += c3[1]
				for k in per:
					bi[i * per + k] = 0
					bw[i * per + k] = 0.0
				for k in order.size():
					bi[i * per + k] = int(order[k][0])
					bw[i * per + k] = float(order[k][1]) / tt
				changed += 1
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
	return changed


static func apply(model: Node, sk: Skeleton3D, fid: String) -> int:
	if not RECIPES.has(fid):
		return 0
	var rec: Dictionary = RECIPES[fid]
	var hips := sk.find_bone("Hips")
	if hips < 0:
		return 0
	var ns: int = rec["n_sectors"]
	var segs: int = rec["segs"]
	var hy: float = sk.get_bone_global_rest(hips).origin.y + float(rec["top"])
	var ank := maxf(sk.get_bone_global_rest(sk.find_bone("LeftFoot")).origin.y, 0.02)
	var yb: float = ank + float(rec["bottom"])
	if fid == "dan":
		yb = hy - float(rec["bottom"])
	var cxz := Vector2(sk.get_bone_global_rest(hips).origin.x, sk.get_bone_global_rest(hips).origin.z)
	var ang_lo := -PI
	var span := TAU
	var sector_c: Array = []
	if rec["angle"][0] >= 0.0:
		ang_lo = deg_to_rad(float(rec["angle"][0]))
		span = deg_to_rad(float(rec["angle"][1])) - ang_lo
		for s in ns:
			sector_c.append(ang_lo + span * (float(s) / float(maxi(ns - 1, 1))))
	else:
		for s in ns:
			sector_c.append(-PI + TAU * (float(s) / float(ns)))
	var sw: float = (span / float(maxi(ns - 1, 1))) if rec["angle"][0] >= 0.0 else (TAU / float(ns))
	# ossos
	var bone_idx: Array = []   # [s][j]
	var seg_h := (hy - yb) / float(segs)
	for s in ns:
		var row := []
		var parent := hips
		var rr := 0.10 if fid != "dan" else 0.06
		for j in segs:
			var nm := "Garm%d_%d" % [s, j + 1]
			var bi := sk.add_bone(nm)
			sk.set_bone_parent(bi, parent)
			var head := Vector3(cxz.x + cos(sector_c[s]) * rr, hy - float(j) * seg_h, cxz.y + sin(sector_c[s]) * rr)
			var g := Transform3D(Basis.IDENTITY, head)
			var pg: Transform3D = sk.get_bone_global_rest(parent)
			var loc := pg.affine_inverse() * g
			sk.set_bone_rest(bi, loc)
			sk.set_bone_pose_position(bi, loc.origin)
			sk.set_bone_pose_rotation(bi, loc.basis.get_rotation_quaternion())
			row.append(bi)
			parent = bi
		bone_idx.append(row)
	# cápsulas das pernas
	var caps: Array = []
	for side in ["Left", "Right"]:
		var pts := []
		for nme in ["UpperLeg", "LowerLeg", "Foot"]:
			pts.append(sk.get_bone_global_rest(sk.find_bone(side + nme)).origin)
		caps.append([pts[0], pts[1]])
		caps.append([pts[1], pts[2]])
	var src: Array = []
	for nme in SOURCE:
		var b := sk.find_bone(nme)
		if b >= 0:
			src.append(b)
	var count := 0
	var meshes: Array = []
	_collect(model, meshes)
	for mi in meshes:
		count += _bake(mi, sk, rec, hy, yb, cxz, sector_c, sw, segs, bone_idx, caps, src)
	return count


static func _bind_of(skin: Skin, sk: Skeleton3D, bone: int) -> int:
	for i in skin.get_bind_count():
		var b := skin.get_bind_bone(i)
		if b < 0 and skin.get_bind_name(i) != "":
			b = sk.find_bone(skin.get_bind_name(i))
		if b == bone:
			return i
	return -1


static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _bake(mi: MeshInstance3D, sk: Skeleton3D, rec: Dictionary, hy: float, yb: float, cxz: Vector2, sector_c: Array, sw: float, segs: int, bone_idx: Array, caps: Array, src: Array) -> int:
	var skin: Skin = mi.skin
	var m: ArrayMesh = mi.mesh
	# novos binds (um por osso novo); índices de bind são o que a malha referencia
	var bind_of := {}
	for row in bone_idx:
		for bi in row:
			skin.add_bind(bi, sk.get_bone_global_rest(bi).affine_inverse())
			bind_of[bi] = skin.get_bind_count() - 1
	var src_bind: Array = []
	for b in src:
		src_bind.append(_bind_of(skin, sk, b))
	var surfaces: Array = []
	var changed := 0
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bi = arr[Mesh.ARRAY_BONES]
		var bw = arr[Mesh.ARRAY_WEIGHTS]
		if bi != null and bw != null and v.size() > 0:
			var per: int = bi.size() / v.size()
			for i in v.size():
				var p: Vector3 = v[i]
				if p.y > hy or p.y < yb - 0.02:
					continue
				var dom := 0.0
				for k in per:
					if int(bi[i * per + k]) in src_bind:
						dom += bw[i * per + k]
				if dom < 0.6:
					continue
				var dx := p.x - cxz.x
				var dz := p.z - cxz.y
				if rec.has("x_max") and absf(dx) > float(rec["x_max"]):
					continue
				if rec.has("front_z") and dz < float(rec["front_z"]):
					continue
				var th := atan2(dz, dx)
				if rec["angle"][0] >= 0.0 and (th < deg_to_rad(float(rec["angle"][0])) - 0.05 or th > deg_to_rad(float(rec["angle"][1])) + 0.05):
					continue
				# distância às pernas
				var dmin := 9.0
				for c in caps:
					dmin = minf(dmin, _seg_dist(p, c[0], c[1]))
				var mk := 1.0
				if float(rec["leg_r"]) > 0.0:
					mk = smoothstep(float(rec["leg_r"]), float(rec["leg_r"]) + float(rec["margin"]), dmin)
				if mk < 0.5:
					continue
				# pesos: setor x altura
				var t := clampf((hy - p.y) / maxf(hy - yb, 0.001), 0.0, 0.999) * float(segs)
				var cand: Array = []   # [bone_bind, w]
				for sidx in sector_c.size():
					var dth := absf(wrapf(th - float(sector_c[sidx]), -PI, PI))
					var wsct := maxf(0.0, 1.0 - dth / sw)
					if wsct <= 0.0:
						continue
					for j in segs:
						var wj := maxf(0.0, 1.0 - absf(t - (float(j) + 0.5)))
						if wj <= 0.0:
							continue
						cand.append([bind_of[bone_idx[sidx][j]], wsct * wj])
				if cand.is_empty():
					continue
				cand.sort_custom(func(a, b): return a[1] > b[1])
				if cand.size() > 4:
					cand.resize(4)
				# parte alta do tecido continua presa ao quadril (mistura suave)
				var hip_w := clampf(1.0 - t * 1.4, 0.0, 1.0) * 0.8
				var tot := hip_w
				for c2 in cand:
					tot += c2[1]
				if tot <= 0.0001:
					continue
				var sbind: int = src_bind[0]
				var use_hip := hip_w > 0.05 and cand.size() < per
				var n_out := 0
				for k in per:
					bi[i * per + k] = 0
					bw[i * per + k] = 0.0
				var order: Array = cand.duplicate()
				if use_hip:
					order.append([sbind, hip_w])
					order.sort_custom(func(a, b): return a[1] > b[1])
					if order.size() > per:
						order.resize(per)
				var tt := 0.0
				for c3 in order:
					tt += c3[1]
				for c3 in order:
					if n_out >= per:
						break
					bi[i * per + n_out] = int(c3[0])
					bw[i * per + n_out] = float(c3[1]) / tt
					n_out += 1
				changed += 1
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
	return changed


static func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh and (n as MeshInstance3D).skin != null:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)
