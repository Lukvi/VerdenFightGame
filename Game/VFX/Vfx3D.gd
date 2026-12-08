extends Node3D
const NewCharFx = preload("res://Game/VFX/NewCharFx.gd")
## Efeitos visuais 3D por código (sem texturas externas): anéis, arcos, faíscas, poeira, vapor, água, projéteis.
## Tudo é avançado manualmente por tick() (60 Hz), então funciona igual em captura de tela e em build exportado.
## Origem: CRIAÇÃO ORIGINAL (visual). Cores e formas seguem a identidade de cada personagem (ver Propostas 01-03).

const FlipShader = preload("res://Game/VFX/flipbook.gdshader")
const TexUtil = preload("res://Game/Core/TexUtil.gd")
const VFX_DIR := "res://Assets/VFX/"
static var _man: Dictionary = {}
static var _tex := {}
var items: Array = []     ## {node, t, life, upd: Callable}
var proj_nodes := {}      ## id(projétil dict) -> Node3D
var trail_pts := [[], []]
var trail_mesh: Array = []


static func mat(c: Color, additive := true, unshaded := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


## Crescente (arco de torus achatado) no plano XY, abrindo para +X.
static func crescent_mesh(r_out: float, r_in_shift: float, half_deg: float, seg := 20) -> ArrayMesh:
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in seg + 1:
		var a := deg_to_rad(lerpf(-half_deg, half_deg, float(i) / float(seg)))
		var out := Vector3(cos(a) * r_out, sin(a) * r_out, 0)
		var inn := Vector3(cos(a) * r_out - r_in_shift, sin(a) * r_out * 0.995, 0)
		verts.append(out)
		verts.append(inn)
	for i in seg:
		var b := i * 2
		idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var am := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_INDEX] = idx
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


func _add(n: Node3D, life: int, upd: Callable) -> void:
	add_child(n)
	items.append({"node": n, "t": 0, "life": life, "upd": upd})


func clear_all() -> void:
	for it in items:
		(it["node"] as Node).queue_free()
	items.clear()
	for k in proj_nodes:
		(proj_nodes[k] as Node).queue_free()
	proj_nodes.clear()


func tick() -> void:
	var keep: Array = []
	for it in items:
		it["t"] += 1
		var k: float = float(it["t"]) / float(it["life"])
		if k >= 1.0:
			(it["node"] as Node).queue_free()
			continue
		(it["upd"] as Callable).call(it["node"], k)
		keep.append(it)
	items = keep


# ------------------------------------------------------------------ elementos básicos
func ring(pos: Vector3, col: Color, r0: float, r1: float, life: int, vertical := false, thick := 0.05) -> void:
	var n := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.9
	t.outer_radius = 1.0
	t.rings = 24
	t.ring_segments = 6
	n.mesh = t
	var m := mat(col)
	n.material_override = m
	n.position = pos
	n.rotation_degrees = Vector3(90, 0, 0) if vertical else Vector3(0, 0, 0)
	n.scale = Vector3(r0, thick * 6.0, r0) if vertical else Vector3(r0, r0 * 0.12, r0)
	_add(n, life, func(nd, k):
		var r := lerpf(r0, r1, 1.0 - pow(1.0 - k, 2.0))
		nd.scale = Vector3(r, thick * 6.0, r) if vertical else Vector3(r, r * 0.12, r)
		var mm: StandardMaterial3D = nd.material_override
		mm.albedo_color.a = (1.0 - k) * col.a)


func slash_arc(pos: Vector3, col: Color, rot_z_deg: float, size: float, life: int, dir := 1, yaw := 0.0) -> void:
	var n := MeshInstance3D.new()
	n.mesh = crescent_mesh(1.0, 0.35, 70.0)
	var m := mat(col)
	n.material_override = m
	n.position = pos
	n.rotation_degrees = Vector3(0, yaw, rot_z_deg)
	n.scale = Vector3(size * dir, size, 1.0)
	_add(n, life, func(nd, k):
		var mm: StandardMaterial3D = nd.material_override
		mm.albedo_color.a = col.a * (1.0 - k * k)
		nd.scale = Vector3(size * dir * (1.0 + k * 0.15), size * (1.0 + k * 0.15), 1.0))


func burst(pos: Vector3, col: Color, count: int, speed: float, life: int, size := 0.07, gravity := 0.0, dir_bias := Vector3.ZERO) -> void:
	for i in count:
		var n := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(size * 2.4, size * 0.5, size * 0.5)
		n.mesh = b
		var m := mat(col)
		n.material_override = m
		n.position = pos
		var ang := randf() * TAU
		var v := Vector3(cos(ang), sin(ang) * 0.9 + 0.2, (randf() - 0.5) * 0.6) * speed * randf_range(0.5, 1.0) + dir_bias
		n.rotation.z = atan2(v.y, v.x)
		var p0 := pos
		_add(n, life, func(nd, k):
			var tt: float = k * float(life)
			nd.position = p0 + v * tt - Vector3(0, gravity * tt * tt * 0.5, 0)
			nd.rotation.z = atan2(v.y - gravity * tt, v.x)
			(nd.material_override as StandardMaterial3D).albedo_color.a = col.a * (1.0 - k))


## Faíscas em leque na direção do golpe (dir = +1/-1 no eixo x), com gravidade: substitui o anel plano nos acertos.
func dir_sparks(pos: Vector3, col: Color, dir: int, count: int, speed: float, life: int, size := 0.06, gravity := 0.004) -> void:
	for i in count:
		var n := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(size * 4.0, size * 0.35, size * 0.35)
		n.mesh = b
		n.material_override = mat(col)
		n.position = pos
		var ang := randf_range(-0.7, 0.7)
		var v := Vector3(cos(ang) * dir, sin(ang) + 0.15, (randf() - 0.5) * 0.4) * speed * randf_range(0.45, 1.0)
		var p0 := pos
		_add(n, life, func(nd, k):
			var tt: float = k * float(life)
			nd.position = p0 + v * tt - Vector3(0, gravity * tt * tt * 0.5, 0)
			nd.rotation.z = atan2(v.y - gravity * tt, v.x)
			nd.scale = Vector3(1.0 - k * 0.6, 1.0, 1.0)
			(nd.material_override as StandardMaterial3D).albedo_color.a = col.a * (1.0 - k * k))


func puff(pos: Vector3, col: Color, r0: float, r1: float, life: int, rise := 0.01, drift := Vector3.ZERO) -> void:
	var n := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 10
	s.rings = 6
	n.mesh = s
	var m := mat(col, false)
	n.material_override = m
	n.position = pos
	n.scale = Vector3.ONE * r0
	_add(n, life, func(nd, k):
		nd.position += Vector3(0, rise, 0) + drift
		var r := lerpf(r0, r1, k)
		nd.scale = Vector3.ONE * r
		(nd.material_override as StandardMaterial3D).albedo_color.a = col.a * (1.0 - k) * minf(1.0, k * 6.0 + 0.3))


func flare(pos: Vector3, col: Color, size: float, life: int) -> void:
	for ang in [0.0, 90.0, 45.0, 135.0]:
		var n := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(size * (1.0 if ang < 50.0 and ang != 0.0 or ang == 0.0 else 0.5), size * 0.06)
		n.mesh = q
		var m := mat(col)
		n.material_override = m
		n.position = pos
		n.rotation_degrees.z = ang
		_add(n, life, func(nd, k):
			nd.scale = Vector3.ONE * (0.6 + k * 0.7)
			(nd.material_override as StandardMaterial3D).albedo_color.a = col.a * (1.0 - k))


func speed_lines(pos: Vector3, col: Color, count: int, length: float, life: int, vertical := true) -> void:
	for i in count:
		var n := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.03, length * randf_range(0.5, 1.0)) if vertical else Vector2(length * randf_range(0.5, 1.0), 0.03)
		n.mesh = q
		var m := mat(col)
		n.material_override = m
		n.position = pos + Vector3(randf_range(-2.0, 2.0), randf_range(-1.5, 1.5), randf_range(-1.5, 0.8))
		var sp := randf_range(0.4, 0.9)
		_add(n, life, func(nd, k):
			nd.position += Vector3(0, sp if vertical else 0.0, 0 if vertical else sp)
			(nd.material_override as StandardMaterial3D).albedo_color.a = col.a * (1.0 - k))


## Marca de chão (cratera / glifo), disco achatado.
func decal(pos: Vector3, col: Color, r: float, life: int) -> void:
	var n := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 0.01
	n.mesh = c
	n.material_override = mat(col, false, true)
	n.position = pos + Vector3(0, 0.02, 0)
	_add(n, life, func(nd, k):
		(nd.material_override as StandardMaterial3D).albedo_color.a = col.a * (1.0 - maxf(0.0, k - 0.5) * 2.0))


# ------------------------------------------------------------------ impactos por tipo
## kind: hit | block | parry | absorb | armor | heavy.  who: "trinity" (luz dourada) | "dan" (mecânico/laranja) | "" (genérico)
func impact(pos: Vector3, kind: String, dir: int, strong: bool, who := "") -> void:
	if NewCharFx.has(who):
		NewCharFx.impact(self, pos, kind, dir, strong, who)
		return
	if kind in ["hit", "heavy"] and NewCharFx.has_identity(who) and not manifest().is_empty():
		NewCharFx.identity_hit(self, pos, dir, strong, who)
		return
	var ext := not manifest().is_empty() and who != ""
	var pal := "gold" if who == "trinity" else "orange"
	var tint_a := Color(1.0, 0.88, 0.55) if who == "trinity" else Color(1.0, 0.6, 0.25)
	match kind:
		"block":
			ring(pos, Color(0.55, 0.78, 1.0, 0.9), 0.1, 0.7, 10, true)
			if ext:
				flip_fx(pos, "electric_ring", Color(0.6, 0.85, 1.0) if who == "trinity" else Color(1.0, 0.7, 0.4), 1.1, 12, {"energy": 1.2})
				spark_fx(pos, Color(0.7, 0.88, 1.0) if who == "trinity" else Color(1.0, 0.75, 0.4), 4, 0.22, 10, -dir)
			else:
				burst(pos, Color(0.7, 0.85, 1.0, 0.9), 6, 0.05, 12, 0.05)
		"parry":
			ring(pos, Color(1.0, 0.95, 0.7, 1.0), 0.1, 1.1, 14, true)
			flare(pos, Color(1.0, 0.92, 0.6, 1.0), 1.6, 12)
			if ext:
				flip_fx(pos, "star_explosion", Color(1.0, 0.9, 0.6), 1.2, 14, {"energy": 1.3})
				spark_fx(pos, Color(1.0, 0.92, 0.6), 8, 0.28, 14, dir)
			else:
				burst(pos, Color(1.0, 0.9, 0.5, 1.0), 12, 0.09, 16, 0.06)
		"absorb":
			ring(pos, Color(0.9, 0.9, 0.95, 0.8), 0.9, 0.1, 14, true)
			puff(pos, Color(0.9, 0.92, 0.98, 0.6), 0.2, 0.7, 20)
		"armor":
			ring(pos, Color(1.0, 0.55, 0.2, 0.9), 0.1, 0.8, 12, true)
			if ext:
				spark_fx(pos, Color(1.0, 0.6, 0.25), 6, 0.25, 12, dir)
			else:
				burst(pos, Color(1.0, 0.6, 0.25, 1.0), 8, 0.06, 14, 0.06)
		_:
			var col := Color(1.0, 0.86, 0.5, 1.0)
			if ext:
				if who == "trinity":
					# luz: corte dourado na direção do golpe + brilho; pesado ganha explosão luminosa
					slash_fx(pos, "gold", 1 if strong else 2, 0.95 if strong else 0.65, dir, -20.0 if dir > 0 else 20.0, 12)
					glow_fx(pos, "light_01" if not strong else "star_06", Color(1.0, 0.9, 0.6), 0.8 if not strong else 1.25, 8 if not strong else 11)
					if strong:
						flip_fx(pos, "impact_white", Color(1.0, 0.88, 0.55), 1.3, 12, {"energy": 1.0, "alpha_mul": 0.8})
						spark_fx(pos, Color(1.0, 0.9, 0.6), 7, 0.3, 16, dir)
					else:
						spark_fx(pos, Color(1.0, 0.9, 0.6), 3, 0.2, 10, dir)
				else:
					# mecânico: clarão de cano + faíscas metálicas; pesado = explosão com fumaça
					glow_fx(pos, "muzzle_01" if not strong else "muzzle_05", Color(1.0, 0.7, 0.35), 0.7 if not strong else 1.1, 8 if not strong else 11, 1.6)
					slash_fx(pos, "orange", 4 if not strong else 5, 0.8 if not strong else 1.2, dir, 0.0, 10)
					spark_fx(pos, Color(1.0, 0.75, 0.4), 5 if not strong else 10, 0.22, 12, dir)
					if strong:
						flip_fx(pos, "explosion", Color(1.0, 0.85, 0.6), 0.85, 13, {"energy": 1.0, "alpha_mul": 0.75})
						dust_fx(pos + Vector3(0, -0.2, 0), Color(0.5, 0.48, 0.5, 0.32), 0.5, 2, 0.5, 22, 0.008)
			else:
				flare(pos, col, 1.1 if not strong else 1.9, 9 if not strong else 13)
				burst(pos, col, 9 if not strong else 16, 0.08 if not strong else 0.13, 14, 0.06, 0.004, Vector3(dir * 0.04, 0, 0))
			if strong:
				ring(pos, Color(1.0, 0.8, 0.45, 0.6 if ext else 0.8), 0.15, 1.3, 12, true)
	if kind == "hit" or kind == "heavy":
		if ext:
			dust_fx(Vector3(pos.x, 0.1, 0.3), Color(0.62, 0.58, 0.6, 0.5), 0.45 if not strong else 0.7, 2 if not strong else 3, 0.4, 24)
		else:
			puff(Vector3(pos.x, 0.12, 0.3), Color(0.45, 0.4, 0.45, 0.35), 0.1, 0.45 if not strong else 0.7, 24, 0.004, Vector3(-dir * 0.01, 0, 0))


# ------------------------------------------------------------------ projéteis
func _make_projectile(p: Dictionary) -> Node3D:
	var root := Node3D.new()
	var kind: String = p["kind"]
	var dir: int = int(p["dir"])
	match kind:
		"vindheed":
			var mi := MeshInstance3D.new()
			mi.mesh = crescent_mesh(0.9, 0.32, 62.0)
			mi.material_override = mat(Color(0.85, 0.97, 1.0, 0.95))
			mi.scale.x = float(dir)
			root.add_child(mi)
			var mi2 := MeshInstance3D.new()
			mi2.mesh = crescent_mesh(1.05, 0.12, 60.0)
			mi2.material_override = mat(Color(1.0, 0.85, 0.45, 0.55))
			mi2.scale.x = float(dir)
			mi2.position.x = -dir * 0.06
			root.add_child(mi2)
		"water_jet":
			var mi := MeshInstance3D.new()
			var cm := CapsuleMesh.new()
			cm.radius = 0.16
			cm.height = 1.0
			mi.mesh = cm
			mi.rotation_degrees.z = 90.0
			mi.material_override = mat(Color(0.35, 0.8, 1.0, 0.85))
			root.add_child(mi)
			var mi2 := MeshInstance3D.new()
			var cm2 := CapsuleMesh.new()
			cm2.radius = 0.07
			cm2.height = 1.1
			mi2.mesh = cm2
			mi2.rotation_degrees.z = 90.0
			mi2.material_override = mat(Color(0.9, 1.0, 1.0, 0.95))
			root.add_child(mi2)
		"water_blades":
			for k in 5:
				var mi := MeshInstance3D.new()
				var pm := PrismMesh.new()
				pm.size = Vector3(0.22, 1.1, 0.05)
				mi.mesh = pm
				mi.material_override = mat(Color(0.4, 0.85, 1.0, 0.8))
				mi.position = Vector3((k - 2) * 0.24, 0.5, 0.02 * k)
				mi.rotation_degrees.z = (k - 2) * 6.0
				root.add_child(mi)
		"dart":
			var mi := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 0.0
			c.bottom_radius = 0.05
			c.height = 0.5
			mi.mesh = c
			mi.rotation_degrees.z = -90.0 * dir
			mi.material_override = mat(Color(0.95, 0.8, 0.45, 1.0), false)
			root.add_child(mi)
			var tr := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(0.9, 0.04)
			tr.mesh = q
			tr.position.x = -dir * 0.6
			tr.material_override = mat(Color(1.0, 0.85, 0.5, 0.5))
			root.add_child(tr)
		"steam":
			for k in 5:
				var mi := MeshInstance3D.new()
				var s := SphereMesh.new()
				s.radius = 0.4
				s.height = 0.8
				mi.mesh = s
				mi.material_override = mat(Color(0.92, 0.95, 1.0, 0.45), false)
				mi.position = Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.4), randf_range(-0.2, 0.3))
				root.add_child(mi)
		"orb", "beam", "chain", "light_beam", "light_vines", "verdun_wave", "specters", "rubrum_lance":
			NewCharFx.build_projectile(self, root, kind, dir)
		_:
			var mi := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.25
			s.height = 0.5
			mi.mesh = s
			mi.material_override = mat(Color(1, 1, 1, 0.8))
			root.add_child(mi)
	add_child(root)
	return root


func sync_projectiles(projs: Array) -> void:
	var live := {}
	for p in projs:
		var id: int = int(p["id"])
		live[id] = true
		var n: Node3D
		if proj_nodes.has(id):
			n = proj_nodes[id]
		else:
			n = _make_projectile(p)
			proj_nodes[id] = n
		n.position = Vector3(float(p["x"]), float(p["y"]), 0.1)
		var age: int = int(p["age"])
		var kind: String = p["kind"]
		if kind == "steam":
			var k: float = clampf(float(age) / 26.0, 0.0, 1.0)
			n.scale = Vector3.ONE * (0.5 + k * 1.2)
			n.position.y = 0.7 + k * 0.6
		elif kind == "water_blades":
			n.scale = Vector3(1.0, minf(1.0, float(age) / 6.0), 1.0)
		elif kind == "vindheed":
			n.scale = Vector3.ONE * (0.8 + sin(float(age) * 0.5) * 0.05)
		if kind == "water_jet" and age % 2 == 0:
			puff(n.position, Color(0.5, 0.85, 1.0, 0.4), 0.12, 0.3, 10)
		if kind == "vindheed" and age % 3 == 0:
			burst(n.position + Vector3(-int(p["dir"]) * 0.3, 0, 0), Color(1.0, 0.9, 0.6, 0.8), 1, 0.01, 10, 0.05)
	for id in proj_nodes.keys():
		if not live.has(id):
			(proj_nodes[id] as Node).queue_free()
			proj_nodes.erase(id)


# ------------------------------------------------------------------ rastro de arma
func update_trail(i: int, base: Vector3, tip: Vector3, active: bool, col: Color) -> void:
	if trail_mesh.size() <= i:
		for k in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = ImmediateMesh.new()
			mi.material_override = mat(Color(1, 1, 1, 1))
			mi.material_override.vertex_color_use_as_albedo = true
			mi.top_level = true
			add_child(mi)
			trail_mesh.append(mi)
	var pts: Array = trail_pts[i]
	if active:
		pts.append([base, tip])
	elif pts.size() > 0:
		pts.pop_front()
	while pts.size() > 9:
		pts.pop_front()
	var im: ImmediateMesh = trail_mesh[i].mesh
	im.clear_surfaces()
	if pts.size() >= 2:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for j in pts.size():
			var a: float = float(j) / float(pts.size() - 1)
			var c := Color(col.r, col.g, col.b, a * a * col.a)
			im.surface_set_color(c)
			im.surface_add_vertex(pts[j][0])
			im.surface_set_color(c)
			im.surface_add_vertex(pts[j][1])
		im.surface_end()


# ------------------------------------------------------------------ VFX externos (CC0): flipbooks, cortes, fumaça, partículas
static func manifest() -> Dictionary:
	if _man.is_empty():
		var f := FileAccess.open(ProjectSettings.globalize_path(VFX_DIR + "manifest.json"), FileAccess.READ)
		if f != null:
			var j = JSON.parse_string(f.get_as_text())
			if typeof(j) == TYPE_DICTIONARY:
				_man = j
	return _man


static func _tex_of(rel: String) -> Texture2D:
	if not _tex.has(rel):
		_tex[rel] = TexUtil.load_tex(VFX_DIR + rel)
	return _tex[rel]


## Descreve um recurso externo: {tex, cols, rows, frames} ou {} se não existir.
static func asset(kind: String, name: String) -> Dictionary:
	var m := manifest()
	if kind == "flip" and m.get("flipbooks", {}).has(name):
		var e: Dictionary = m["flipbooks"][name]
		return {"tex": _tex_of(e["file"]), "cols": int(e["cols"]), "rows": int(e["rows"]), "frames": int(e["frames"])}
	if kind == "slash" and m.get("slash", {}).has(name):
		var e: Dictionary = m["slash"][name]
		return {"tex": _tex_of(e["file"]), "cols": int(e["cols"]), "rows": 1, "frames": int(e["cols"]), "aspect": float(e["cell"][0]) / float(e["cell"][1])}
	if kind == "part" and name in m.get("particles", []):
		return {"tex": _tex_of("particles/%s.png" % name), "cols": 1, "rows": 1, "frames": 1}
	if kind == "smoke" and name in m.get("smoke", []):
		return {"tex": _tex_of("smoke/%s.png" % name), "cols": 1, "rows": 1, "frames": 1}
	return {}


## Sprite/flipbook 3D. opts: rot (graus), flip (espelha), add (aditivo, padrão sim), energy, vel (Vector3/quadro), grow (escala final/inicial),
## fade (0..1, fração final em que some), anim (false = textura estática), follow (Callable -> Vector3 posição)
func sprite(pos: Vector3, kind: String, name: String, tint: Color, size: float, life: int, opts := {}) -> void:
	var a := asset(kind, name)
	if a.is_empty() or a["tex"] == null:
		return
	var q := QuadMesh.new()
	var asp: float = float(a.get("aspect", 1.0))
	q.size = Vector2(size * asp, size)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = FlipShader
	m.set_shader_parameter("tex", a["tex"])
	m.set_shader_parameter("grid", Vector2(a["cols"], a["rows"]))
	m.set_shader_parameter("frames", float(a["frames"]))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("energy", float(opts.get("energy", 1.0)))
	if RenderingServer.get_rendering_device() == null:
		m.set_shader_parameter("depth_map", Vector2(2.0, -1.0))
	m.set_shader_parameter("rot", deg_to_rad(float(opts.get("rot", 0.0))))
	m.set_shader_parameter("flip_x", -1.0 if opts.get("flip", false) else 1.0)
	m.set_shader_parameter("additive", 1.0 if opts.get("add", true) else 0.0)
	mi.material_override = m
	mi.position = pos
	var vel: Vector3 = opts.get("vel", Vector3.ZERO)
	var grow: float = float(opts.get("grow", 1.0))
	var fade: float = float(opts.get("fade", 0.35))
	var animate: bool = opts.get("anim", true)
	var nfr: int = int(a["frames"])
	_add(mi, life, func(n: Node3D, k: float) -> void:
		n.position += vel
		n.scale = Vector3.ONE * lerpf(1.0, grow, k)
		(n as MeshInstance3D).material_override.set_shader_parameter("frame", clampf(k * float(nfr - 1), 0.0, float(nfr - 1)) if animate else 0.0)
		var al := 1.0 if k < 1.0 - fade else (1.0 - k) / maxf(fade, 0.001)
		(n as MeshInstance3D).material_override.set_shader_parameter("alpha_mul", al))




## Corte de espada/punho (paletas: gold=Lumina, blue=água, orange=Dan). tipo 1/2 crescente, 3 sombra, 4 estocada, 5 rastro.
func slash_fx(pos: Vector3, palette: String, kind: int, size: float, dir: int, rot_deg := 0.0, life := 12, tint := Color.WHITE) -> void:
	sprite(pos, "slash", "%s_%d" % [palette, kind], tint, size, life, {"rot": rot_deg, "flip": dir < 0, "fade": 0.25, "energy": 1.25})


func flip_fx(pos: Vector3, name: String, tint: Color, size: float, life: int, opts := {}) -> void:
	sprite(pos, "flip", name, tint, size, life, opts)


## Poeira/fumaça (Kenney whitePuff), mistura normal; tint define a cor (cinza-quente para chão).
func dust_fx(pos: Vector3, tint: Color, size: float, count: int, spread: float, life := 26, rise := 0.006) -> void:
	for k in count:
		var nm := "whitepuff_%02d" % (randi() % 12)
		var side := (float(k) / maxf(1.0, float(count - 1)) - 0.5) * 2.0
		sprite(pos + Vector3(side * spread * 0.3, 0.0, randf_range(-0.05, 0.1)), "smoke", nm, tint, size * randf_range(0.7, 1.1), life + randi() % 8,
			{"add": false, "vel": Vector3(side * 0.012, rise, 0.0), "grow": 1.8, "anim": false, "fade": 0.6, "rot": randf() * 360.0})


func spark_fx(pos: Vector3, tint: Color, count: int, size: float, life := 10, dir := 1) -> void:
	for k in count:
		var nm: String = ["spark_01", "spark_03", "spark_05", "trace_01"][randi() % 4]
		var ang := randf() * TAU
		var v := Vector3(cos(ang), sin(ang), 0.0) * randf_range(0.03, 0.09) + Vector3(dir * 0.02, 0, 0)
		sprite(pos, "part", nm, tint, size * randf_range(0.6, 1.2), life + randi() % 5, {"vel": v, "rot": rad_to_deg(ang), "grow": 0.4, "anim": false, "fade": 0.7, "energy": 1.4})


func glow_fx(pos: Vector3, name: String, tint: Color, size: float, life: int, energy := 1.5) -> void:
	sprite(pos, "part", name, tint, size, life, {"grow": 1.5, "anim": false, "fade": 0.8, "energy": energy})


# ------------------------------------------------------------------ estilizados (ultimates)
static func _spike_mesh(n: int, r_in: float, r_out: float, jitter: float, seed_v: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in n:
		var a := TAU * float(i) / float(n) + rng.randf_range(-0.12, 0.12)
		var w := TAU / float(n) * rng.randf_range(0.10, 0.22)
		var ro := r_out * rng.randf_range(1.0 - jitter, 1.0)
		var b := v.size()
		v.append(Vector3(cos(a - w) * r_in, sin(a - w) * r_in, 0))
		v.append(Vector3(cos(a + w) * r_in, sin(a + w) * r_in, 0))
		v.append(Vector3(cos(a) * ro, sin(a) * ro, 0))
		idx.append_array([b, b + 1, b + 2])
	var am := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = idx
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## Estrela de impacto estilo quadrinhos: espinhos que explodem e somem. `additive=false` para o fundo escuro (tinta).
func starburst(pos: Vector3, col: Color, size: float, life: int, spikes := 12, additive := true, roll := 0.0) -> void:
	var n := MeshInstance3D.new()
	n.mesh = _spike_mesh(spikes, 0.18, 1.0, 0.55, randi())
	n.material_override = mat(col, additive)
	n.position = pos
	n.rotation.z = roll if roll != 0.0 else randf() * TAU
	_add(n, life, func(nd, k):
		var e := 1.0 - pow(1.0 - minf(k * 2.2, 1.0), 3.0)
		nd.scale = Vector3.ONE * size * (0.25 + 0.75 * e)
		(nd.material_override as StandardMaterial3D).albedo_color.a = col.a * (1.0 - smoothstep(0.35, 1.0, k)))


## Estilhaços angulares com rotação 3D e gravidade (quicam no chão).
func shards(pos: Vector3, col: Color, count: int, speed: float, life: int, size := 0.1, gravity := 0.006, dir_bias := Vector3.ZERO, additive := false) -> void:
	for i in count:
		var n := MeshInstance3D.new()
		var tri := ArrayMesh.new()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		var sz := size * randf_range(0.5, 1.4)
		arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-sz * 0.4, -sz * 0.3, 0), Vector3(sz * 0.5, -sz * 0.2, 0), Vector3(randf_range(-0.2, 0.3) * sz, sz * 1.5, 0)])
		arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
		tri.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		n.mesh = tri
		var m := mat(col, additive)
		n.material_override = m
		n.position = pos
		var ang := randf() * TAU
		var v := Vector3(cos(ang) * 0.7, absf(sin(ang)) * 0.9 + 0.25, (randf() - 0.5) * 0.7) * speed * randf_range(0.45, 1.0) + dir_bias
		var spin := Vector3(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4), randf_range(-0.5, 0.5))
		var p0 := pos
		var vy := v.y
		var py := pos.y
		var px := pos.x
		var pz := pos.z
		var st := {"vy": vy, "y": py, "x": px, "z": pz}
		_add(n, life, func(nd, k):
			st["vy"] -= gravity
			st["y"] += st["vy"]
			if st["y"] < 0.04:
				st["y"] = 0.04
				st["vy"] = absf(st["vy"]) * 0.35
			st["x"] += v.x
			st["z"] += v.z
			nd.position = Vector3(st["x"], st["y"], st["z"])
			nd.rotation += spin
			(nd.material_override as StandardMaterial3D).albedo_color.a = col.a * (1.0 - smoothstep(0.6, 1.0, k)))


## Rachaduras no chão: riscas radiais que brilham e apagam.
func crack(pos: Vector3, col: Color, reach: float, life: int, count := 9) -> void:
	for i in count:
		var n := MeshInstance3D.new()
		var q := QuadMesh.new()
		var ln := reach * randf_range(0.45, 1.0)
		q.size = Vector2(ln, randf_range(0.02, 0.05))
		n.mesh = q
		n.material_override = mat(col)
		var ang := TAU * float(i) / float(count) + randf_range(-0.25, 0.25)
		n.rotation = Vector3(-PI / 2.0, 0, ang)
		n.position = pos + Vector3(0, 0.03, 0)
		var dirv := Vector3(cos(ang), 0, -sin(ang))
		_add(n, life, func(nd, k):
			var e := 1.0 - pow(1.0 - minf(k * 4.0, 1.0), 2.0)
			nd.position = pos + Vector3(0, 0.03, 0) + dirv * ln * 0.5 * e
			nd.scale = Vector3(e, 1.0, 1.0)
			(nd.material_override as StandardMaterial3D).albedo_color.a = col.a * (1.0 - smoothstep(0.3, 1.0, k)))


## Anel de poeira/onda de choque rasteira.
func shock_ring(pos: Vector3, col: Color, r1: float, life: int) -> void:
	ring(Vector3(pos.x, 0.05, pos.z), col, 0.3, r1, life)
	ring(Vector3(pos.x, 0.05, pos.z), Color(col.r, col.g, col.b, col.a * 0.5), 0.1, r1 * 0.7, int(life * 0.7))
	for i in 6:
		var a := TAU * float(i) / 6.0
		puff(Vector3(pos.x + cos(a) * 0.2, 0.15, pos.z + sin(a) * 0.2), Color(0.55, 0.5, 0.55, 0.32), 0.15, 0.55, life + 6, 0.004, Vector3(cos(a), 0, sin(a)) * 0.04)
