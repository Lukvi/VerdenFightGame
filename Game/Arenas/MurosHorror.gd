extends "res://Game/Arenas/ArenaKit.gd"
## Topo dos Muros do Horror — Noite de Tempestade. Módulo próprio da arena.
## [A] ADAPTAÇÃO VISUAL de "Prelúdio e Agouro": "Muros do Horror" é o nome popular da Fortaleza de Nagdaar [C]: torres altas que
## parecem tocar o céu e paredes de pedra negra [C]; à noite o céu de Nagdaar é coberto por nuvens espessas que se iluminam com
## intensos relâmpagos, a lua é encoberta por breves momentos, trovões [C] (cap. 44: Razor sentado no topo da fortaleza); chuva
## caindo, tochas fracas de chamas esverdeadas [C] (cap. 28/29). A passarela do topo, o parapeito, os estandartes sem brasão,
## a porta da torre e a silhueta da cidade pobre lá embaixo (telhados com musgo e fuligem [C]) são composição minha [O/A].
## Nenhum soldado ou ser vivo é mostrado. Tudo aqui é VISUAL: nada colide nem altera a simulação.
signal arena_event(name: String)   # "raio", "tempestade", "chamas", "bandeira": gancho para áudio ambiente/trovão

const STORM_CLOUD := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled;
uniform sampler2D noise_tex;
uniform vec4 tint : source_color;
uniform float drift = 0.01;
uniform float flash = 0.0;
void fragment() {
	vec2 uv = UV * vec2(1.8, 0.9) + vec2(TIME * drift, 0.0);
	float n = texture(noise_tex, uv).r * 0.6 + texture(noise_tex, uv * 2.3 + vec2(0.3, TIME * drift * 0.7)).r * 0.4;
	float edge = smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y);
	vec3 c = tint.rgb * (0.45 + 0.8 * n) + vec3(0.55, 0.65, 1.0) * flash * (0.35 + 0.9 * n);
	ALBEDO = c;
	ALPHA = smoothstep(0.36, 0.68, n) * edge * tint.a;
}
"""
const FLASH_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;
uniform float flash = 0.0;
void fragment() {
	ALBEDO = vec3(0.50, 0.60, 1.0) * flash;
	ALPHA = flash * 0.55;
}
"""
const RAIN_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform float speed = 16.0;
uniform float density = 0.6;
uniform float height = 12.0;
uniform float alpha = 0.32;
varying float va;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float h = fract(sin(dot(o.xz + vec2(o.y), vec2(12.9898, 78.233))) * 43758.5453);
	float t = fract(h * 5.0 + TIME * speed / height * (0.85 + 0.3 * fract(h * 7.0)));
	float y = (1.0 - t) * height;
	vec3 wp = vec3(o.x + y * 0.10, y, o.z);
	vec4 vv = VIEW_MATRIX * vec4(wp, 1.0);
	vv.xy += vec2(VERTEX.x + VERTEX.y * 0.10, VERTEX.y);
	POSITION = PROJECTION_MATRIX * vv;
	va = step(h, density) * alpha;
}
void fragment() {
	ALBEDO = vec3(0.62, 0.72, 1.0);
	ALPHA = va * (1.0 - abs(UV.x - 0.5) * 2.0) * (0.4 + 0.6 * UV.y);
}
"""
const PUDDLE_SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec4 sky_hi : source_color;
uniform vec4 sky_lo : source_color;
uniform float flash = 0.0;
uniform vec2 hit_pos = vec2(0.0);
uniform float hit_age = 9.0;
uniform float rain = 1.0;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = UV - vec2(0.5);
	float edge = smoothstep(0.5, 0.34, length(p));
	vec3 c = mix(sky_lo.rgb, sky_hi.rgb, UV.y) * (0.8 + flash * 2.5) + vec3(0.5, 0.6, 1.0) * flash * 1.4;
	vec2 g = wp.xz * 2.4;
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float h = fract(sin(dot(id, vec2(12.9, 78.2))) * 43758.5);
	float t = fract(TIME * 0.8 + h);
	float ring = smoothstep(0.05, 0.0, abs(length(f) - t * 0.5)) * (1.0 - t) * rain;
	c += vec3(0.6, 0.7, 0.95) * ring * 0.6;
	float hd = length(wp.xz - hit_pos);
	float hring = smoothstep(0.10, 0.0, abs(hd - hit_age * 3.0)) * clamp(1.0 - hit_age, 0.0, 1.0);
	c += vec3(0.85, 0.9, 1.0) * hring * 0.9;
	ALBEDO = c;
	ALPHA = edge * 0.9;
}
"""

var key: DirectionalLight3D
var env_ref: Environment
var key_base := 0.75
var amb_base := 0.30
var fog_base := 0.012
var clock := 0.0
var flash := 0.0
var flash_seq: Array = []      # [(tempo, intensidade)...] do raio atual
var flash_t := -1.0
var bolt: Node3D
var next_bolt := 5.0
var storm := 0.0               # 0..1 intensidade extra da tempestade
var storm_t := 0.0
var next_storm := 28.0
var flames: Array = []         # {n: Node3D, l: OmniLight3D, g: Node3D, ph}
var flame_out := 0.0
var next_flame := 22.0
var banners: Array = []        # {n, ph, pole}
var torn: Node3D
var torn_t := -1.0
var next_tear := 34.0
var tore := false
var rain_mats: Array = []
var puddle_mat: ShaderMaterial
var cloud_mats: Array = []
var flash_mat: ShaderMaterial
var hit_age := 9.0
var puffs: Array = []
var cracks := 0


func build(host: Node3D) -> void:
	rng.seed = 909
	var tex := _brick_textures(6, 9, Color(0.20, 0.19, 0.21), 5)
	var tex_floor := _brick_textures(3, 3, Color(0.19, 0.19, 0.22), 9)
	var m_wall := _stone_mat(tex, Vector3(0.32, 0.32, 0.32), 0.85)
	var m_tower := _stone_mat(tex, Vector3(0.26, 0.26, 0.26), 0.8)
	var m_floor := _stone_mat(tex_floor, Vector3(0.18, 0.18, 0.18), 0.9, 0.5)   # pedra molhada: mais lisa
	var m_dark := _lit(Color(0.05, 0.05, 0.07), 0.9)
	var m_iron := _lit(Color(0.10, 0.10, 0.12), 0.45)
	m_iron.metallic = 0.6
	var cloud_tex := _noise_tex(41, 0.012, 256, 128)
	# ---------------- céu: lua encoberta, camadas de nuvens pesadas, clarão dos relâmpagos
	_shader_quad(GLOW_SHADER, Vector2(26, 26), Vector3(7.0, 12.0, -39.5), {"tint": Color(0.55, 0.62, 0.9, 0.55), "power": 1.8})
	_shader_quad(GLOW_SHADER, Vector2(5.5, 5.5), Vector3(7.0, 12.0, -39.2), {"tint": Color(0.88, 0.92, 1.0, 1.0), "power": 0.5})
	for cl in [{"y": 15.0, "z": -38.0, "t": Color(0.10, 0.12, 0.22, 0.95), "d": 0.010}, {"y": 9.5, "z": -37.0, "t": Color(0.08, 0.09, 0.16, 0.95), "d": 0.016}, {"y": 4.5, "z": -36.0, "t": Color(0.07, 0.08, 0.13, 0.95), "d": 0.022}]:
		var sm := _shader_quad(STORM_CLOUD, Vector2(150, 18), Vector3(0, float(cl["y"]), float(cl["z"])), {"noise_tex": cloud_tex, "tint": cl["t"], "drift": cl["d"], "flash": 0.0})
		cloud_mats.append(sm)
	flash_mat = _shader_quad(FLASH_SHADER, Vector2(170, 90), Vector3(0, 14.0, -34.0), {"flash": 0.0})
	# ---------------- cidade lá embaixo e torres da fortaleza ao fundo
	var roof := _lit(Color(0.06, 0.06, 0.09), 1.0)
	for i in 22:
		var hx := -34.0 + float(i) * 3.2 + rng.randf_range(-0.6, 0.6)
		var hh := rng.randf_range(0.8, 2.0)
		_box_lit(Vector3(hx, 0.4 + hh * 0.5 - 1.2, -26.0 - rng.randf() * 3.0), Vector3(rng.randf_range(1.6, 2.8), hh, 1.6), roof, self)
		if i % 3 == 0:
			var w := _shader_quad(GLOW_SHADER, Vector2(0.35, 0.35), Vector3(hx, 0.5 - 1.2 + hh * 0.5, -25.0), {"tint": Color(1.0, 0.72, 0.4, 0.9), "power": 0.8})
	for tw in [{"x": -7.0, "z": -15.0, "r": 2.3, "h": 17.0}, {"x": 8.5, "z": -19.0, "r": 2.8, "h": 21.0}, {"x": -20.0, "z": -17.0, "r": 2.6, "h": 13.0}]:
		var tn := Node3D.new()
		tn.position = Vector3(float(tw["x"]), 0.0, float(tw["z"]))
		add_child(tn)
		_cyl_lit(Vector3.ZERO, float(tw["r"]), float(tw["h"]), m_tower, tn, 14)
		_cyl_lit(Vector3(0, float(tw["h"]), 0), float(tw["r"]) * 1.25, 0.8, m_wall, tn, 14)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = float(tw["r"]) * 1.2
		cone.height = float(tw["r"]) * 2.2
		cone.radial_segments = 14
		var cmi := MeshInstance3D.new()
		cmi.mesh = cone
		cmi.material_override = m_dark
		cmi.position = Vector3(0, float(tw["h"]) + 0.8 + float(tw["r"]) * 1.1, 0)
		tn.add_child(cmi)
		for s in 4:   # seteiras com luz fraca esverdeada
			var sy := 3.0 + float(s) * float(tw["h"]) * 0.22
			_box_lit(Vector3(float(tw["r"]) * 0.2, sy, float(tw["r"]) * 0.95), Vector3(0.22, 0.9, 0.12), _unshaded(Color(0.55, 1.0, 0.7, 0.7)), tn)
	# ---------------- passarela molhada do topo (lajes), poças, parapeito com ameias
	var floor_mi := MeshInstance3D.new()
	var fp := PlaneMesh.new()
	fp.size = Vector2(48, 12)
	floor_mi.mesh = fp
	floor_mi.material_override = m_floor
	floor_mi.position = Vector3(0, 0.003, -0.5)
	add_child(floor_mi)
	_slab(Vector3(0, -0.15, -7.3), Vector3(60, 0.3, 5.0), m_floor)
	var psh := Shader.new()
	psh.code = PUDDLE_SHADER
	puddle_mat = ShaderMaterial.new()
	puddle_mat.shader = psh
	puddle_mat.set_shader_parameter("sky_hi", Color(0.14, 0.17, 0.30))
	puddle_mat.set_shader_parameter("sky_lo", Color(0.30, 0.38, 0.52))
	for pp in [Vector3(-7.0, 0.012, -2.2), Vector3(-2.0, 0.012, -3.0), Vector3(4.0, 0.012, -2.4), Vector3(8.5, 0.012, -3.3), Vector3(-4.8, 0.012, 1.8), Vector3(2.0, 0.012, 2.6), Vector3(7.0, 0.012, 1.4)]:
		var pool := MeshInstance3D.new()
		var pq := PlaneMesh.new()
		pq.size = Vector2(rng.randf_range(2.2, 3.4), rng.randf_range(1.0, 1.5))
		pool.mesh = pq
		pool.material_override = puddle_mat
		pool.position = pp
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pool)
	_slab(Vector3(0, 0.65, -4.5), Vector3(48, 1.3, 1.0), m_wall)       # parapeito
	_slab(Vector3(0, 1.34, -4.5), Vector3(48, 0.1, 1.15), m_tower)     # coroamento
	for i in 22:
		_slab(Vector3(-23.0 + float(i) * 2.2, 1.75, -4.5), Vector3(1.25, 0.8, 1.0), m_wall)   # ameias
	for i in 22:   # musgo e fuligem escorrendo do parapeito [C: musgo e fuligem nas construções]
		if i % 4 == 1:
			_slab(Vector3(-23.0 + float(i) * 2.2, 0.55, -3.98), Vector3(0.5, 0.9, 0.03), _lit(Color(0.06, 0.09, 0.06, 0.8), 1.0))
	# torres laterais com porta para o interior da fortaleza
	for sx in [-1.0, 1.0]:
		var tn := Node3D.new()
		tn.position = Vector3(sx * 15.5, 0.0, -2.6)
		add_child(tn)
		_cyl_lit(Vector3.ZERO, 3.2, 13.0, m_tower, tn, 16)
		_cyl_lit(Vector3(0, 13.0, 0), 3.6, 0.9, m_wall, tn, 16)
		for s in 3:
			_box_lit(Vector3(-sx * 1.6, 4.0 + float(s) * 3.0, 2.95), Vector3(0.22, 1.0, 0.1), _unshaded(Color(0.55, 1.0, 0.7, 0.7)), tn)
	_slab(Vector3(-1.2, 1.5, -3.9), Vector3(1.5, 3.0, 0.12), m_dark)   # porta da torre [A]
	_slab(Vector3(-1.2, 3.15, -3.9), Vector3(1.8, 0.4, 0.2), m_wall)
	_unshaded_glow(Vector3(-1.2, 1.2, -3.75), Vector2(1.0, 2.4), Color(0.4, 1.0, 0.6, 0.18))
	# ---------------- braseiros e tochas de chama esverdeada [C]
	for fp2 in [Vector3(-3.0, 0.0, -3.4), Vector3(3.0, 0.0, -3.4), Vector3(-6.6, 2.0, -3.9), Vector3(6.6, 2.0, -3.9)]:
		_flame(fp2, m_iron, fp2.y > 0.5)
	# ---------------- estandartes sem brasão (cor neutra: não invento o emblema do reino) [A]
	var cloth_m := _lit(Color(0.11, 0.11, 0.15), 1.0)
	var cn := 0
	for bx in [-4.7, 0.5, 4.7]:
		var pole := _seg(Vector3(bx, 1.3, -4.4), Vector3(bx, 5.4, -4.4), 0.07, 0.05, m_iron, self, 6)
		_seg(Vector3(bx, 5.2, -4.4), Vector3(bx + 0.9, 5.2, -4.4), 0.04, 0.04, m_iron, self, 5)
		var pv := Node3D.new()
		pv.position = Vector3(bx + 0.5, 5.15, -4.4)
		add_child(pv)
		_box_lit(Vector3(0, -1.2, 0), Vector3(0.95, 2.4, 0.03), cloth_m, pv)
		_box_lit(Vector3(0, -2.45, 0), Vector3(0.95, 0.12, 0.04), _lit(Color(0.30, 0.30, 0.34), 0.8), pv)
		banners.append({"n": pv, "ph": float(cn) * 2.1, "pole": pole})
		cn += 1
	# ---------------- chuva (MultiMesh, animada inteira no shader) e névoa baixa
	var rsh := Shader.new()
	rsh.code = RAIN_SHADER
	for layer in [{"n": 260, "x": 26.0, "z0": -12.0, "z1": -3.0, "a": 0.55, "w": 0.045}, {"n": 60, "x": 9.0, "z0": 2.5, "z1": 7.0, "a": 0.28, "w": 0.030}]:
		var cnt := int(float(layer["n"]) * (1.0 if quality > 1 else 0.5))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var q := QuadMesh.new()
		q.size = Vector2(float(layer["w"]), 0.95)
		mm.mesh = q
		mm.instance_count = cnt
		for i in cnt:
			mm.set_instance_transform(i, Transform3D(Basis(), Vector3(rng.randf_range(-float(layer["x"]), float(layer["x"])), 0.0, rng.randf_range(float(layer["z0"]), float(layer["z1"])))))
		var rm := ShaderMaterial.new()
		rm.shader = rsh
		rm.set_shader_parameter("alpha", float(layer["a"]))
		rain_mats.append(rm)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = rm
		mmi.custom_aabb = AABB(Vector3(-40, -2, -20), Vector3(80, 20, 40))
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	for i in 3:
		_shader_quad(GLOW_SHADER, Vector2(16, 2.0), Vector3(-10.0 + float(i) * 10.0, 0.8, -2.0), {"tint": Color(0.45, 0.55, 0.75, 0.06), "power": 1.0})
	bolt = Node3D.new()
	bolt.visible = false
	add_child(bolt)


func _cyl_lit(pos: Vector3, r: float, h: float, m: Material, parent: Node3D, seg := 12) -> MeshInstance3D:
	var cy := CylinderMesh.new()
	cy.top_radius = r
	cy.bottom_radius = r
	cy.height = h
	cy.radial_segments = seg
	cy.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cy
	mi.material_override = m
	mi.position = pos + Vector3(0, h * 0.5, 0)
	parent.add_child(mi)
	return mi


func _unshaded_glow(pos: Vector3, size: Vector2, c: Color) -> void:
	_shader_quad(GLOW_SHADER, size, pos, {"tint": c, "power": 0.9})


## Braseiro (ou tocha de parede) de chama esverdeada com luz dinâmica que oscila.
func _flame(pos: Vector3, m_iron: Material, wall: bool) -> void:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	if not wall:
		_seg(Vector3(0, 0.0, 0), Vector3(0, 0.9, 0), 0.07, 0.07, m_iron, n, 6)
		_cyl_lit(Vector3(0, 0.9, 0), 0.38, 0.22, m_iron, n, 10)
	else:
		_seg(Vector3(0, 0.0, 0), Vector3(0, 0.55, 0), 0.05, 0.05, m_iron, n, 6)
	var base_y := 1.15 if not wall else 0.6
	var g := Node3D.new()
	g.position = Vector3(0, base_y, 0)
	n.add_child(g)
	var fm := _unshaded(Color(0.55, 1.0, 0.65, 0.9))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.2
	cone.height = 0.55
	cone.radial_segments = 6
	var fmi := MeshInstance3D.new()
	fmi.mesh = cone
	fmi.material_override = fm
	fmi.position = Vector3(0, 0.27, 0)
	g.add_child(fmi)
	for tg in [{"x": -0.12, "z": 0.0, "h": 0.42, "r": 0.13, "a": 0.25}, {"x": 0.11, "z": 0.05, "h": 0.5, "r": 0.12, "a": -0.3}, {"x": 0.0, "z": -0.1, "h": 0.36, "r": 0.11, "a": 0.1}]:
		var tc := CylinderMesh.new()
		tc.top_radius = 0.0
		tc.bottom_radius = float(tg["r"])
		tc.height = float(tg["h"])
		tc.radial_segments = 5
		var tmi := MeshInstance3D.new()
		tmi.mesh = tc
		tmi.material_override = _unshaded(Color(0.30, 0.95, 0.55, 0.85))
		tmi.position = Vector3(float(tg["x"]), 0.22 + float(tg["h"]) * 0.5, float(tg["z"]))
		tmi.rotation.z = float(tg["a"])
		g.add_child(tmi)
	var core := MeshInstance3D.new()
	var c2 := CylinderMesh.new()
	c2.top_radius = 0.0
	c2.bottom_radius = 0.1
	c2.height = 0.35
	c2.radial_segments = 6
	core.mesh = c2
	core.material_override = _unshaded(Color(0.9, 1.0, 0.85, 0.95))
	core.position = Vector3(0, 0.18, 0)
	g.add_child(core)
	_shader_quad(GLOW_SHADER, Vector2(1.7, 1.7), pos + Vector3(0, base_y + 0.3, 0.2), {"tint": Color(0.35, 1.0, 0.55, 0.55), "power": 1.8})
	var halo: Node3D = get_child(get_child_count() - 1)
	var l := OmniLight3D.new()
	l.light_color = Color(0.40, 1.0, 0.60)
	l.light_energy = 1.4
	l.omni_range = 7.0
	l.position = pos + Vector3(0, base_y + 0.4, 0.6)
	add_child(l)
	flames.append({"n": n, "l": l, "g": g, "ph": rng.randf() * 6.0, "halo": halo})


## Depois que a Stage3D cria as luzes: luar frio de frente, preenchimento esverdeado atrás (cor das chamas).
func post_build(k: DirectionalLight3D, fill: DirectionalLight3D, e: Environment) -> void:
	key = k
	env_ref = e
	k.rotation_degrees = Vector3(-40, 22, 0)
	k.light_color = Color(0.62, 0.70, 0.95)
	k.light_energy = key_base
	fill.rotation_degrees = Vector3(-15, -150, 0)
	fill.light_color = Color(0.32, 0.62, 0.50)
	fill.light_energy = 0.5
	e.ambient_light_energy = amb_base
	fog_base = e.fog_density if e.fog_enabled else 0.012


# ---------------------------------------------------------------- raios, tempestade, chamas, bandeira (só visuais)
func _make_bolt(x: float) -> void:
	for c in bolt.get_children():
		c.queue_free()
	var p := Vector3(x, 22.0, -33.0)
	var mat := _unshaded(Color(0.85, 0.92, 1.0, 1.0))
	var branch_n := 0
	while p.y > 3.0:
		var nx := p + Vector3(rng.randf_range(-1.6, 1.6), -rng.randf_range(1.2, 2.2), 0.0)
		_seg(p, nx, 0.07, 0.07, mat, bolt, 4)
		if rng.randf() < 0.28 and branch_n < 3:
			branch_n += 1
			var bp := nx
			for j in 3:
				var bn := bp + Vector3(rng.randf_range(0.4, 1.6) * signf(rng.randf() - 0.5), -rng.randf_range(0.8, 1.4), 0.0)
				_seg(bp, bn, 0.04, 0.04, mat, bolt, 4)
				bp = bn
		p = nx


func _start_flash() -> void:
	var x := rng.randf_range(-16.0, 16.0)
	_make_bolt(x)
	bolt.visible = true
	flash_seq = [[0.0, 1.0], [0.07, 0.25], [0.14, 0.85], [0.32, 0.2], [0.55, 0.0]]
	flash_t = 0.0
	arena_event.emit("raio")


## Intro: câmera parte baixa, olhando as torres e o céu e o evento-assinatura dispara no plano de apresentação.
func _init() -> void:
	intro_a = {"pos": Vector3(3.0, 0.6, 11.0), "look": Vector3(0.0, 3.4, -5.0), "fov": 40.0}
func _do_beat() -> void:
	_start_flash()


func tick(dt: float, fill: DirectionalLight3D) -> void:
	clock += dt
	# relâmpagos: sequência de pulsos (claro-escuro-claro), mais frequentes na tempestade forte
	next_bolt -= dt * (1.0 + storm * 1.6)
	if next_bolt <= 0.0 and flash_t < 0.0:
		next_bolt = rng.randf_range(9.0, 16.0)
		_start_flash()
	if flash_t >= 0.0:
		flash_t += dt
		var f := 0.0
		for i in flash_seq.size() - 1:
			var a: Array = flash_seq[i]
			var b: Array = flash_seq[i + 1]
			if flash_t >= float(a[0]) and flash_t < float(b[0]):
				f = lerpf(float(a[1]), float(b[1]), (flash_t - float(a[0])) / (float(b[0]) - float(a[0])))
		flash = f
		bolt.visible = flash_t < 0.2
		if flash_t >= 0.55:
			flash_t = -1.0
			flash = 0.0
			bolt.visible = false
	for cm in cloud_mats:
		(cm as ShaderMaterial).set_shader_parameter("flash", flash)
	flash_mat.set_shader_parameter("flash", flash)
	puddle_mat.set_shader_parameter("flash", flash)
	if key != null:
		key.light_energy = key_base + flash * 1.6
		env_ref.ambient_light_energy = amb_base + flash * 0.9
	# tempestade se intensifica: mais chuva, vento forte nos panos e névoa mais densa
	next_storm -= dt
	if next_storm <= 0.0 and storm_t <= 0.0:
		storm_t = 9.0
		next_storm = rng.randf_range(38.0, 55.0)
		arena_event.emit("tempestade")
	var target := 0.0
	if storm_t > 0.0:
		storm_t -= dt
		target = 1.0
	storm = move_toward(storm, target, dt * 0.4)
	for rm in rain_mats:
		(rm as ShaderMaterial).set_shader_parameter("density", 0.55 + 0.45 * storm)
		(rm as ShaderMaterial).set_shader_parameter("speed", 16.0 + 8.0 * storm)
	puddle_mat.set_shader_parameter("rain", 0.8 + 0.8 * storm)
	if env_ref != null and env_ref.fog_enabled:
		env_ref.fog_density = fog_base * (1.0 + 0.8 * storm)
	# rajada apaga as chamas e elas reacendem com um lampejo
	next_flame -= dt
	if next_flame <= 0.0 and flame_out <= 0.0:
		flame_out = 1.6
		next_flame = rng.randf_range(24.0, 36.0)
		arena_event.emit("chamas")
	var out_k := 1.0
	if flame_out > 0.0:
		flame_out -= dt
		out_k = clampf(absf(flame_out - 0.8) / 0.8, 0.0, 1.0) * 0.9 + 0.05
		if flame_out <= 0.0:
			out_k = 1.0
	for fl in flames:
		var fl_k: float = out_k * (0.8 + 0.25 * sin(clock * 11.0 + float(fl["ph"])) + 0.1 * sin(clock * 27.0))
		(fl["l"] as OmniLight3D).light_energy = 1.4 * fl_k
		var g: Node3D = fl["g"]
		g.scale = Vector3(1.0, 0.35 + 0.8 * fl_k, 1.0) * (1.0 + 0.1 * sin(clock * 17.0 + float(fl["ph"])))
		g.rotation.z = sin(clock * 6.0 + float(fl["ph"])) * (0.08 + 0.12 * storm)
		(fl["halo"] as Node3D).visible = fl_k > 0.2
	# estandartes ao vento
	var wind := 1.0 + 1.8 * storm
	for b in banners:
		var bn: Node3D = b["n"]
		if bn == torn:
			continue
		bn.rotation.x = sin(clock * 1.8 * wind + float(b["ph"])) * 0.16 * wind
		bn.rotation.y = sin(clock * 1.2 * wind + float(b["ph"]) * 1.3) * 0.25 * wind
	# uma bandeira é arrancada pelo vento (uma vez por luta)
	next_tear -= dt
	if next_tear <= 0.0 and not tore and not banners.is_empty():
		tore = true
		torn = banners[1]["n"]
		torn_t = 0.0
		arena_event.emit("bandeira")
	if torn != null and torn_t >= 0.0:
		torn_t += dt
		torn.position += Vector3(7.0 * dt, 1.2 * dt - torn_t * 1.1 * dt, -3.0 * dt)
		torn.rotation.z += dt * 4.0
		torn.rotation.y += dt * 2.0
		if torn_t > 3.0:
			torn.visible = false
			torn_t = -1.0
	# marcas e poeira de pedra dos golpes
	hit_age += dt
	puddle_mat.set_shader_parameter("hit_age", hit_age)
	for pf in puffs.duplicate():
		var n: MeshInstance3D = pf["n"]
		pf["t"] = float(pf["t"]) + dt
		n.position.y += dt * 0.5
		n.scale = Vector3.ONE * (1.0 + float(pf["t"]) * 1.4)
		(n.material_override as StandardMaterial3D).albedo_color.a = 0.32 * (1.0 - float(pf["t"]) / 0.8)
		if float(pf["t"]) >= 0.8:
			n.queue_free()
			puffs.erase(pf)


func on_hit(x: float, heavy: bool) -> void:
	if heavy:
		hit_age = 0.0
		puddle_mat.set_shader_parameter("hit_pos", Vector2(x, 0.4))
	if puffs.size() < 8:
		var pf := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.45, 0.25, 0.3)
		pf.mesh = bx
		pf.material_override = _unshaded(Color(0.62, 0.66, 0.78, 0.32))
		pf.position = Vector3(x, 0.12, 0.4)
		pf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pf)
		puffs.append({"n": pf, "t": 0.0})
	if heavy and cracks < 8:   # rachaduras acumuladas na laje (pedra racha, não amassa)
		cracks += 1
		var base := Vector3(x + rng.randf_range(-0.3, 0.3), 0.016, 0.4 + rng.randf_range(-0.8, 0.8))
		var ang := rng.randf() * TAU
		var p0 := base
		for j in 3:
			var p1 := p0 + Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(0.25, 0.5)
			_seg(p0, p1, 0.012, 0.008, _unshaded(Color(0.02, 0.02, 0.03)), self, 4)
			ang += rng.randf_range(-0.8, 0.8)
			p0 = p1
