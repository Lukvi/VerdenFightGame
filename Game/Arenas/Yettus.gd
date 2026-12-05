extends "res://Game/Arenas/ArenaKit.gd"
## Deserto Yettus — Minas de Flerin. Módulo próprio da arena.
## [A] ADAPTAÇÃO VISUAL de "Prelúdio e Agouro": Yettus é uma grande região de areia e enormes rochas sedimentares, com dunas
## espalhadas como ondas [C]; sol escaldante de dia e frio extremo à noite [C]; as grandes muralhas de Flerin ao longe [C];
## as minas de Flerin encravadas no coração do deserto, com pequenas cabanas e estruturas rústicas, trabalhadores como sombras
## sob o sol e o som de martelos e picaretas [C]; a entrada da mina colapsada por imensas rochas [C]; cânions [C].
## Composição, posição das peças, carroça/caixas/barris, cactos e arbustos secos são minha [O/A]. Só variante "dia" por enquanto.
## Tudo aqui é VISUAL: nada colide nem altera a simulação.
signal arena_event(name: String)   # "tempestade_areia", "desabamento", "redemoinho", "rajada": gancho para áudio ambiente

const BAND_ROCK := """
shader_type spatial;
uniform sampler2D grain : source_color;
uniform vec4 c1 : source_color;
uniform vec4 c2 : source_color;
uniform vec4 c3 : source_color;
uniform float scale = 2.0;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float g = texture(grain, wp.xz * 0.25 + wp.y * 0.1).r;
	float g2 = texture(grain, wp.xy * 0.6).r;
	float b = wp.y * scale + g2 * 0.8;
	float band = floor(b);
	float f = fract(b);
	float k = fract(sin(band * 12.9898) * 43758.5453);
	vec3 c = mix(c1.rgb, c2.rgb, k);
	c = mix(c, c3.rgb, step(0.78, k));
	c *= 0.72 + 0.5 * g;
	c *= 0.82 + 0.18 * smoothstep(0.0, 0.2, f) * (1.0 - smoothstep(0.9, 1.0, f));
	ALBEDO = c;
	ROUGHNESS = 0.95;
	RIM = 0.3;
	RIM_TINT = 0.7;
}
"""
const HEAT_SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float amp = 0.0022;
void fragment() {
	float mask = smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.7, UV.y);
	vec2 uv = SCREEN_UV;
	uv.x += sin(uv.y * 150.0 + TIME * 3.0) * amp * mask + sin(uv.y * 47.0 - TIME * 1.7) * amp * 0.7 * mask;
	ALBEDO = texture(screen_tex, uv).rgb;
}
"""
const STORM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled;
uniform sampler2D noise_tex;
uniform vec4 tint : source_color;
uniform float amount = 0.0;
void fragment() {
	vec2 uv = UV * vec2(2.0, 1.2) + vec2(TIME * 0.12, 0.0);
	float n = texture(noise_tex, uv).r * 0.6 + texture(noise_tex, uv * 2.7 + vec2(TIME * 0.2, 0.0)).r * 0.4;
	float h = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.55, UV.y);
	ALBEDO = tint.rgb * (0.7 + 0.5 * n);
	ALPHA = clamp(n * 1.3 + 0.1, 0.0, 1.0) * h * amount * tint.a;
}
"""
const STREAK_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
uniform float amount = 0.0;
uniform float span = 26.0;
varying float va;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float h = fract(sin(dot(o.yz, vec2(12.9898, 78.233))) * 43758.5453);
	float t = fract(h * 3.0 + TIME * (0.35 + 0.25 * fract(h * 5.0)));
	vec3 wp = vec3(-span * 0.5 + t * span, o.y + sin(TIME * 2.0 + h * 6.0) * 0.1, o.z);
	vec4 vv = VIEW_MATRIX * vec4(wp, 1.0);
	vv.xy += VERTEX.xy;
	POSITION = PROJECTION_MATRIX * vv;
	va = step(h, amount) * amount;
}
void fragment() {
	ALBEDO = vec3(0.95, 0.78, 0.55);
	ALPHA = va * 0.55 * (1.0 - abs(UV.y - 0.5) * 2.0) * (1.0 - abs(UV.x - 0.5) * 2.0);
}
"""

var clock := 0.0
var key: DirectionalLight3D
var env_ref: Environment
var key_base := 1.05
var amb_base := 0.5
var fog_base := 0.006
var cloth: Array = []          # {n, ph}
var puffs: Array = []
var dents := 0
var storm := 0.0
var storm_t := 0.0
var next_storm := 20.0
var storm_mats: Array = []
var streak_mat: ShaderMaterial
var next_collapse := 14.0
var rocks: Array = []          # {n, v, life}
var next_devil := 9.0
var devil_t := -1.0
var devil: Node3D
var devil_bits: Array = []
var next_gust := 7.0
var gust := 0.0
var breakables: Array = []     # {n, x, kind, broken}
var debris: Array = []         # {n, v, rest}
var workers: Array = []        # {n, x0, sp, ph}
var mine_x := 5.4
var variant := ""           # "" = dia; "noite" = mesmo deserto sob a lua (feita por Stage3D antes do build)
var fires: Array = []         # {l: OmniLight3D, g: ShaderMaterial, ph}


func _band_mat(c1: Color, c2: Color, c3: Color, grain: Texture2D, scale := 2.0) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = BAND_ROCK
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("grain", grain)
	m.set_shader_parameter("c1", c1)
	m.set_shader_parameter("c2", c2)
	m.set_shader_parameter("c3", c3)
	m.set_shader_parameter("scale", scale)
	return m


func build(host: Node3D) -> void:
	rng.seed = 1717
	var grain := _noise_tex(61, 0.05, 256, 256)
	var sand_pair := _sand_pair(Color(0.56, 0.42, 0.28), Color(0.80, 0.66, 0.48), 14, 0.5)
	var m_sand := _sand_mat(sand_pair, Vector3(5.0, 2.0, 1.0))
	var m_far_sand := _sand_mat(sand_pair, Vector3(14.0, 6.0, 1.0))
	for fm in [m_sand, m_far_sand]:   # areia reflete luz do céu: sombras de mesas não ficam pretas
		fm.emission_enabled = true
		fm.emission_texture = sand_pair[0]
		fm.emission_energy_multiplier = 0.0 if variant == "noite" else 0.35
	var m_rock := _band_mat(Color(0.62, 0.38, 0.26), Color(0.80, 0.60, 0.40), Color(0.45, 0.26, 0.20), grain, 2.2)
	var m_rock_far := _band_mat(Color(0.74, 0.54, 0.40), Color(0.86, 0.68, 0.50), Color(0.62, 0.42, 0.34), grain, 1.1)
	var m_wood := _lit(Color(0.32, 0.20, 0.12), 0.95)
	m_wood.albedo_texture = _noise_tex(66, 0.09)
	m_wood.uv1_triplanar = true
	var m_wood_old := _lit(Color(0.45, 0.33, 0.22), 0.95)
	var m_cloth := _lit(Color(0.78, 0.68, 0.52), 1.0)
	var m_cloth2 := _lit(Color(0.55, 0.30, 0.22), 1.0)
	var m_iron := _lit(Color(0.22, 0.16, 0.13), 0.5)
	m_iron.metallic = 0.5
	var m_dark := _lit(Color(0.03, 0.025, 0.025), 1.0)
	var cloud_tex := _noise_tex(71, 0.01, 256, 128)
	# ---------------- céu: sol branco, véu de poeira no horizonte, poucas nuvens finas
	var night := variant == "noite"
	if night:   # lua cheia e véu frio no horizonte; as estrelas vêm abaixo
		_shader_quad(GLOW_SHADER, Vector2(34, 34), Vector3(-9.0, 21.0, -60.0), {"tint": Color(0.55, 0.65, 0.95, 0.40), "power": 1.6})
		_shader_quad(GLOW_SHADER, Vector2(5.0, 5.0), Vector3(-9.0, 21.0, -59.5), {"tint": Color(0.92, 0.95, 1.0, 1.0), "power": 0.5})
		_shader_quad(GLOW_SHADER, Vector2(160, 12), Vector3(0, 3.0, -58.0), {"tint": Color(0.30, 0.38, 0.62, 0.40), "power": 0.9})
		_stars(70 if quality > 0 else 30)
	else:
		_shader_quad(GLOW_SHADER, Vector2(42, 42), Vector3(10.0, 22.0, -60.0), {"tint": Color(1.0, 0.92, 0.72, 0.55), "power": 1.4})
		_shader_quad(GLOW_SHADER, Vector2(9, 9), Vector3(10.0, 22.0, -59.5), {"tint": Color(1.0, 1.0, 0.95, 1.0), "power": 0.45})
		_shader_quad(GLOW_SHADER, Vector2(160, 14), Vector3(0, 3.0, -58.0), {"tint": Color(1.0, 0.82, 0.58, 0.5), "power": 0.9})
	var cs := Shader.new()
	cs.code = "shader_type spatial;\nrender_mode unshaded, blend_mix, depth_draw_never, fog_disabled;\nuniform sampler2D noise_tex;\nvoid fragment() {\n\tfloat n = texture(noise_tex, UV * vec2(2.2, 0.8) + vec2(TIME * 0.004, 0.0)).r;\n\tfloat e = smoothstep(0.0, 0.4, UV.y) * smoothstep(1.0, 0.6, UV.y);\n\tALBEDO = vec3(1.0, 0.96, 0.9);\n\tALPHA = smoothstep(0.55, 0.8, n) * e * 0.55;\n}\n"
	for cy in [{"y": 26.0, "z": -59.0}, {"y": 17.0, "z": -58.5}]:
		var cm := ShaderMaterial.new()
		cm.shader = cs
		cm.set_shader_parameter("noise_tex", cloud_tex)
		var cmi := MeshInstance3D.new()
		var cq := QuadMesh.new()
		cq.size = Vector2(170, 12)
		cmi.mesh = cq
		cmi.material_override = cm
		cmi.position = Vector3(0, float(cy["y"]), float(cy["z"]))
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cmi)
	# ---------------- muralhas de Flerin no horizonte, enevoadas pelo calor [C: ao longe]
	var adobe := _lit(Color(0.80, 0.62, 0.45), 1.0)
	var adobe2 := _lit(Color(0.70, 0.52, 0.38), 1.0)
	_box_lit(Vector3(-4.0, 3.2, -36.0), Vector3(90, 6.4, 2.0), adobe, self)
	for i in 18:
		_box_lit(Vector3(-48.0 + float(i) * 5.4, 6.9, -36.0), Vector3(2.4, 1.0, 2.0), adobe2, self)
	for tx in [-22.0, 6.0, 30.0]:
		_box_lit(Vector3(tx, 5.0, -35.0), Vector3(4.2, 10.0, 4.2), adobe2, self)
		_box_lit(Vector3(tx, 10.4, -35.0), Vector3(5.0, 1.0, 5.0), adobe, self)
	_box_lit(Vector3(-8.0, 2.4, -35.2), Vector3(5.0, 4.8, 0.6), _lit(Color(0.30, 0.20, 0.14), 1.0), self)   # portão
	# ---------------- dunas como ondas, mesetas sedimentares (cânions) em camadas de cor
	for i in 11:
		var dx := -52.0 + float(i) * 10.0
		var d := _rock(Vector3(dx, -0.4, -26.0 - float(i % 3) * 5.0), Vector3(9.0 + float(i % 4), 2.6 + float((i * 7) % 5) * 0.5, 7.0), 700 + i, self, false)
		d.material_override = m_far_sand
	for mz in [{"x": -8.5, "z": -20.0, "w": 5.0, "h": 7.5}, {"x": 14.0, "z": -22.0, "w": 6.0, "h": 10.0}, {"x": 0.0, "z": -30.0, "w": 7.0, "h": 6.5}, {"x": -26.0, "z": -28.0, "w": 9.0, "h": 11.0}]:
		var mesa := _rock(Vector3(float(mz["x"]), -0.5, float(mz["z"])), Vector3(float(mz["w"]), float(mz["h"]), float(mz["w"]) * 0.7), int(float(mz["x"])) + 800)
		mesa.material_override = m_rock_far
		_box_lit(Vector3(float(mz["x"]), float(mz["h"]) * 0.82, float(mz["z"]) + 1.0), Vector3(float(mz["w"]) * 1.45, 0.9, float(mz["w"]) * 0.8), m_rock_far, self)
	# ---------------- chão: areia ondulada
	var sand := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(44, 12)
	sand.mesh = pm
	sand.material_override = m_sand
	sand.position = Vector3(0, 0.003, -0.5)
	add_child(sand)
	var back := MeshInstance3D.new()
	var bp := PlaneMesh.new()
	bp.size = Vector2(120, 40)
	back.mesh = bp
	back.material_override = m_far_sand
	back.position = Vector3(0, 0.006, -26.0)
	add_child(back)
	# ---------------- entrada da mina colapsada, no fundo à direita [C: colapso da caverna, imensas rochas]
	var face := _rock(Vector3(mine_x + 0.4, -0.5, -9.6), Vector3(6.6, 7.2, 3.4), 901)
	face.material_override = m_rock
	var face2 := _rock(Vector3(mine_x + 6.5, -0.5, -10.4), Vector3(4.6, 5.0, 3.0), 902)
	face2.material_override = m_rock
	_box_lit(Vector3(mine_x - 0.2, 1.7, -6.2), Vector3(2.8, 3.4, 0.6), m_dark, self)             # boca da mina
	for bx in [-1.5, 1.2]:   # madeiramento da entrada (um lado quebrado)
		_seg(Vector3(mine_x + bx, 0.0, -5.85), Vector3(mine_x + bx + (0.0 if bx < 0.0 else 0.35), 3.5, -5.85), 0.17, 0.15, m_wood, self, 6)
	_seg(Vector3(mine_x - 1.7, 3.5, -5.85), Vector3(mine_x + 1.4, 3.35, -5.85), 0.17, 0.15, m_wood, self, 6)
	for br in [{"p": Vector3(mine_x - 0.9, 0.7, -5.2), "s": Vector3(1.5, 1.1, 1.0)}, {"p": Vector3(mine_x + 0.6, 0.5, -4.9), "s": Vector3(1.2, 0.8, 0.9)}, {"p": Vector3(mine_x - 0.1, 2.0, -5.5), "s": Vector3(1.5, 1.0, 0.9)}, {"p": Vector3(mine_x + 1.5, 1.1, -5.3), "s": Vector3(1.0, 1.0, 0.8)}]:
		var b := _rock(br["p"], br["s"], int(float((br["p"] as Vector3).x) * 11.0) + 910)
		b.material_override = m_rock
	for i in 7:   # pedras menores caídas
		var sr := _rock(Vector3(mine_x + rng.randf_range(-3.0, 3.6), 0.0, rng.randf_range(-4.8, -3.6)), Vector3(0.35, 0.28, 0.3) * rng.randf_range(0.7, 1.7), 920 + i)
		sr.material_override = m_rock
	# trilhos e carrinho de minério abandonado [A]
	for tz in [-3.4, -2.85]:
		_seg(Vector3(mine_x - 2.4, 0.04, tz), Vector3(mine_x - 8.5, 0.04, tz - 0.4), 0.025, 0.025, m_iron, self, 4)
	for i in 6:
		_box_lit(Vector3(mine_x - 3.0 - float(i) * 1.0, 0.025, -3.1 - float(i) * 0.07), Vector3(0.12, 0.05, 0.9), m_wood, self).rotation.y = -0.15
	var cart := Node3D.new()
	cart.position = Vector3(mine_x - 5.0, 0.0, -3.4)
	cart.rotation_degrees.y = -8.0
	add_child(cart)
	_box_lit(Vector3(0, 0.45, 0), Vector3(1.2, 0.55, 0.8), m_wood, cart)
	_box_lit(Vector3(0, 0.76, 0), Vector3(1.0, 0.2, 0.6), _lit(Color(0.26, 0.20, 0.18), 1.0), cart)
	for wx in [-0.45, 0.45]:
		for wz in [-0.42, 0.42]:
			var wh := _seg(Vector3(wx, 0.2, wz), Vector3(wx, 0.2, wz + 0.04), 0.2, 0.2, m_iron, cart, 10)
			wh.rotation.x = PI * 0.5
	# ---------------- cabanas rústicas e andaimes da mineração [C: pequenas cabanas e estruturas rústicas]
	for hut in [{"x": -4.6, "z": -7.8, "r": 8.0}, {"x": -9.6, "z": -9.8, "r": -14.0}]:
		var hn := Node3D.new()
		hn.position = Vector3(float(hut["x"]), 0.0, float(hut["z"]))
		hn.rotation_degrees.y = float(hut["r"])
		add_child(hn)
		_box_lit(Vector3(0, 1.1, 0), Vector3(3.2, 2.2, 2.6), adobe2, hn)
		_box_lit(Vector3(0, 0.9, 1.31), Vector3(0.8, 1.7, 0.05), _lit(Color(0.14, 0.09, 0.07), 1.0), hn)
		var roof := _box_lit(Vector3(0, 2.4, 0), Vector3(3.8, 0.12, 3.1), m_wood_old, hn)
		roof.rotation_degrees.z = 4.0
		for px in [-1.4, 0.0, 1.4]:
			_box_lit(Vector3(px, 2.5, 0), Vector3(0.1, 0.1, 3.2), m_wood, hn)
		var aw := Node3D.new()   # toldo de pano ao vento
		aw.position = Vector3(0, 2.15, 1.5)
		hn.add_child(aw)
		_box_lit(Vector3(0, 0, 0.45), Vector3(3.0, 0.05, 0.95), m_cloth, aw).rotation_degrees.x = 8.0
		cloth.append({"n": aw, "ph": rng.randf() * 6.0})
		for ax in [-1.45, 1.45]:
			_seg(Vector3(ax, 0.0, 2.35), Vector3(ax, 2.0, 2.0), 0.05, 0.05, m_wood, hn, 5)
	# andaime / torre de madeira da mina
	var sc := Node3D.new()
	sc.position = Vector3(mine_x + 3.6, 0.0, -6.8)
	add_child(sc)
	for ax in [-0.9, 0.9]:
		for az in [-0.7, 0.7]:
			_seg(Vector3(ax, 0.0, az), Vector3(ax * 0.7, 5.0, az * 0.7), 0.1, 0.07, m_wood, sc, 5)
	for ly in [1.6, 3.2, 4.8]:
		_box_lit(Vector3(0, ly, 0.0), Vector3(1.8, 0.1, 1.4), m_wood_old, sc)
	_seg(Vector3(-0.9, 0.2, 0.7), Vector3(0.9, 3.1, -0.7), 0.05, 0.05, m_wood, sc, 4)
	# caixas e barris destrutíveis (madeira) e cacto/arbustos secos [A]
	for bk in [{"x": -5.6, "z": -2.5, "k": "caixa"}, {"x": 3.6, "z": -2.9, "k": "barril"}, {"x": 7.4, "z": -2.3, "k": "caixa"}]:
		var bn := Node3D.new()
		bn.position = Vector3(float(bk["x"]), 0.0, float(bk["z"]))
		bn.rotation.y = rng.randf() * 3.0
		add_child(bn)
		if String(bk["k"]) == "caixa":
			_box_lit(Vector3(0, 0.3, 0), Vector3(0.6, 0.6, 0.6), m_wood_old, bn)
			_box_lit(Vector3(0, 0.3, 0), Vector3(0.64, 0.08, 0.64), m_wood, bn)
		else:
			var bar := CylinderMesh.new()
			bar.top_radius = 0.28
			bar.bottom_radius = 0.28
			bar.height = 0.75
			bar.radial_segments = 10
			var bmi := MeshInstance3D.new()
			bmi.mesh = bar
			bmi.material_override = m_wood_old
			bmi.position = Vector3(0, 0.38, 0)
			bn.add_child(bmi)
			for hy in [0.15, 0.6]:
				_cyl_band(bn, hy, m_iron)
		breakables.append({"n": bn, "x": float(bk["x"]), "kind": String(bk["k"]), "broken": false})
	var m_cact := _lit(Color(0.22, 0.34, 0.20), 0.9)
	for cp in [Vector3(-7.6, 0.0, -4.6), Vector3(9.4, 0.0, -4.4)]:
		_seg(cp, cp + Vector3(0, 1.3, 0), 0.17, 0.15, m_cact, self, 7)
		_seg(cp + Vector3(0, 0.6, 0), cp + Vector3(0.45, 0.65, 0), 0.07, 0.07, m_cact, self, 6)
		_seg(cp + Vector3(0.45, 0.65, 0), cp + Vector3(0.5, 1.1, 0), 0.07, 0.06, m_cact, self, 6)
	var m_shrub := _lit(Color(0.35, 0.27, 0.16), 1.0)
	for i in 9:
		var sp := Vector3(rng.randf_range(-10.0, 10.0), 0.0, rng.randf_range(-5.8, -3.2))
		for j in 4:
			_seg(sp, sp + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.2, 0.45), rng.randf_range(-0.2, 0.2)), 0.012, 0.006, m_shrub, self, 3)
	for i in 8:   # ossos de animais/pedregulhos e pegadas de rodas: apenas pedras na areia
		var pr := _rock(Vector3(rng.randf_range(-9.0, 9.0), 0.0, rng.randf_range(-4.5, 1.5)), Vector3(0.14, 0.1, 0.12) * rng.randf_range(0.8, 1.8), 960 + i)
		pr.material_override = m_rock
	# ---------------- trabalhadores distantes: silhuetas pequenas sob o sol (apenas ambientação, longe da luta) [C: sombras sob o sol]
	var m_sil := _lit(Color(0.10, 0.07, 0.06), 1.0)
	for w in 4:
		var wn := Node3D.new()
		wn.position = Vector3(-12.0 + float(w) * 6.0, 0.0, -17.0 - float(w % 2) * 2.0)
		add_child(wn)
		_seg(Vector3(0, 0.0, 0), Vector3(0, 1.1, 0), 0.17, 0.14, m_sil, wn, 6)
		_blob(Vector3(0, 1.3, 0), Vector3(0.13, 0.15, 0.13), 990 + w, m_sil, wn)
		_seg(Vector3(0.1, 1.0, 0), Vector3(0.45, 0.6, 0), 0.03, 0.03, m_sil, wn, 4)   # picareta
		wn.visible = variant != "noite"   # [C] trabalham sob o sol; à noite o deserto fica vazio
		workers.append({"n": wn, "x0": wn.position.x, "sp": rng.randf_range(0.15, 0.3), "ph": rng.randf() * 6.0})
	# ---------------- tempestade de areia (parede ao fundo + camada fina, sempre atrás dos lutadores) e fiapos de areia
	var ssh := Shader.new()
	ssh.code = STORM_SHADER
	for sl in [{"z": -20.0, "w": 120.0, "h": 24.0, "y": 8.0, "a": 0.95}, {"z": -6.5, "w": 40.0, "h": 8.0, "y": 3.0, "a": 0.30}]:
		var sm := ShaderMaterial.new()
		sm.shader = ssh
		sm.set_shader_parameter("noise_tex", cloud_tex)
		sm.set_shader_parameter("tint", Color(0.86, 0.62, 0.40, float(sl["a"])))
		var smi := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(float(sl["w"]), float(sl["h"]))
		smi.mesh = sq
		smi.material_override = sm
		smi.position = Vector3(0, float(sl["y"]), float(sl["z"]))
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(smi)
		storm_mats.append(sm)
	var stsh := Shader.new()
	stsh.code = STREAK_SHADER
	streak_mat = ShaderMaterial.new()
	streak_mat.shader = stsh
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.035)
	mm.mesh = q
	var nstreak := 140 if quality > 1 else 60
	mm.instance_count = nstreak
	for i in nstreak:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0.0, rng.randf_range(0.15, 3.6), rng.randf_range(-9.0, -2.4))))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = streak_mat
	mmi.custom_aabb = AABB(Vector3(-40, -2, -20), Vector3(80, 12, 30))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	# redemoinho de poeira
	devil = Node3D.new()
	devil.visible = false
	add_child(devil)
	for i in 26:
		var dm := MeshInstance3D.new()
		var dq := QuadMesh.new()
		dq.size = Vector2(0.9, 0.9)
		dm.mesh = dq
		var gm := ShaderMaterial.new()
		var gs := Shader.new()
		gs.code = GLOW_SHADER
		gm.shader = gs
		gm.set_shader_parameter("tint", Color(0.85, 0.66, 0.46, 0.5))
		gm.set_shader_parameter("power", 1.0)
		dm.material_override = gm
		dm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		devil.add_child(dm)
		devil_bits.append({"n": dm, "h": float(i) / 26.0, "ph": float(i) * 0.9})


	if variant == "noite":   # fogueira do acampamento e tochas nos esteios da mina
		_fire(Vector3(-3.0, 0.0, -3.8), 1.0, true, 0.9, 5.5)
		_fire(Vector3(mine_x - 1.7, 3.55, -5.7), 0.45, true, 0.5, 4.0)
		_fire(Vector3(mine_x + 1.4, 3.4, -5.7), 0.45, false)


func _cyl_band(parent: Node3D, y: float, m: Material) -> void:
	var cy := CylinderMesh.new()
	cy.top_radius = 0.3
	cy.bottom_radius = 0.3
	cy.height = 0.05
	cy.radial_segments = 10
	var mi := MeshInstance3D.new()
	mi.mesh = cy
	mi.material_override = m
	mi.position = Vector3(0, y, 0)
	parent.add_child(mi)


## Sol de meio-dia: luz forte e quente de cima; sombras curtas e duras; preenchimento do céu.
## Fogueira/tocha (só no noturno): chama simples + brilho + luz que tremula.
func _fire(pos: Vector3, scale := 1.0, light := true, energy := 0.8, rng_m := 5.0) -> void:
	var m_fl := _unshaded(Color(1.0, 0.55, 0.18, 0.9))
	for i in 3:
		var c := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = (0.16 - 0.04 * float(i)) * scale
		cm.height = (0.55 + 0.2 * float(i)) * scale
		cm.radial_segments = 6
		c.mesh = cm
		c.material_override = m_fl if i < 2 else _unshaded(Color(1.0, 0.85, 0.4, 0.9))
		c.position = pos + Vector3(0.05 * float(i - 1), cm.height * 0.5, 0.0)
		add_child(c)
	var g := _shader_quad(GLOW_SHADER, Vector2(2.4, 2.4) * scale, pos + Vector3(0, 0.5 * scale, 0.1), {"tint": Color(1.0, 0.55, 0.22, 0.5), "power": 1.4})
	var ol: OmniLight3D = null
	if light:
		ol = OmniLight3D.new()
		ol.light_color = Color(1.0, 0.6, 0.28)
		ol.light_energy = energy
		ol.omni_range = rng_m
		ol.position = pos + Vector3(0, 0.8 * scale, 0.5)
		add_child(ol)
	fires.append({"l": ol, "g": g, "ph": rng.randf() * 6.0, "e": energy})


func _stars(n: int) -> void:
	var sm := MultiMesh.new()
	sm.transform_format = MultiMesh.TRANSFORM_3D
	var sq := QuadMesh.new()
	sq.size = Vector2(0.2, 0.2)
	sm.mesh = sq
	sm.instance_count = n
	for i in n:
		sm.set_instance_transform(i, Transform3D(Basis(), Vector3(rng.randf_range(-45.0, 45.0), rng.randf_range(9.0, 34.0), -57.0)))
	var mt := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, fog_disabled;\nvoid fragment() {\n\tfloat d = clamp(1.0 - length(UV - vec2(0.5)) * 2.0, 0.0, 1.0);\n\tALBEDO = vec3(0.85, 0.9, 1.0);\n\tALPHA = pow(d, 1.6) * (0.5 + 0.5 * sin(TIME * 2.0 + FRAGCOORD.x * 0.37));\n}\n"
	mt.shader = sh
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = sm
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-60, 0, -60), Vector3(120, 60, 20))
	add_child(mi)


func post_build(k: DirectionalLight3D, fill: DirectionalLight3D, e: Environment) -> void:
	key = k
	env_ref = e
	k.rotation_degrees = Vector3(-52, 28, 0)
	k.light_color = Color(1.0, 0.92, 0.78)
	if variant == "noite":
		k.light_color = Color(0.60, 0.70, 1.0)
		key_base = 0.10
		amb_base = 0.07
		k.rotation_degrees = Vector3(-38, -35, 0)
	k.light_energy = key_base
	fill.rotation_degrees = Vector3(-20, -150, 0)
	fill.light_color = Color(0.70, 0.80, 1.0)
	fill.light_energy = 0.04 if variant == "noite" else 0.45
	e.ambient_light_energy = amb_base
	fog_base = e.fog_density if e.fog_enabled else 0.006


# ---------------------------------------------------------------- eventos e interação (só visuais)
## Intro: câmera parte pela esquerda, olhando a boca da mina e o evento-assinatura dispara no plano de apresentação.
func _init() -> void:
	intro_a = {"pos": Vector3(-6.0, 1.0, 12.0), "look": Vector3(4.5, 2.4, -8.0), "fov": 36.0}
func _do_beat() -> void:
	next_devil = 0.0


func tick(dt: float, fill: DirectionalLight3D) -> void:
	clock += dt
	for fr in fires:   # chamas tremulam (só no noturno)
		var fl := 0.85 + 0.15 * sin(clock * 11.0 + float(fr["ph"])) + 0.08 * sin(clock * 23.0 + float(fr["ph"]) * 2.0)
		if fr["l"] != null:
			(fr["l"] as OmniLight3D).light_energy = float(fr["e"]) * fl
		(fr["g"] as ShaderMaterial).set_shader_parameter("tint", Color(1.0, 0.55, 0.22, 0.5 * fl))
	# trabalhadores distantes andam devagar de um lado a outro
	for w in workers:
		var n: Node3D = w["n"]
		n.position.x = float(w["x0"]) + sin(clock * float(w["sp"]) + float(w["ph"])) * 3.0
		n.rotation.y = 0.0 if cos(clock * float(w["sp"]) + float(w["ph"])) > 0.0 else PI
		n.position.y = absf(sin(clock * 2.2 + float(w["ph"]))) * 0.02
	# 1) tempestade de areia: parede ao fundo cresce, tinge e escurece o ambiente
	next_storm -= dt
	if next_storm <= 0.0 and storm_t <= 0.0:
		storm_t = 9.0
		next_storm = rng.randf_range(42.0, 60.0)
		arena_event.emit("tempestade_areia")
	var tgt := 0.0
	if storm_t > 0.0:
		storm_t -= dt
		tgt = 1.0
	storm = move_toward(storm, tgt, dt * 0.3)
	for sm in storm_mats:
		(sm as ShaderMaterial).set_shader_parameter("amount", storm)
	streak_mat.set_shader_parameter("amount", clampf(storm * 0.9 + gust * 0.5, 0.0, 1.0))
	if key != null:
		key.light_energy = key_base * (1.0 - 0.35 * storm)
		env_ref.ambient_light_energy = amb_base * (1.0 - 0.15 * storm)
		if env_ref.fog_enabled:
			env_ref.fog_density = fog_base * (1.0 + 2.5 * storm)
	# 2) rajada: toldos e panos chicoteiam por alguns segundos
	next_gust -= dt
	if next_gust <= 0.0 and gust <= 0.0:
		gust = 0.001
		next_gust = rng.randf_range(11.0, 19.0)
		arena_event.emit("rajada")
	if gust > 0.0:
		gust += dt / 3.0
		if gust >= 1.0:
			gust = 0.0
	var wind := 1.0 + 4.0 * sin(clampf(gust, 0.0, 1.0) * PI) + 2.0 * storm
	for c in cloth:
		var cn: Node3D = c["n"]
		cn.rotation.x = sin(clock * 1.6 * wind + float(c["ph"])) * 0.05 * wind
		cn.rotation.z = sin(clock * 1.1 * wind + float(c["ph"]) * 1.4) * 0.03 * wind
	# 3) desabamento: pedras caem da encosta da mina e levantam poeira
	next_collapse -= dt
	if next_collapse <= 0.0:
		next_collapse = rng.randf_range(24.0, 38.0)
		arena_event.emit("desabamento")
		for i in 6:
			var rk := _rock(Vector3(mine_x + rng.randf_range(-2.4, 3.0), rng.randf_range(5.5, 7.0), rng.randf_range(-7.0, -5.0)), Vector3(0.22, 0.2, 0.22) * rng.randf_range(0.8, 1.9), 1000 + i)
			rk.material_override = _lit(Color(0.60, 0.40, 0.30), 0.95)
			rocks.append({"n": rk, "v": Vector3(rng.randf_range(-0.6, 0.6), 0.0, rng.randf_range(0.2, 1.2)), "life": 6.0, "b": 0})
	for r in rocks.duplicate():
		var rn: MeshInstance3D = r["n"]
		var v: Vector3 = r["v"]
		v.y -= 14.0 * dt
		rn.position += v * dt
		rn.rotation.x += dt * 3.0
		r["life"] = float(r["life"]) - dt
		if rn.position.y < 0.12:
			rn.position.y = 0.12
			if int(r["b"]) < 2:
				v.y = -v.y * 0.35
				v.x *= 0.7
				r["b"] = int(r["b"]) + 1
				_puff(rn.position + Vector3(0, 0.1, 0.2), 0.9, 1.1)
			else:
				v = Vector3.ZERO
		r["v"] = v
		if float(r["life"]) <= 0.0:
			rn.queue_free()
			rocks.erase(r)
	# 4) redemoinho de poeira cruza o fundo
	next_devil -= dt
	if next_devil <= 0.0 and devil_t < 0.0:
		devil_t = 0.0
		next_devil = rng.randf_range(26.0, 40.0)
		devil.visible = true
		arena_event.emit("redemoinho")
	if devil_t >= 0.0:
		devil_t += dt
		var u := devil_t / 11.0
		devil.position = Vector3(lerpf(-14.0, 14.0, u), 0.0, -11.5)
		for b in devil_bits:
			var h: float = b["h"]
			var ang: float = clock * 5.0 + float(b["ph"])
			var rad := 0.25 + h * 1.5
			var bn: MeshInstance3D = b["n"]
			bn.position = Vector3(cos(ang) * rad, h * 5.2, sin(ang) * rad * 0.6)
			bn.scale = Vector3.ONE * (0.5 + h * 1.4)
		if u >= 1.0:
			devil_t = -1.0
			devil.visible = false
	# destroços de madeira e poeira dos golpes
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
		n.position.y += dt * 0.7
		n.scale = Vector3.ONE * (1.0 + float(pf["t"]) * 1.8) * float(pf["s"])
		(n.material_override as StandardMaterial3D).albedo_color.a = 0.42 * (1.0 - float(pf["t"]) / 0.95)
		if float(pf["t"]) >= 0.95:
			n.queue_free()
			puffs.erase(pf)


func _puff(pos: Vector3, s: float, a: float) -> void:
	if puffs.size() > 14:
		return
	var pf := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.5, 0.3, 0.3)
	pf.mesh = bx
	pf.material_override = _unshaded(Color(0.92, 0.76, 0.56, 0.42 * a))
	pf.position = pos
	pf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pf)
	puffs.append({"n": pf, "t": 0.0, "s": s})


func on_hit(x: float, heavy: bool) -> void:
	_puff(Vector3(x, 0.15, 0.4), 1.0 if not heavy else 1.5, 1.0)
	if heavy and dents < 10:   # marcas acumuladas na areia (amassada, não racha)
		dents += 1
		var d := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		var s := 0.5 + rng.randf() * 0.5
		pm.size = Vector2(s, s * 0.6)
		d.mesh = pm
		d.material_override = _lit(Color(0.55, 0.40, 0.28, 0.65), 1.0)
		d.position = Vector3(x, 0.012, 0.4 + rng.randf_range(-0.8, 0.8))
		add_child(d)
	if heavy:   # madeira se parte ao receber um golpe forte por perto
		for b in breakables:
			if not bool(b["broken"]) and absf(float(b["x"]) - x) < 1.5:
				_break(b)
				break


func _break(b: Dictionary) -> void:
	b["broken"] = true
	var bn: Node3D = b["n"]
	bn.visible = false
	var base := bn.position
	for i in 8:
		var pl := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(rng.randf_range(0.25, 0.5), 0.04, 0.08)
		pl.mesh = bx
		pl.material_override = _lit(Color(0.42, 0.30, 0.20), 0.95)
		pl.position = base + Vector3(0, 0.35, 0)
		add_child(pl)
		debris.append({"n": pl, "v": Vector3(rng.randf_range(-2.2, 2.2), rng.randf_range(2.5, 4.5), rng.randf_range(-0.6, 1.2)), "rest": false})
	_puff(base + Vector3(0, 0.2, 0.2), 1.3, 1.0)
