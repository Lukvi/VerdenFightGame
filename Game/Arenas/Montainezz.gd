extends "res://Game/Arenas/ArenaKit.gd"
## Templo Yak — Montainezz (amanhecer). Módulo próprio da arena.
## [A] ADAPTAÇÃO VISUAL de "Prelúdio e Agouro": Montainezz fica no extremo noroeste de Verden, cercada por cordilheiras com neve
## que derrete à tarde e congela à noite [C]; cidade de ruas de pedra com pequenos templos, neblina matinal, ipês rosas, druidas
## e monges em meditação, silêncio profundo [C]; a Casa da Paz no alto, abraçada pelas nuvens [C]. O Templo Yak é um lugar
## sagrado e imponente, com esculturas de pedra intrincadas, vitrais que filtram a luz do sol em padrões dançantes no chão,
## silêncio interrompido só pela água das fontes [C]; paredes cobertas de runas que brilham com energia sutil [C].
## O salão em si (colunas, abertura central para as montanhas, planta, urnas, velas, procissão) é composição minha [A/O].
## Mármore: o livro diz pedra; mármore é adaptação. Monges só como silhuetas, sem interferir. Só variante amanhecer.
## Tudo é VISUAL: nada colide nem altera a simulação.
signal arena_event(name: String)   # "vitrais", "runas", "neve", "procissao": gancho para áudio ambiente (sino, ecos, fontes)

const STAINED_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled;
uniform float aspect = 0.35;
uniform float sun = 1.0;
uniform float alpha_k = 1.0;
uniform float floor_mode = 0.0;
void fragment() {
	vec2 uv = UV;
	float a = 1.0;
	if (uv.y < 0.176) {
		a = step(length(vec2((uv.x - 0.5) * 1.9, (uv.y - 0.176) * 5.4)), 0.95);
	}
	vec2 g = vec2(uv.x * 7.0, uv.y * 20.0);
	vec2 id = floor(g);
	vec2 f = fract(g);
	float h = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
	float h2 = fract(sin(dot(id, vec2(39.3, 11.1))) * 12345.6);
	vec3 c = vec3(0.9, 0.3, 0.25);
	if (h < 0.2) c = vec3(0.25, 0.45, 0.95);
	else if (h < 0.4) c = vec3(0.95, 0.75, 0.2);
	else if (h < 0.6) c = vec3(0.3, 0.8, 0.45);
	else if (h < 0.8) c = vec3(0.75, 0.35, 0.85);
	float lead = step(0.06, f.x) * step(f.x, 0.94) * step(0.06, f.y) * step(f.y, 0.94);
	c = mix(vec3(dot(c, vec3(0.33))), c, 0.7) * (0.45 + 0.4 * h2) * sun * (1.0 - 0.35 * uv.y);
	c = mix(vec3(0.03, 0.03, 0.05), c, lead);
	ALBEDO = c;
	ALPHA = a * alpha_k * (floor_mode > 0.5 ? lead * 0.8 : 1.0);
}
"""
const STAINED_FLOOR := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;
uniform float sun = 1.0;
uniform float shift = 0.0;
void fragment() {
	vec2 uv = vec2(UV.x, UV.y);
	vec2 g = vec2((uv.x + shift) * 7.0, uv.y * 17.0);
	vec2 id = floor(g);
	vec2 f = fract(g);
	float h = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 c = vec3(0.9, 0.3, 0.25);
	if (h < 0.2) c = vec3(0.25, 0.45, 0.95);
	else if (h < 0.4) c = vec3(0.95, 0.75, 0.2);
	else if (h < 0.6) c = vec3(0.3, 0.8, 0.45);
	else if (h < 0.8) c = vec3(0.75, 0.35, 0.85);
	float lead = step(0.08, f.x) * step(f.x, 0.92) * step(0.08, f.y) * step(f.y, 0.92);
	float edge = smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x) * smoothstep(0.0, 0.15, UV.y) * smoothstep(1.0, 0.85, UV.y);
	ALBEDO = c * lead * sun;
	ALPHA = lead * edge * 0.22 * sun;
}
"""
const RUNE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;
uniform vec4 col : source_color;
uniform float wave_x = -99.0;
uniform float base = 0.35;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float pulse = base + (1.0 - base) * smoothstep(3.0, 0.0, abs(wp.x - wave_x));
	pulse += 0.08 * sin(TIME * 1.3 + wp.x * 2.0);
	ALBEDO = col.rgb * pulse;
	ALPHA = pulse * 0.9;
}
"""
const SNOW_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform float density = 0.5;
uniform float height = 14.0;
uniform float drift = 0.0;
uniform float alpha = 0.55;
varying float va;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float h = fract(sin(dot(o.xz + vec2(o.y), vec2(12.9898, 78.233))) * 43758.5453);
	float t = fract(h * 4.0 + TIME * (0.05 + 0.04 * fract(h * 9.0)));
	float y = (1.0 - t) * height;
	vec3 wp = vec3(o.x + sin(TIME * 0.8 + h * 20.0) * 0.5 + drift * (1.0 - t) * 6.0, y, o.z);
	vec4 vv = VIEW_MATRIX * vec4(wp, 1.0);
	vv.xy += VERTEX.xy;
	POSITION = PROJECTION_MATRIX * vv;
	va = step(h, density) * alpha;
}
void fragment() {
	float d = 1.0 - length(UV - vec2(0.5)) * 2.0;
	ALBEDO = vec3(0.92, 0.96, 1.0);
	ALPHA = clamp(d, 0.0, 1.0) * va;
}
"""
const WATER_FALL := """
shader_type spatial;
render_mode unshaded, blend_mix, fog_disabled;
void fragment() {
	float s = sin(UV.x * 40.0) * 0.5 + 0.5;
	float flow = fract(UV.y * 3.0 - TIME * 2.0 + s * 0.4);
	ALBEDO = mix(vec3(0.55, 0.78, 0.95), vec3(1.0), flow * 0.6);
	ALPHA = 0.55 * smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x);
}
"""
const BASIN_WATER := """
shader_type spatial;
render_mode unshaded, fog_disabled;
void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);
	float ring = sin(r * 60.0 - TIME * 3.0) * 0.5 + 0.5;
	vec3 c = mix(vec3(0.20, 0.38, 0.50), vec3(0.65, 0.85, 0.95), ring * 0.35 + (0.5 - r) * 0.5);
	ALBEDO = c;
	ALPHA = smoothstep(0.5, 0.46, r);
}
"""

var clock := 0.0
var key: DirectionalLight3D
var env_ref: Environment
var key_base := 0.95
var amb_base := 0.32
var fog_base := 0.004
var stained_mats: Array = []
var floor_mats: Array = []
var rune_mat: ShaderMaterial
var snow_mats: Array = []
var candles: Array = []        # {n, l, g, ph}
var hang: Array = []           # {n, ph}
var sun_k := 1.0
var vit_t := -1.0
var next_vit := 10.0
var rune_t := -1.0
var next_rune := 16.0
var snow_t := -1.0
var next_snow := 24.0
var snow_gust := 0.0
var proc_t := -1.0
var next_proc := 13.0
var procession: Node3D
var meditators: Array = []
var urns: Array = []           # {n, x, broken}
var debris: Array = []
var puffs: Array = []
var chips := 0


func _marble_mats() -> Array:
	var n := FastNoiseLite.new()
	n.seed = 17
	n.frequency = 0.012
	var n2 := FastNoiseLite.new()
	n2.seed = 29
	n2.frequency = 0.05
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	var hm := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var v := sin((float(x) * 0.02 + float(y) * 0.012 + n.get_noise_2d(float(x), float(y)) * 6.0) * 3.0)
			var vein := smoothstep(0.92, 1.0, absf(v))
			var base := 0.80 + n2.get_noise_2d(float(x), float(y)) * 0.1
			var c := Color(base, base * 0.98, base * 0.96).lerp(Color(0.45, 0.46, 0.52), vein * 0.25)
			img.set_pixel(x, y, c)
			hm.set_pixel(x, y, Color(1.0 - vein * 0.4, 1.0 - vein * 0.4, 1.0 - vein * 0.4))
	hm.bump_map_to_normal_map(1.5)
	return [ImageTexture.create_from_image(img), ImageTexture.create_from_image(hm)]


func _marble(uv: Vector3, rough: float, tint := Color(1, 1, 1)) -> StandardMaterial3D:
	var mt := _marble_mats()
	var m := StandardMaterial3D.new()
	m.albedo_texture = mt[0]
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = mt[1]
	m.uv1_triplanar = true
	m.uv1_scale = uv
	m.roughness = rough
	m.metallic_specular = 0.8
	m.normal_scale = 0.12
	return m


func _shaded(code: String, params := {}) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var m := ShaderMaterial.new()
	m.shader = sh
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


func _mesh_quad(size: Vector2, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func build(host: Node3D) -> void:
	rng.seed = 5151
	var cloud_tex := _noise_tex(101, 0.012, 256, 128)
	var m_floor := _marble(Vector3(0.18, 0.18, 0.18), 0.22, Color(0.92, 0.90, 0.92))
	var m_wall := _marble(Vector3(0.14, 0.14, 0.14), 0.55, Color(0.78, 0.76, 0.78))
	var m_col := _marble(Vector3(0.3, 0.3, 0.3), 0.4, Color(0.88, 0.86, 0.88))
	var m_dark := _lit(Color(0.12, 0.10, 0.11), 0.9)
	var m_wood := _lit(Color(0.34, 0.20, 0.13), 0.8)
	var m_gold := _lit(Color(0.78, 0.62, 0.25), 0.35)
	m_gold.metallic = 0.7
	var m_clay := _lit(Color(0.58, 0.30, 0.20), 0.8)
	# ---------------- paisagem vista pela abertura central: cordilheira nevada ao amanhecer, nuvens e a Casa da Paz
	_shader_quad(GLOW_SHADER, Vector2(70, 40), Vector3(8.0, 6.0, -52.0), {"tint": Color(1.0, 0.78, 0.45, 0.35), "power": 2.2})
	_shader_quad(GLOW_SHADER, Vector2(6, 6), Vector3(10.0, 8.0, -51.5), {"tint": Color(1.0, 0.95, 0.8, 0.8), "power": 0.7})
	var snow_m := _lit(Color(0.60, 0.67, 0.82), 0.9)
	snow_m.rim_enabled = true
	snow_m.rim = 0.8
	snow_m.rim_tint = 0.7
	var shade_m := _lit(Color(0.26, 0.32, 0.50), 1.0)
	for i in 9:
		var mx := -48.0 + float(i) * 12.0
		var mh := 11.0 + float((i * 5) % 7) * 2.2
		var pk := _rock(Vector3(mx, mh * 0.2, -40.0 - float(i % 3) * 6.0), Vector3(10.0, mh, 8.0), 1100 + i)
		pk.material_override = snow_m if i % 2 == 0 else shade_m
	# Casa da Paz: pequeno templo no alto, entre nuvens [C]
	var cp := Vector3(-6.0, 11.0, -34.0)
	_box_lit(cp, Vector3(5.0, 1.6, 2.4), _lit(Color(0.82, 0.80, 0.82), 0.8), self)
	_box_lit(cp + Vector3(0, 1.4, 0), Vector3(6.0, 0.35, 3.0), _lit(Color(0.45, 0.20, 0.18), 0.9), self)
	_box_lit(cp + Vector3(0, 2.0, 0), Vector3(3.0, 0.9, 1.8), _lit(Color(0.80, 0.78, 0.80), 0.8), self)
	_shader_quad(GLOW_SHADER, Vector2(30, 5), cp + Vector3(0, -1.0, 2.0), {"tint": Color(1.0, 0.9, 0.85, 0.5), "power": 0.9})
	var cloud_s := Shader.new()
	cloud_s.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, depth_draw_never, fog_disabled;\nuniform sampler2D noise_tex;\nvoid fragment() {\n\tfloat n = texture(noise_tex, UV * vec2(2.0, 0.9) + vec2(TIME * 0.006, 0.0)).r;\n\tfloat e = smoothstep(0.0, 0.4, UV.y) * smoothstep(1.0, 0.6, UV.y);\n\tALBEDO = vec3(1.0, 0.92, 0.85);\n\tALPHA = smoothstep(0.5, 0.78, n) * e * 0.8;\n}\n"
	for cy in [{"y": 7.0, "z": -30.0}, {"y": 16.0, "z": -36.0}, {"y": 2.0, "z": -26.0}]:
		var cm := ShaderMaterial.new()
		cm.shader = cloud_s
		cm.set_shader_parameter("noise_tex", cloud_tex)
		_mesh_quad(Vector2(150, 12), Vector3(0, float(cy["y"]), float(cy["z"])), cm)
	# neve caindo do lado de fora (entra um pouco pela abertura)
	var ssh := Shader.new()
	ssh.code = SNOW_SHADER
	for sl in [{"n": 220, "x": 22.0, "z0": -26.0, "z1": -7.5, "a": 0.5, "s": 0.07}, {"n": 50, "x": 3.0, "z0": -7.2, "z1": -3.8, "a": 0.55, "s": 0.06}]:
		var cnt := int(float(sl["n"]) * (1.0 if quality > 1 else 0.5))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var q := QuadMesh.new()
		q.size = Vector2(float(sl["s"]), float(sl["s"]))
		mm.mesh = q
		mm.instance_count = cnt
		for i in cnt:
			mm.set_instance_transform(i, Transform3D(Basis(), Vector3(rng.randf_range(-float(sl["x"]), float(sl["x"])), 0.0, rng.randf_range(float(sl["z0"]), float(sl["z1"])))))
		var sm := ShaderMaterial.new()
		sm.shader = ssh
		sm.set_shader_parameter("alpha", float(sl["a"]))
		sm.set_shader_parameter("density", 0.45)
		snow_mats.append(sm)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = sm
		mmi.custom_aabb = AABB(Vector3(-40, -2, -30), Vector3(80, 20, 30))
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	var terr := MeshInstance3D.new()   # terraço nevado do lado de fora (cobre a laje escura da Stage3D)
	var tp := PlaneMesh.new()
	tp.size = Vector2(80, 36)
	terr.mesh = tp
	terr.material_override = _lit(Color(0.62, 0.68, 0.80), 0.9)
	terr.position = Vector3(0, 0.006, -26.0)
	add_child(terr)
	# ---------------- salão: piso de mármore polido, parede de fundo com abertura em arco e dois vitrais
	var fl := MeshInstance3D.new()
	var fp := PlaneMesh.new()
	fp.size = Vector2(46, 14)
	fl.mesh = fp
	fl.material_override = m_floor
	fl.position = Vector3(0, 0.003, -0.5)
	add_child(fl)
	for i in 6:   # faixas de pedra escura marcando o piso (runas/linhas do templo)
		_box_lit(Vector3(-10.0 + float(i) * 4.0, 0.008, -0.5), Vector3(0.05, 0.006, 12.0), _lit(Color(0.35, 0.33, 0.38), 0.4), self)
	var wz := -6.6
	_slab_box(Vector3(-7.6, 4.5, wz), Vector3(11.6, 9.0, 1.2), m_wall)     # parede à esquerda da abertura
	_slab_box(Vector3(7.6, 4.5, wz), Vector3(11.6, 9.0, 1.2), m_wall)
	_slab_box(Vector3(0, 7.4, wz), Vector3(4.0, 3.2, 1.2), m_wall)         # sobre a abertura
	_slab_box(Vector3(0, 9.4, wz), Vector3(46.0, 1.0, 1.4), m_col)         # friso superior
	# anel do arco da abertura central
	for i in 13:
		var a := PI * float(i) / 12.0
		var seg := _slab_box(Vector3(cos(a) * 1.9, 4.6 + sin(a) * 1.9, wz + 0.1), Vector3(0.5, 0.5, 1.4), m_col)
		seg.rotation.z = a + PI * 0.5
	for sx in [-1.0, 1.0]:
		_slab_box(Vector3(sx * 1.9, 2.3, wz + 0.1), Vector3(0.55, 4.6, 1.4), m_col)
	# vitrais (arcos com painéis de vidro colorido, luz do sol passando) [C]
	for sx in [-3.9, 3.9]:
		var sm := _shaded(STAINED_SHADER, {"aspect": 0.36, "sun": 1.0})
		stained_mats.append(sm)
		_mesh_quad(Vector2(1.9, 5.4), Vector3(sx, 4.1, wz + 0.62), sm)
		_slab_box(Vector3(sx - 1.05, 4.1, wz + 0.55), Vector3(0.2, 5.4, 0.3), m_col)
		_slab_box(Vector3(sx + 1.05, 4.1, wz + 0.55), Vector3(0.2, 5.4, 0.3), m_col)
		_slab_box(Vector3(sx, 1.35, wz + 0.55), Vector3(2.3, 0.2, 0.34), m_col)
	# colunas e pilastras com capitel e base (esculturas de pedra) [C]
	for cx in [-5.9, -1.9, 1.9, 5.9]:
		_slab_box(Vector3(cx, 0.15, -5.7), Vector3(0.95, 0.3, 0.95), m_col)
		var cy := CylinderMesh.new()
		cy.top_radius = 0.34
		cy.bottom_radius = 0.38
		cy.height = 7.6
		cy.radial_segments = 14
		var cmi := MeshInstance3D.new()
		cmi.mesh = cy
		cmi.material_override = m_col
		cmi.position = Vector3(cx, 4.1, -5.7)
		add_child(cmi)
		_slab_box(Vector3(cx, 8.05, -5.7), Vector3(1.0, 0.5, 1.0), m_col)
		for k in 6:   # caneluras esculpidas
			var kx: float = float(cx) + cos(float(k) / 6.0 * TAU) * 0.36
			var kz: float = -5.7 + sin(float(k) / 6.0 * TAU) * 0.36
			_slab_box(Vector3(kx, 4.1, kz), Vector3(0.04, 7.0, 0.04), _lit(Color(0.60, 0.58, 0.62), 0.6))
	# ---------------- runas brilhantes em faixas nas paredes (MultiMesh, pulsam em onda) [C]
	rune_mat = _shaded(RUNE_SHADER, {"col": Color(1.0, 0.82, 0.45), "wave_x": -99.0, "base": 0.35})
	var strokes: Array = []
	for g in 54:
		var gx := -13.2 + float(g) * 0.49
		if absf(gx) < 2.3 or (absf(gx) > 3.0 and absf(gx) < 4.8):
			pass
		for s in rng.randi_range(2, 4):
			var ang := float(rng.randi_range(0, 3)) * PI * 0.25
			var cx2 := gx + rng.randf_range(-0.07, 0.07)
			var cy2 := 1.0 + rng.randf_range(-0.12, 0.12)
			strokes.append([Vector3(cx2, cy2, wz + 0.66), ang, rng.randf_range(0.12, 0.26)])
	for g in 20:   # coluna de runas em cada lado da abertura
		var gy := 1.6 + float(g) * 0.28
		for sgn in [-1.0, 1.0]:
			for s in 2:
				strokes.append([Vector3(sgn * 2.4 + rng.randf_range(-0.05, 0.05), gy + rng.randf_range(-0.05, 0.05), wz + 0.66), float(rng.randi_range(0, 3)) * PI * 0.25, rng.randf_range(0.1, 0.2)])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var rq := QuadMesh.new()
	rq.size = Vector2(1.0, 0.03)
	mm.mesh = rq
	mm.instance_count = strokes.size()
	for i in strokes.size():
		var st: Array = strokes[i]
		var b := Basis(Vector3(0, 0, 1), float(st[1])).scaled(Vector3(float(st[2]), 1.0, 1.0))
		mm.set_instance_transform(i, Transform3D(b, st[0]))
	var rmi := MultiMeshInstance3D.new()
	rmi.multimesh = mm
	rmi.material_override = rune_mat
	rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rmi)
	# ---------------- manchas de luz colorida dos vitrais no piso (padrões dançantes) [C]
	for sx in [-3.9, 3.9]:
		var fm := _shaded(STAINED_FLOOR, {"sun": 1.0, "shift": 0.0})
		floor_mats.append(fm)
		var fq := _mesh_quad(Vector2(1.9, 5.4), Vector3(sx * 0.75 + 0.9, 0.015, -1.8), fm, Vector3(-90, 0, 0))
		fq.scale = Vector3(1.0, 1.0, 1.0)
	# ---------------- fontes com água fluindo [C: som suave da água nas fontes]
	for fxp in [-4.4, 4.4]:
		var basin := CylinderMesh.new()
		basin.top_radius = 0.95
		basin.bottom_radius = 0.8
		basin.height = 0.55
		basin.radial_segments = 16
		var bmi := MeshInstance3D.new()
		bmi.mesh = basin
		bmi.material_override = m_col
		bmi.position = Vector3(fxp, 0.28, -3.9)
		add_child(bmi)
		_mesh_quad(Vector2(1.7, 1.7), Vector3(fxp, 0.56, -3.9), _shaded(BASIN_WATER), Vector3(-90, 0, 0))
		_seg(Vector3(fxp, 0.5, -3.9), Vector3(fxp, 1.7, -3.9), 0.09, 0.07, m_col, self, 8)
		_blob(Vector3(fxp, 1.8, -3.9), Vector3(0.26, 0.18, 0.26), 1200 + int(fxp), m_col, self)
		_mesh_quad(Vector2(0.26, 1.2), Vector3(fxp, 1.1, -3.7), _shaded(WATER_FALL))
	# ---------------- velas em suportes dourados (luz quente), lanternas penduradas que balançam, urnas de barro
	for cxp in [-2.9, 2.9, -7.0, 7.0]:
		var cn := Node3D.new()
		cn.position = Vector3(cxp, 0.0, -3.2)
		add_child(cn)
		_seg(Vector3(0, 0, 0), Vector3(0, 1.3, 0), 0.04, 0.03, m_gold, cn, 6)
		_blob(Vector3(0, 1.32, 0), Vector3(0.14, 0.04, 0.14), 1300 + int(cxp * 3.0), m_gold, cn)
		_seg(Vector3(0, 1.35, 0), Vector3(0, 1.62, 0), 0.04, 0.04, _lit(Color(0.95, 0.9, 0.78), 0.8), cn, 6)
		var fg := Node3D.new()
		fg.position = Vector3(0, 1.66, 0)
		cn.add_child(fg)
		var fc := CylinderMesh.new()
		fc.top_radius = 0.0
		fc.bottom_radius = 0.045
		fc.height = 0.15
		fc.radial_segments = 5
		var fmi := MeshInstance3D.new()
		fmi.mesh = fc
		fmi.material_override = _unshaded(Color(1.0, 0.82, 0.45, 0.95))
		fmi.position = Vector3(0, 0.075, 0)
		fg.add_child(fmi)
		_shader_quad(GLOW_SHADER, Vector2(1.1, 1.1), cn.position + Vector3(0, 1.75, 0.2), {"tint": Color(1.0, 0.7, 0.35, 0.5), "power": 1.8})
		var gl: MeshInstance3D = get_child(get_child_count() - 1)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.4)
		l.light_energy = 0.9
		l.omni_range = 5.0
		l.position = cn.position + Vector3(0, 1.8, 0.4)
		add_child(l)
		candles.append({"n": cn, "l": l, "g": fg, "glow": gl, "ph": rng.randf() * 6.0})
	for lx in [-3.0, 3.0, 0.0]:
		var ln := Node3D.new()
		ln.position = Vector3(lx, 7.4, -4.8)
		add_child(ln)
		_seg(Vector3(0, 0, 0), Vector3(0, 1.6, 0), 0.015, 0.015, m_dark, ln, 3)
		_box_lit(Vector3(0, -0.2, 0), Vector3(0.3, 0.45, 0.3), m_gold, ln)
		_box_lit(Vector3(0, -0.2, 0), Vector3(0.22, 0.36, 0.22), _unshaded(Color(1.0, 0.8, 0.5, 0.9)), ln)
		hang.append({"n": ln, "ph": rng.randf() * 6.0})
	for ux in [-6.7, 2.1, 6.8]:
		var un := Node3D.new()
		un.position = Vector3(ux, 0.0, -3.0 - rng.randf() * 0.8)
		add_child(un)
		var ur := CylinderMesh.new()
		ur.top_radius = 0.18
		ur.bottom_radius = 0.2
		ur.height = 0.7
		ur.radial_segments = 10
		var umi := MeshInstance3D.new()
		umi.mesh = ur
		umi.material_override = m_clay
		umi.position = Vector3(0, 0.35, 0)
		un.add_child(umi)
		_blob(Vector3(0, 0.5, 0), Vector3(0.3, 0.3, 0.3), 1400 + int(ux * 3.0), m_clay, un)
		urns.append({"n": un, "x": ux, "broken": false})
	# ---------------- monges em meditação (silhuetas sentadas, só ambientação) e procissão de monges que atravessa o fundo [C]
	var robe := _lit(Color(0.42, 0.18, 0.12), 1.0)
	var robe2 := _lit(Color(0.78, 0.60, 0.22), 1.0)
	for mp in [Vector3(-8.2, 0.0, -2.6), Vector3(8.6, 0.0, -2.2)]:
		var mn := Node3D.new()
		mn.position = mp
		add_child(mn)
		_blob(Vector3(0, 0.35, 0), Vector3(0.5, 0.34, 0.45), 1500 + int(mp.x), robe, mn)
		_blob(Vector3(0, 0.85, 0), Vector3(0.28, 0.4, 0.22), 1510 + int(mp.x), robe, mn)
		_blob(Vector3(0, 1.3, 0), Vector3(0.14, 0.16, 0.14), 1520 + int(mp.x), _lit(Color(0.28, 0.2, 0.15), 0.9), mn)
		meditators.append({"n": mn, "ph": rng.randf() * 6.0})
	procession = Node3D.new()
	procession.visible = false
	add_child(procession)
	for i in 4:
		var pn := Node3D.new()
		pn.position = Vector3(-float(i) * 1.5, 0.0, 0.0)
		procession.add_child(pn)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.16
		cone.bottom_radius = 0.34
		cone.height = 1.4
		cone.radial_segments = 8
		var cmi := MeshInstance3D.new()
		cmi.mesh = cone
		cmi.material_override = robe if i % 2 == 0 else robe2
		cmi.position = Vector3(0, 0.7, 0)
		pn.add_child(cmi)
		_blob(Vector3(0, 1.5, 0), Vector3(0.12, 0.14, 0.12), 1530 + i, _lit(Color(0.28, 0.2, 0.15), 0.9), pn)
	procession.position = Vector3(-10.0, 0.0, -5.0)
	# ---------------- ipê rosa fora da abertura e poeira dourada na luz
	var ipe_m := _lit(Color(0.85, 0.45, 0.62), 0.9)
	for ip in [Vector3(-2.2, 0.0, -14.0), Vector3(2.8, 0.0, -17.0)]:
		_seg(ip, ip + Vector3(0.2, 3.2, 0), 0.2, 0.12, _lit(Color(0.22, 0.15, 0.13), 1.0), self, 6)
		for j in 6:
			_blob(ip + Vector3(rng.randf_range(-1.1, 1.1), 3.2 + rng.randf_range(0.0, 1.3), rng.randf_range(-0.6, 0.6)), Vector3(0.7, 0.45, 0.6), 1600 + j + int(ip.x), ipe_m, self)
	for i in 3:
		_shader_quad(RAY_SHADER, Vector2(1.5, 9.0), Vector3(-1.0 + float(i) * 0.9, 4.0, -4.0), {"tint": Color(1.0, 0.82, 0.55, 0.10), "phase": float(i) * 1.8})
		var rq2: MeshInstance3D = get_child(get_child_count() - 1)
		rq2.rotation_degrees.z = 22.0
	# teto escuro acima do enquadramento
	_box_lit(Vector3(0, 10.4, -2.0), Vector3(46.0, 0.6, 10.0), m_dark, self)


func _slab_box(pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	return _box_lit(pos, size, m, self)


## Sol nascente atrás do templo: luz dourada rasante vindo da abertura; preenchimento frio do céu.
func post_build(k: DirectionalLight3D, fill: DirectionalLight3D, e: Environment) -> void:
	key = k
	env_ref = e
	k.rotation_degrees = Vector3(-20, 168, 0)
	k.light_color = Color(1.0, 0.82, 0.58)
	k.light_energy = key_base
	fill.rotation_degrees = Vector3(-30, -20, 0)
	fill.light_color = Color(0.70, 0.78, 1.0)
	fill.light_energy = 0.55
	e.ambient_light_energy = amb_base
	fog_base = e.fog_density if e.fog_enabled else 0.004


# ---------------------------------------------------------------- eventos e interação (só visuais)
## Intro: câmera parte de frente, olhando o arco e os vitrais e o evento-assinatura dispara no plano de apresentação.
func _init() -> void:
	intro_a = {"pos": Vector3(0.0, 1.0, 11.0), "look": Vector3(0.0, 3.2, -9.0), "fov": 36.0}
func _do_beat() -> void:
	next_vit = 0.0
	next_rune = 1.0


func tick(dt: float, fill: DirectionalLight3D) -> void:
	clock += dt
	# luz dos vitrais passa lentamente pelo piso; 1) nuvem cobre o sol e depois libera um feixe forte
	next_vit -= dt
	if next_vit <= 0.0 and vit_t < 0.0:
		vit_t = 0.0
		next_vit = rng.randf_range(20.0, 30.0)
		arena_event.emit("vitrais")
	var sun := 1.0
	if vit_t >= 0.0:
		vit_t += dt
		var u := vit_t / 6.0
		sun = 1.0 - 0.7 * sin(clampf(u * 2.0, 0.0, 1.0) * PI * 0.5) if u < 0.5 else 0.3 + 0.9 * sin(clampf((u - 0.5) * 2.0, 0.0, 1.0) * PI * 0.5)
		if u >= 1.0:
			vit_t = -1.0
	sun_k = move_toward(sun_k, sun, dt * 2.0)
	for sm in stained_mats:
		(sm as ShaderMaterial).set_shader_parameter("sun", sun_k)
	for fm in floor_mats:
		(fm as ShaderMaterial).set_shader_parameter("sun", sun_k)
		(fm as ShaderMaterial).set_shader_parameter("shift", sin(clock * 0.15) * 0.25)
	if key != null:
		key.light_energy = key_base * (0.5 + 0.5 * sun_k)
	# 2) pulso das runas: onda dourada percorre as paredes
	next_rune -= dt
	if next_rune <= 0.0 and rune_t < 0.0:
		rune_t = 0.0
		next_rune = rng.randf_range(22.0, 34.0)
		arena_event.emit("runas")
	if rune_t >= 0.0:
		rune_t += dt
		rune_mat.set_shader_parameter("wave_x", lerpf(-14.0, 14.0, rune_t / 3.5))
		rune_mat.set_shader_parameter("base", 0.35 + 0.2 * sin(clampf(rune_t / 3.5, 0.0, 1.0) * PI))
		if rune_t >= 3.5:
			rune_t = -1.0
			rune_mat.set_shader_parameter("wave_x", -99.0)
			rune_mat.set_shader_parameter("base", 0.35)
	# 3) rajada de neve entra pela abertura, balança lanternas e faz as velas oscilarem
	next_snow -= dt
	if next_snow <= 0.0 and snow_t < 0.0:
		snow_t = 0.0
		next_snow = rng.randf_range(30.0, 44.0)
		arena_event.emit("neve")
	if snow_t >= 0.0:
		snow_t += dt
		snow_gust = sin(clampf(snow_t / 5.0, 0.0, 1.0) * PI)
		if snow_t >= 5.0:
			snow_t = -1.0
			snow_gust = 0.0
	for sm in snow_mats:
		(sm as ShaderMaterial).set_shader_parameter("drift", snow_gust * 1.4)
		(sm as ShaderMaterial).set_shader_parameter("density", 0.45 + 0.5 * snow_gust)
	for c in candles:
		var fk := 0.85 + 0.15 * sin(clock * 9.0 + float(c["ph"])) + 0.05 * sin(clock * 21.0)
		fk *= 1.0 - 0.7 * snow_gust * (0.5 + 0.5 * sin(clock * 14.0 + float(c["ph"])))
		(c["l"] as OmniLight3D).light_energy = 0.9 * fk
		(c["g"] as Node3D).scale = Vector3(1.0, 0.5 + fk, 1.0)
		((c["glow"]) as Node3D).visible = fk > 0.25
	for h in hang:
		(h["n"] as Node3D).rotation.z = sin(clock * 0.9 + float(h["ph"])) * (0.03 + 0.18 * snow_gust)
	# 4) procissão de monges atravessa o fundo, devagar
	next_proc -= dt
	if next_proc <= 0.0 and proc_t < 0.0:
		proc_t = 0.0
		next_proc = rng.randf_range(34.0, 50.0)
		procession.visible = true
		arena_event.emit("procissao")
	if proc_t >= 0.0:
		proc_t += dt
		procession.position.x = lerpf(-11.0, 12.0, proc_t / 16.0)
		for i in procession.get_child_count():
			procession.get_child(i).position.y = absf(sin(clock * 2.4 + float(i))) * 0.03
		if proc_t >= 16.0:
			proc_t = -1.0
			procession.visible = false
	# monges meditando respiram
	for m in meditators:
		(m["n"] as Node3D).scale.y = 1.0 + sin(clock * 0.9 + float(m["ph"])) * 0.012
	# urnas quebradas e poeira de pedra
	for d in debris.duplicate():
		var dn: MeshInstance3D = d["n"]
		var dv: Vector3 = d["v"]
		if not bool(d["rest"]):
			dv.y -= 12.0 * dt
			dn.position += dv * dt
			dn.rotation += Vector3(dv.z, dv.x, dv.y) * dt * 2.0
			if dn.position.y < 0.03:
				dn.position.y = 0.03
				d["rest"] = true
		d["v"] = dv
	for pf in puffs.duplicate():
		var n: MeshInstance3D = pf["n"]
		pf["t"] = float(pf["t"]) + dt
		n.position.y += dt * 0.5
		n.scale = Vector3.ONE * (1.0 + float(pf["t"]) * 1.4)
		(n.material_override as StandardMaterial3D).albedo_color.a = 0.3 * (1.0 - float(pf["t"]) / 0.8)
		if float(pf["t"]) >= 0.8:
			n.queue_free()
			puffs.erase(pf)


func _puff(pos: Vector3, c: Color) -> void:
	if puffs.size() > 10:
		return
	var pf := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.45, 0.25, 0.3)
	pf.mesh = bx
	pf.material_override = _unshaded(Color(c.r, c.g, c.b, 0.3))
	pf.position = pos
	pf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pf)
	puffs.append({"n": pf, "t": 0.0})


func on_hit(x: float, heavy: bool) -> void:
	_puff(Vector3(x, 0.12, 0.4), Color(0.85, 0.83, 0.88))
	if heavy and chips < 8:   # lascas de mármore e pequenas marcas no piso polido
		chips += 1
		var d := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		var s := 0.25 + rng.randf() * 0.25
		pm.size = Vector2(s, s * 0.7)
		d.mesh = pm
		d.material_override = _lit(Color(0.55, 0.53, 0.58, 0.7), 0.9)
		d.position = Vector3(x, 0.014, 0.4 + rng.randf_range(-0.8, 0.8))
		add_child(d)
	if heavy:   # urnas de barro se quebram (as colunas e o templo nunca são danificados)
		for u in urns:
			if not bool(u["broken"]) and absf(float(u["x"]) - x) < 1.4:
				u["broken"] = true
				var un: Node3D = u["n"]
				un.visible = false
				for i in 8:
					var sh := MeshInstance3D.new()
					var bx := BoxMesh.new()
					bx.size = Vector3(rng.randf_range(0.08, 0.18), 0.03, rng.randf_range(0.08, 0.16))
					sh.mesh = bx
					sh.material_override = _lit(Color(0.58, 0.30, 0.20), 0.8)
					sh.position = un.position + Vector3(0, 0.4, 0)
					add_child(sh)
					debris.append({"n": sh, "v": Vector3(rng.randf_range(-2.0, 2.0), rng.randf_range(2.0, 4.0), rng.randf_range(-0.5, 1.2)), "rest": false})
				_puff(un.position + Vector3(0, 0.3, 0.2), Color(0.70, 0.42, 0.32))
				break
