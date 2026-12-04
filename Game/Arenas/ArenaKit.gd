extends Node3D
## Kit comum das arenas modulares (Karamarraw, Muros do Horror, ...): materiais procedurais, peças e helpers de shader.
## Cada arena herda este kit e implementa build(host), post_build(key, fill, env), tick(dt, fill) e on_hit(x, heavy).
const GLOW_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;
uniform vec4 tint : source_color;
uniform float power = 2.2;
void fragment() {
	float d = clamp(1.0 - length(UV - vec2(0.5)) * 2.0, 0.0, 1.0);
	ALBEDO = tint.rgb;
	ALPHA = pow(d, power) * tint.a;
}
"""

const RAY_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;
uniform vec4 tint : source_color;
uniform float phase = 0.0;
void fragment() {
	float edge = smoothstep(0.0, 0.5, UV.x) * smoothstep(1.0, 0.5, UV.x);
	float fade = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.2, UV.y);
	ALBEDO = tint.rgb;
	ALPHA = edge * fade * tint.a * (0.7 + 0.3 * sin(TIME * 0.4 + phase));
}
"""
var rng := RandomNumberGenerator.new()
var mat_rock: StandardMaterial3D

const FOLIAGE_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaf_tex : source_color;
uniform vec4 tint : source_color;
uniform vec4 glow_col : source_color = vec4(0.0);
uniform float glow = 0.0;
uniform float gust = 0.0;
varying float wsway;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * 1.2 + wp.x * 0.7 + wp.y * 0.5) * 0.07 + sin(TIME * 2.9 + wp.x * 1.9 + wp.z) * 0.025;
	float w = (1.0 - UV.y);
	VERTEX.x += s * (1.0 + gust * 5.0) * w;
	VERTEX.y += sin(TIME * 2.1 + wp.x) * 0.02 * w;
}
void fragment() {
	vec4 t = texture(leaf_tex, UV);
	if (t.a < 0.5) { discard; }
	ALBEDO = tint.rgb * (0.45 + 0.7 * t.r);
	ROUGHNESS = 1.0;
	RIM = 0.25;
	RIM_TINT = 0.8;
	BACKLIGHT = vec3(0.10, 0.03, 0.03);
	EMISSION = glow_col.rgb * glow * t.r;
}
"""

var mat_bark: StandardMaterial3D
var mat_leaf: StandardMaterial3D
var sway: Array = []        # {n, ph, amp} árvores que balançam
var leaf_pts: Array = []    # {p: Vector3, r: float, n: int} aglomerados de folhas
var leaf_mat: ShaderMaterial
## Intro cinematográfica da arena (plano de apresentação): câmera de A para B e um "beat" que dispara o evento-assinatura.
var intro_a := {"pos": Vector3(-5.5, 1.1, 12.5), "look": Vector3(-1.0, 1.5, 0.0), "fov": 38.0}
var intro_b := {"pos": Vector3(0.0, 1.9, 9.0), "look": Vector3(0.0, 1.5, 0.0), "fov": 30.0}
var _beat_done := false
func intro_cam(k: float) -> Dictionary:
	var e: float = k * k * (3.0 - 2.0 * k)
	return {"pos": (intro_a["pos"] as Vector3).lerp(intro_b["pos"], e), "look": (intro_a["look"] as Vector3).lerp(intro_b["look"], e), "fov": lerpf(float(intro_a["fov"]), float(intro_b["fov"]), e)}
func intro_beat() -> void:
	if _beat_done:
		return
	_beat_done = true
	_do_beat()
func _do_beat() -> void:
	pass
var quality := 2            # 0 baixo / 1 médio / 2 alto (reduz peças e partículas)


func _noise_tex(seed_v: int, freq: float, w := 256, h := 256) -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = freq
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_octaves = 4
	var img := n.get_image(w, h, false, false, false)
	return ImageTexture.create_from_image(img)


func _normal_tex(seed_v: int, freq: float, strength: float, w := 256, h := 256) -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = freq
	n.fractal_octaves = 5
	var img := n.get_image(w, h, false, false, false)
	img.bump_map_to_normal_map(strength)
	return ImageTexture.create_from_image(img)


func _lit(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if c.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _unshaded(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	if c.a < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func shade_mesh() -> MeshInstance3D:
	return get_child(get_child_count() - 1) as MeshInstance3D


func _shader_quad(code: String, size: Vector2, pos: Vector3, params := {}) -> ShaderMaterial:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	var sh := Shader.new()
	sh.code = code
	var sm := ShaderMaterial.new()
	sm.shader = sh
	for k in params:
		sm.set_shader_parameter(k, params[k])
	mi.material_override = sm
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return sm


## Rocha orgânica: esfera deformada por ruído, achatada na base, sombreamento facetado.
func _rock(pos: Vector3, size: Vector3, sd: int, parent: Node3D = null, faceted := true) -> MeshInstance3D:
	var sp := SphereMesh.new()
	sp.radial_segments = 12
	sp.rings = 7
	sp.radius = 1.0
	sp.height = 2.0
	var arr := sp.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nz := FastNoiseLite.new()
	nz.seed = sd
	nz.frequency = 1.3
	for i in vs.size():
		var v := vs[i]
		var k := 1.0 + 0.42 * nz.get_noise_3d(v.x * 1.6, v.y * 1.6, v.z * 1.6)
		v *= k
		if v.y < -0.55:
			v.y = -0.55
		vs[i] = v * size
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = null
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(am, 0)
	if faceted:
		st.deindex()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat_rock
	mi.position = pos
	mi.rotation.y = float(sd) * 0.7
	(parent if parent != null else self).add_child(mi)
	return mi


## Segmento cônico entre dois pontos (troncos, raízes, galhos, ossos longos).
func _seg(a: Vector3, b: Vector3, r0: float, r1: float, m: Material, parent: Node3D = null, sides := 7) -> MeshInstance3D:
	var d := b - a
	var len := d.length()
	var cy := CylinderMesh.new()
	cy.bottom_radius = r0
	cy.top_radius = r1
	cy.height = len
	cy.radial_segments = sides
	cy.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cy
	mi.material_override = m
	var dir := d / maxf(len, 0.001)
	var axis := Vector3.UP.cross(dir)
	var basis := Basis()
	if axis.length() > 0.001:
		basis = Basis(axis.normalized(), acos(clampf(Vector3.UP.dot(dir), -1.0, 1.0)))
	elif dir.y < 0.0:
		basis = Basis(Vector3.RIGHT, PI)
	mi.transform = Transform3D(basis, (a + b) * 0.5)
	(parent if parent != null else self).add_child(mi)
	return mi


func _blob(pos: Vector3, size: Vector3, sd: int, m: Material, parent: Node3D) -> MeshInstance3D:
	var mi := _rock(pos, size, sd, parent)
	mi.material_override = m
	return mi


func _box_lit(pos: Vector3, size: Vector3, m: Material, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


## Textura de blocos de pedra (albedo com variação + mapa de normais com juntas fundas). cols x rows blocos por tile.
func _brick_textures(cols := 6, rows := 8, base := Color(0.30, 0.29, 0.35), seed_v := 5) -> Array:
	var w := 256
	var h := 256
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = 0.05
	var alb := Image.create(w, h, false, Image.FORMAT_RGB8)
	var hmap := Image.create(w, h, false, Image.FORMAT_RGB8)
	var bw := w / cols
	var bh := h / rows
	for y in h:
		var row := y / bh
		var off := (bw / 2) if row % 2 == 1 else 0
		for x in w:
			var col := ((x + off) % w) / bw
			var lx := ((x + off) % w) % bw
			var ly := y % bh
			var tone := 0.75 + 0.5 * (float((col * 31 + row * 17 + seed_v) % 9) / 8.0)
			var gr := n.get_noise_2d(float(x), float(y)) * 0.18
			var joint := lx < 2 or ly < 2
			var edge := minf(minf(float(lx), float(bw - lx)), minf(float(ly), float(bh - ly)))
			var hv := 0.0 if joint else clampf(0.55 + edge * 0.04 + gr, 0.0, 1.0)
			hmap.set_pixel(x, y, Color(hv, hv, hv))
			var c := base * (tone + gr)
			if joint:
				c = base * 0.35
			alb.set_pixel(x, y, Color(clampf(c.r, 0, 1), clampf(c.g, 0, 1), clampf(c.b, 0, 1)))
	hmap.bump_map_to_normal_map(4.0)
	return [ImageTexture.create_from_image(alb), ImageTexture.create_from_image(hmap)]


func _stone_mat(tex: Array, scale: Vector3, rough := 0.85, wet := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex[0]
	m.normal_enabled = true
	m.normal_texture = tex[1]
	m.normal_scale = 1.3
	m.uv1_triplanar = true
	m.uv1_scale = scale
	m.roughness = clampf(rough - wet, 0.1, 1.0)
	m.rim_enabled = true
	m.rim = 0.5
	m.rim_tint = 0.4
	return m


## Caixa com material (para alvenaria), sombras ligadas.
func _slab(pos: Vector3, size: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	return _box_lit(pos, size, m, parent if parent != null else self)


## Areia fina com ondulações do vento: [albedo, normais]. dark/light definem a paleta.
func _sand_pair(dark: Color, light: Color, seed_v := 7, ripple := 0.55) -> Array:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = 0.02
	var n2 := FastNoiseLite.new()
	n2.seed = seed_v + 12
	n2.frequency = 0.35
	var alb := Image.create(256, 128, false, Image.FORMAT_RGB8)
	var hm := Image.create(256, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 256:
			var warp := n.get_noise_2d(float(x), float(y)) * 14.0
			var rp := sin((float(y) + warp) * ripple) * 0.5 + 0.5
			var grain := n2.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			alb.set_pixel(x, y, dark.lerp(light, clampf(rp * 0.45 + grain * 0.45, 0.0, 1.0)))
			hm.set_pixel(x, y, Color(rp, rp, rp))
	hm.bump_map_to_normal_map(2.0)
	return [ImageTexture.create_from_image(alb), ImageTexture.create_from_image(hm)]


func _sand_mat(pair: Array, uv := Vector3(5.0, 2.0, 1.0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = pair[0]
	m.normal_enabled = true
	m.normal_texture = pair[1]
	m.normal_scale = 0.45
	m.uv1_scale = uv
	m.roughness = 0.97
	return m


## Folhagem escura: aglomerado de folhas recortado (alfa) para cartões de copa.
func _leaf_texture() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var r := RandomNumberGenerator.new()
	r.seed = 99
	for i in 46:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * 48.0
		var cx := 64.0 + cos(a) * d
		var cy := 64.0 + sin(a) * d * 0.85
		var ang := r.randf() * PI
		var ln := r.randf_range(9.0, 17.0)
		var wd := r.randf_range(2.5, 4.5)
		var shade := r.randf_range(0.2, 1.0)
		for yy in range(-int(ln), int(ln) + 1):
			for xx in range(-int(wd), int(wd) + 1):
				var u := float(yy) / ln
				if absf(float(xx)) > wd * (1.0 - u * u):
					continue
				var px := int(cx + cos(ang) * float(yy) - sin(ang) * float(xx))
				var py := int(cy + sin(ang) * float(yy) + cos(ang) * float(xx))
				if px >= 0 and px < 128 and py >= 0 and py < 128:
					img.set_pixel(px, py, Color(shade, shade, shade, 1.0))
	return ImageTexture.create_from_image(img)


## Árvore colossal retorcida: tronco em curva, raízes expostas em rede, galhos, copa escura e cipós.
func _tree(base: Vector3, h: float, sd: int) -> Node3D:
	_ensure_tree_mats()
	var t := Node3D.new()
	t.position = base
	add_child(t)
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var pts: Array = []
	var segs := 7
	for i in segs + 1:
		var f := float(i) / float(segs)
		pts.append(Vector3(sin(f * 4.2 + float(sd)) * 0.9 * f, f * h, cos(f * 3.1 + float(sd)) * 0.4 * f))
	for i in segs:
		_seg(pts[i], pts[i + 1], lerpf(0.75, 0.25, float(i) / float(segs)), lerpf(0.75, 0.25, float(i + 1) / float(segs)), mat_bark, t, 8)
	var nroots := 5 if quality > 0 else 3
	for k in nroots:   # raízes expostas formando rede
		var ang := float(k) / float(nroots) * TAU + r.randf() * 0.6
		var p0 := Vector3(0, 0.9, 0)
		var dirv := Vector3(cos(ang), 0.0, sin(ang) * 0.6)
		var p1 := p0 + dirv * 0.9 + Vector3(0, -0.45, 0)
		var p2 := p1 + dirv * 1.1 + Vector3(0, -0.4, r.randf_range(-0.3, 0.3))
		var p3 := p2 + dirv.rotated(Vector3.UP, r.randf_range(-0.7, 0.7)) * 0.9 + Vector3(0, -0.1, 0)
		_seg(p0, p1, 0.30, 0.22, mat_bark, t, 6)
		_seg(p1, p2, 0.22, 0.14, mat_bark, t, 6)
		_seg(p2, p3, 0.14, 0.07, mat_bark, t, 5)
	for k in 4:   # galhos retorcidos
		var lvl := h * (0.55 + 0.1 * float(k))
		var sgn := 1.0 if k % 2 == 0 else -1.0
		var o: Vector3 = pts[min(segs, int(lvl / h * float(segs)))]
		var b1 := o + Vector3(sgn * 1.1, 0.5, r.randf_range(-0.4, 0.4))
		var b2 := b1 + Vector3(sgn * 1.0, -0.2 + r.randf() * 0.6, r.randf_range(-0.4, 0.4))
		_seg(o, b1, 0.2, 0.13, mat_bark, t, 5)
		_seg(b1, b2, 0.13, 0.05, mat_bark, t, 5)
	var top: Vector3 = pts[segs]
	leaf_pts.append({"p": base + top + Vector3(0, 0.3, 0), "r": 2.6, "n": 38})
	leaf_pts.append({"p": base + top + Vector3(-1.8, -0.6, 0.2), "r": 1.7, "n": 20})
	leaf_pts.append({"p": base + top + Vector3(1.8, -0.9, 0.2), "r": 1.7, "n": 20})
	for k in 3:   # copa escura que filtra a luz
		_blob(top + Vector3(r.randf_range(-1.8, 1.8), r.randf_range(-0.5, 0.9), r.randf_range(-0.8, 0.8)), Vector3(1.9, 0.7, 1.1) * r.randf_range(0.9, 1.25), sd * 3 + k, mat_leaf, t)
	if quality > 0:
		for k in 3:   # cipós pendurados
			var vx := r.randf_range(-1.6, 1.6)
			_seg(top + Vector3(vx, 0.2, 0.3), top + Vector3(vx + r.randf_range(-0.3, 0.3), -r.randf_range(2.0, 3.6), 0.3), 0.025, 0.012, mat_bark, t, 4)
	sway.append({"n": t, "ph": r.randf() * 6.0, "amp": 0.010})
	return t


## Cria um MultiMesh com todos os cartões de folhas (uma única chamada de desenho), com balanço de vento no shader.
func _build_foliage() -> void:
	var leaf_tex := _leaf_texture()
	var sh := Shader.new()
	sh.code = FOLIAGE_SHADER
	leaf_mat = ShaderMaterial.new()
	leaf_mat.shader = sh
	leaf_mat.set_shader_parameter("leaf_tex", leaf_tex)
	leaf_mat.set_shader_parameter("tint", Color(0.13, 0.12, 0.17))
	var total := 0
	for lp in leaf_pts:
		total += int(int(lp["n"]) * (1.0 if quality > 1 else 0.6))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	mm.mesh = q
	mm.instance_count = total
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var i := 0
	for lp in leaf_pts:
		var cnt := int(int(lp["n"]) * (1.0 if quality > 1 else 0.6))
		for j in cnt:
			var dir := Vector3(r.randf_range(-1.0, 1.0), r.randf_range(-0.55, 0.8), r.randf_range(-0.7, 0.7)).normalized()
			var pos: Vector3 = (lp["p"] as Vector3) + dir * float(lp["r"]) * pow(r.randf(), 0.6)
			var b := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-0.7, 0.7))
			b = b.scaled(Vector3.ONE * r.randf_range(0.8, 1.5))
			mm.set_instance_transform(i, Transform3D(b, pos))
			i += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = leaf_mat
	add_child(mmi)


func _ensure_tree_mats() -> void:
	if mat_bark == null:
		mat_bark = StandardMaterial3D.new()
		mat_bark.albedo_color = Color(0.30, 0.22, 0.24)
		mat_bark.albedo_texture = _noise_tex(11, 0.09)
		mat_bark.uv1_triplanar = true
		mat_bark.uv1_scale = Vector3(1.4, 0.5, 1.4)
		mat_bark.roughness = 0.95
		mat_bark.normal_enabled = true
		mat_bark.normal_texture = _normal_tex(13, 0.035, 5.0)
		mat_bark.normal_scale = 1.8
		mat_bark.rim_enabled = true
		mat_bark.rim = 0.8
		mat_bark.rim_tint = 0.6
	if mat_leaf == null:
		mat_leaf = StandardMaterial3D.new()
		mat_leaf.albedo_color = Color(0.09, 0.08, 0.12)
		mat_leaf.albedo_texture = _noise_tex(23, 0.12)
		mat_leaf.uv1_triplanar = true
		mat_leaf.roughness = 1.0
