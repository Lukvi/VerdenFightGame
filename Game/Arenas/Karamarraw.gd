extends "res://Game/Arenas/ArenaKit.gd"
## Karamarraw — Praia dos Esqueletos. Módulo próprio da arena (identidade, composição, atmosfera, eventos e interação).
## [A] ADAPTAÇÃO VISUAL de "Prelúdio e Agouro": praia pequena de areia fina cercada por rochas escuras como muralhas naturais [C],
## ondas que quebram suavemente [C], pôr do sol atrás das colinas com céu vermelho/roxo e luz pálida [C], mata de árvores
## colossais retorcidas com raízes expostas formando uma rede [C], esqueletos vestidos [C], manchas de sangue e marcas de
## projétil nos troncos [C], pingente naval de Jord [C], nenhum pássaro/inseto/ser vivo [C]. Rio que termina em cachoeira [C]
## (posição ao fundo [A]). Rochas no mar e a composição geral [O], inspiradas só na direção de arte da referência enviada.
## Tudo aqui é VISUAL: nada colide nem altera a simulação.
signal arena_event(name: String)   # "rajada", "onda": gancho para o áudio ambiente (AmbientBed)
const WATER_SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec4 horizon : source_color;
uniform vec4 deep : source_color;
uniform vec4 glint : source_color;
uniform float sun_u = 0.467;
void fragment() {
	float v = UV.y;
	float row = 1.0 / (v + 0.07);
	float wv = sin(row * 7.0 - TIME * 0.55 + sin(UV.x * 90.0 + row * 1.7) * 0.7);
	float wv2 = sin(row * 13.0 - TIME * 0.8 + UV.x * 120.0);
	vec3 c = mix(horizon.rgb, deep.rgb, smoothstep(0.0, 0.85, v));
	c += (wv * 0.5 + 0.5) * 0.06 * v;
	float col = exp(-pow((UV.x - sun_u) * (40.0 / (0.25 + v)) , 2.0));
	float sp = step(0.62, wv2 * 0.5 + 0.5 + sin(UV.x * 700.0 + TIME * 2.0 + row * 9.0) * 0.25);
	c += glint.rgb * col * (0.25 + sp * 0.9) * (1.0 - v * 0.4);
	float crest = smoothstep(0.93, 1.0, wv * 0.5 + 0.5 + v * 0.05);
	c = mix(c, vec3(1.0, 0.78, 0.74), crest * 0.35 * v);
	ALBEDO = c;
}
"""
const FOAM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled;
uniform float surge = 0.0;
uniform vec4 foam : source_color;
void fragment() {
	float e = 0.52 + 0.14 * sin(TIME * 0.5 + UV.x * 7.0 + sin(UV.x * 21.0) * 0.8) + surge * 0.30;
	float line = smoothstep(0.07, 0.0, abs(UV.y - e)) * 0.75;
	float line2 = smoothstep(0.05, 0.0, abs(UV.y - (e - 0.18 - 0.05 * sin(TIME * 0.7 + UV.x * 11.0)))) * 0.35;
	float wet = smoothstep(e, e - 0.5, UV.y) * 0.28 * step(UV.y, e);
	float a = clamp(line + line2 + wet, 0.0, 1.0);
	ALBEDO = mix(vec3(0.30, 0.20, 0.24), foam.rgb, clamp(line + line2, 0.0, 1.0));
	ALPHA = a * smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
}
"""
const CLOUD_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled;
uniform sampler2D noise_tex;
uniform vec4 tint : source_color;
uniform float drift = 0.004;
void fragment() {
	float n = texture(noise_tex, UV * vec2(1.6, 0.9) + vec2(TIME * drift, 0.0)).r;
	float edge = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.55, UV.y);
	ALBEDO = tint.rgb * (0.75 + 0.5 * n);
	ALPHA = smoothstep(0.50, 0.78, n) * edge * tint.a;
}
"""
const SHADE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled;
void fragment() {
	float d = clamp(1.0 - length((UV - vec2(0.5)) * vec2(1.0, 1.6)) * 2.0, 0.0, 1.0);
	ALBEDO = vec3(0.03, 0.015, 0.05);
	ALPHA = smoothstep(0.0, 0.7, d) * 0.55;
}
"""
const SUNRAYS_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;
void fragment() {
	vec2 p = UV - vec2(0.5);
	float a = atan(p.y, p.x);
	float r = length(p) * 2.0;
	float streak = pow(abs(sin(a * 9.0 + sin(TIME * 0.05) * 0.6)), 5.0) * 0.6 + pow(abs(sin(a * 23.0 + 1.3)), 8.0) * 0.4;
	ALBEDO = vec3(1.0, 0.62, 0.40);
	ALPHA = streak * smoothstep(1.0, 0.05, r) * 0.20;
}
"""
const POOL_SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec4 sky_hi : source_color;
uniform vec4 sky_lo : source_color;
void fragment() {
	vec2 p = UV - vec2(0.5);
	float rim = smoothstep(0.5, 0.42, length(p));
	vec3 c = mix(sky_lo.rgb, sky_hi.rgb, UV.y);
	c += vec3(1.0, 0.8, 0.6) * pow(max(0.0, 1.0 - abs(UV.x - 0.38) * 4.0), 3.0) * 0.4 * (0.6 + 0.4 * sin(TIME * 1.5 + UV.y * 12.0));
	ALBEDO = c;
	ALPHA = rim * 0.92;
}
"""
const FALL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, fog_disabled;
uniform vec4 col : source_color;
void fragment() {
	float s = sin(UV.x * 60.0 + sin(UV.y * 6.0) * 0.6) * 0.5 + 0.5;
	float flow = fract(UV.y * 4.0 - TIME * 1.2 + s * 0.5);
	ALBEDO = mix(col.rgb, vec3(1.0, 0.92, 0.95), flow * 0.5);
	ALPHA = 0.85 * smoothstep(0.0, 0.1, UV.x) * smoothstep(1.0, 0.9, UV.x);
}
"""

var stage: Node3D
var clock := 0.0
var mat_bone: StandardMaterial3D
var mat_sand: StandardMaterial3D
var mat_rust: StandardMaterial3D
var cloth: Array = []       # {n, ph}
var rays: Array = []        # ShaderMaterial
var sand_p: Array = []      # partículas da rajada
var puffs: Array = []
var splash: Array = []
var marks := 0
var gust := 0.0
var gust_next := 9.0
var wave := -1.0
var wave_next := 16.0
var still := 0.0
var still_next := 28.0
var foam_mat: ShaderMaterial
var motes: Array = []


# ---------------------------------------------------------------- texturas e peças procedurais
func _sand_normal() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 7
	n.frequency = 0.02
	var img := Image.create(256, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 256:
			var warp := n.get_noise_2d(float(x), float(y)) * 14.0
			var v := sin((float(y) + warp) * 0.55) * 0.5 + 0.5
			img.set_pixel(x, y, Color(v, v, v))
	img.bump_map_to_normal_map(2.0)
	return ImageTexture.create_from_image(img)


func _sand_texture() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = 7
	n.frequency = 0.02
	var n2 := FastNoiseLite.new()
	n2.seed = 19
	n2.frequency = 0.35
	var img := Image.create(256, 128, false, Image.FORMAT_RGB8)
	var dark := Color(0.62, 0.50, 0.44)
	var light := Color(0.90, 0.78, 0.66)
	for y in 128:
		for x in 256:
			var warp := n.get_noise_2d(float(x), float(y)) * 14.0
			var ripple := sin((float(y) + warp) * 0.55) * 0.5 + 0.5
			var grain := n2.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			img.set_pixel(x, y, dark.lerp(light, clampf(ripple * 0.45 + grain * 0.45, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _mk_materials() -> void:
	mat_rock = StandardMaterial3D.new()
	mat_rock.albedo_color = Color(0.46, 0.36, 0.44)
	mat_rock.albedo_texture = _noise_tex(3, 0.045)
	mat_rock.uv1_triplanar = true
	mat_rock.uv1_scale = Vector3(0.35, 0.35, 0.35)
	mat_rock.roughness = 0.85
	mat_rock.normal_enabled = true
	mat_rock.normal_texture = _normal_tex(5, 0.02, 4.0)
	mat_rock.normal_scale = 1.4
	mat_rock.rim_enabled = true
	mat_rock.rim = 0.9
	mat_rock.rim_tint = 0.5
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
	mat_leaf = StandardMaterial3D.new()
	mat_leaf.albedo_color = Color(0.09, 0.08, 0.12)
	mat_leaf.albedo_texture = _noise_tex(23, 0.12)
	mat_leaf.uv1_triplanar = true
	mat_leaf.roughness = 1.0
	mat_bone = StandardMaterial3D.new()
	mat_bone.albedo_color = Color(0.90, 0.85, 0.74)
	mat_bone.roughness = 0.8
	mat_rust = StandardMaterial3D.new()
	mat_rust.albedo_color = Color(0.36, 0.22, 0.16)
	mat_rust.roughness = 0.7
	mat_rust.metallic = 0.4


## Esqueleto vestido, caído na areia. Decorativo: sem colisão.
func _skeleton(pos: Vector3, yaw: float, cloth_col: Color, sd: int) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = yaw
	add_child(n)
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var tor := _lit(cloth_col, 0.95)
	var cl := _blob(Vector3(0.0, 0.08, 0.0), Vector3(0.55, 0.12, 0.30), sd, tor, n)   # casaco/roupa decomposta
	cloth.append({"n": cl, "ph": r.randf() * 6.0})
	for k in 5:   # costelas (arcos de ossos)
		var x := -0.12 + float(k) * 0.075
		_seg(Vector3(x, 0.14, -0.02), Vector3(x + 0.01, 0.24, -0.15), 0.014, 0.012, mat_bone, n, 4)
		_seg(Vector3(x, 0.14, 0.02), Vector3(x + 0.01, 0.24, 0.15), 0.014, 0.012, mat_bone, n, 4)
		_seg(Vector3(x + 0.01, 0.24, -0.15), Vector3(x, 0.15, -0.20), 0.012, 0.01, mat_bone, n, 4)
	_seg(Vector3(-0.30, 0.11, 0.0), Vector3(0.28, 0.11, 0.0), 0.025, 0.025, mat_bone, n, 5)   # coluna
	var sk := _blob(Vector3(-0.42, 0.13, 0.02), Vector3(0.11, 0.10, 0.09), sd + 5, mat_bone, n)   # crânio
	_blob(Vector3(-0.50, 0.08, 0.02), Vector3(0.06, 0.04, 0.07), sd + 6, mat_bone, n)   # mandíbula
	_box_lit(Vector3(0.40, 0.09, 0.0), Vector3(0.14, 0.05, 0.28), mat_bone, n)         # bacia
	var l := r.randf_range(-0.5, 0.5)
	_seg(Vector3(0.44, 0.09, 0.08), Vector3(0.80, 0.07, 0.18 + l * 0.2), 0.03, 0.022, mat_bone, n, 5)   # fêmur/tíbia
	_seg(Vector3(0.80, 0.07, 0.18 + l * 0.2), Vector3(1.10, 0.05, 0.10 + l * 0.3), 0.022, 0.016, mat_bone, n, 5)
	_seg(Vector3(0.44, 0.09, -0.08), Vector3(0.74, 0.07, -0.26), 0.03, 0.022, mat_bone, n, 5)
	_seg(Vector3(0.74, 0.07, -0.26), Vector3(0.98, 0.05, -0.20), 0.022, 0.016, mat_bone, n, 5)
	_seg(Vector3(-0.26, 0.12, 0.14), Vector3(-0.55, 0.06, 0.34), 0.022, 0.017, mat_bone, n, 5)   # braços
	_seg(Vector3(-0.26, 0.12, -0.14), Vector3(-0.12, 0.06, -0.40), 0.022, 0.017, mat_bone, n, 5)
	if sd % 2 == 0:   # arma enferrujada ao lado
		_box_lit(Vector3(0.1, 0.03, 0.46), Vector3(0.9, 0.02, 0.05), mat_rust, n)


func _clutter() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 321
	# troncos trazidos pelo mar (madeira à deriva)
	for lg in [{"a": Vector3(-3.6, 0.1, -4.6), "b": Vector3(-1.4, 0.16, -4.1)}, {"a": Vector3(1.2, 0.08, -6.6), "b": Vector3(3.4, 0.14, -6.3)}, {"a": Vector3(-8.8, 0.1, -2.8), "b": Vector3(-7.2, 0.18, -3.6)}]:
		_seg(lg["a"], lg["b"], 0.17, 0.12, mat_bark, self, 7)
		_seg(lg["a"] + Vector3(0.5, 0.1, 0.0), lg["a"] + Vector3(0.7, 0.45, 0.2), 0.05, 0.02, mat_bark, self, 5)
	# algas secas e conchas na linha d'água
	var weed := _lit(Color(0.10, 0.14, 0.08), 0.9)
	for i in 9:
		_blob(Vector3(r.randf_range(-9.0, 9.0), 0.02, r.randf_range(-9.5, -7.6)), Vector3(0.35, 0.07, 0.22) * r.randf_range(0.7, 1.6), 400 + i, weed, self)
	for i in 10:
		_blob(Vector3(r.randf_range(-9.0, 9.0), 0.015, r.randf_range(-7.4, -1.6)), Vector3(0.07, 0.04, 0.06), 440 + i, mat_bone, self)
	# poças de maré que refletem o céu
	for pp in [Vector3(-4.2, 0.016, -6.2), Vector3(0.5, 0.016, -7.6), Vector3(5.2, 0.016, -5.6)]:
		var pool := MeshInstance3D.new()
		var pq := PlaneMesh.new()
		pq.size = Vector2(2.2, 1.0)
		pool.mesh = pq
		var psh := Shader.new()
		psh.code = POOL_SHADER
		var pm := ShaderMaterial.new()
		pm.shader = psh
		pm.set_shader_parameter("sky_hi", Color(0.78, 0.36, 0.44))
		pm.set_shader_parameter("sky_lo", Color(1.0, 0.62, 0.46))
		pool.material_override = pm
		pool.position = pp
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pool)
	# mastro quebrado com pano rasgado ao vento (vestígio da expedição) [A]
	var mast_a := Vector3(-3.2, 0.0, -4.6)
	_seg(mast_a, mast_a + Vector3(0.15, 2.3, 0.0), 0.07, 0.04, mat_bark, self, 6)
	var flag := _lit(Color(0.22, 0.28, 0.44), 0.95)
	var fl := Node3D.new()
	fl.position = mast_a + Vector3(0.14, 2.1, 0.0)
	add_child(fl)
	_box_lit(Vector3(0.28, -0.08, 0.0), Vector3(0.55, 0.3, 0.02), flag, fl)
	cloth.append({"n": fl, "ph": 1.3})
	# caixas quebradas e mochila apodrecida
	for cp in [Vector3(7.0, 0.0, -1.7), Vector3(7.5, 0.0, -1.5)]:
		_box_lit(cp + Vector3(0, 0.12, 0), Vector3(0.5, 0.24, 0.36), _lit(Color(0.26, 0.18, 0.12), 0.9), self).rotation.y = r.randf()
	_blob(Vector3(2.0, 0.05, -2.2), Vector3(0.28, 0.12, 0.2), 460, _lit(Color(0.30, 0.24, 0.14), 0.95), self)


func _build_sky_extras() -> void:
	_shader_quad(SUNRAYS_SHADER, Vector2(90, 90), Vector3(-4.0, 2.6, -41.2), {})
	# poeira suspensa iluminada (fica atrás dos lutadores)
	var n := 26 if quality > 1 else 10
	for i in n:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.09, 0.09)
		mi.mesh = q
		var gm := ShaderMaterial.new()
		var gs := Shader.new()
		gs.code = GLOW_SHADER
		gm.shader = gs
		gm.set_shader_parameter("tint", Color(1.0, 0.82, 0.62, 0.8))
		gm.set_shader_parameter("power", 1.2)
		mi.material_override = gm
		mi.position = Vector3(rng.randf_range(-12.0, 12.0), rng.randf_range(0.3, 3.5), rng.randf_range(-7.0, -2.0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		motes.append({"n": mi, "ph": rng.randf() * 6.0, "sp": rng.randf_range(0.15, 0.4)})


# ---------------------------------------------------------------- construção
func build(host: Node3D) -> void:
	stage = host
	rng.seed = 4242
	_mk_materials()
	var cloud_tex := _noise_tex(31, 0.012, 256, 128)
	# --- fundo: céu com nuvens, sol com brilho, colinas, mar, cachoeira
	_shader_quad(GLOW_SHADER, Vector2(34, 34), Vector3(-4.0, 2.6, -41.5), {"tint": Color(1.0, 0.50, 0.34, 0.95), "power": 1.6})
	_shader_quad(GLOW_SHADER, Vector2(10, 10), Vector3(-4.0, 2.7, -41.0), {"tint": Color(1.0, 0.86, 0.58, 1.0), "power": 0.55})
	_shader_quad(CLOUD_SHADER, Vector2(140, 14), Vector3(0, 11.5, -38.0), {"noise_tex": cloud_tex, "tint": Color(0.98, 0.52, 0.52, 0.85), "drift": 0.004})
	_shader_quad(CLOUD_SHADER, Vector2(140, 10), Vector3(10, 17.0, -37.5), {"noise_tex": cloud_tex, "tint": Color(0.62, 0.30, 0.52, 0.8), "drift": 0.003})
	_shader_quad(CLOUD_SHADER, Vector2(140, 8), Vector3(-10, 6.2, -38.5), {"noise_tex": cloud_tex, "tint": Color(1.0, 0.70, 0.50, 0.7), "drift": 0.005})
	var ridge := _lit(Color(0.13, 0.06, 0.17), 1.0)
	for i in 8:   # colinas da ilha (silhueta contra o pôr do sol)
		var m := _rock(Vector3(-36.0 + i * 10.0, 1.4, -34.0), Vector3(8.0 + (i % 3) * 2.0, 2.4 + float((i * 5) % 4) * 0.8, 3.0), 50 + i)
		m.material_override = ridge
	_shader_quad(WATER_SHADER, Vector2(120, 3.4), Vector3(0, 0.5, -24.0), {"horizon": Color(1.0, 0.60, 0.46), "deep": Color(0.30, 0.10, 0.30), "glint": Color(1.0, 0.82, 0.58), "sun_u": 0.467})
	# rochas no mar (referência de direção de arte: formação isolada)
	for rk in [{"x": 7.0, "h": 5.5, "w": 1.6}, {"x": 10.0, "h": 3.2, "w": 1.1}, {"x": -14.0, "h": 4.0, "w": 1.3}]:
		var sr := _rock(Vector3(float(rk["x"]), 0.4, -20.5), Vector3(float(rk["w"]), float(rk["h"]), 1.2), int(float(rk["x"]) * 3.0) + 80)
		sr.material_override = ridge
	# cachoeira ao fundo, à esquerda: o rio que corta a ilha termina no mar [C]; posição [A]
	_rock(Vector3(-17.5, 1.5, -21.0), Vector3(3.2, 3.2, 1.8), 91)
	_shader_quad(FALL_SHADER, Vector2(1.5, 4.2), Vector3(-17.2, 1.6, -19.8), {"col": Color(0.82, 0.62, 0.78)})
	_shader_quad(GLOW_SHADER, Vector2(6, 2.2), Vector3(-17.2, -0.2, -19.5), {"tint": Color(1.0, 0.80, 0.80, 0.45), "power": 1.0})
	# --- chão: areia fina com ondulações do vento, faixa úmida e arrebentação com espuma animada
	var sand := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(44, 12)
	sand.mesh = pm
	mat_sand = StandardMaterial3D.new()
	mat_sand.albedo_texture = _sand_texture()
	mat_sand.albedo_color = Color(1.0, 0.92, 0.88)
	mat_sand.uv1_scale = Vector3(5.0, 2.0, 1.0)
	mat_sand.roughness = 0.97
	mat_sand.normal_enabled = true
	mat_sand.normal_texture = _sand_normal()
	mat_sand.normal_scale = 0.45
	sand.material_override = mat_sand
	sand.position = Vector3(0, 0.003, -0.5)
	add_child(sand)
	for i in 3:   # areia úmida mais escura em direção ao mar
		var wet := MeshInstance3D.new()
		var wp := PlaneMesh.new()
		wp.size = Vector2(60, 2.2)
		wet.mesh = wp
		wet.material_override = _lit(Color(0.30, 0.20, 0.24, 0.20 + 0.04 * float(i)), 0.4)
		wet.position = Vector3(0, 0.004 + 0.001 * float(i), -6.0 - float(i) * 1.8)
		add_child(wet)
	var back_sand := MeshInstance3D.new()
	var bp := PlaneMesh.new()
	bp.size = Vector2(70, 9)
	back_sand.mesh = bp
	back_sand.material_override = mat_sand
	back_sand.position = Vector3(0, 0.006, -10.5)
	add_child(back_sand)
	var foam_mi := MeshInstance3D.new()
	var fp := PlaneMesh.new()
	fp.size = Vector2(70, 4.5)
	foam_mi.mesh = fp
	var fsh := Shader.new()
	fsh.code = FOAM_SHADER
	foam_mat = ShaderMaterial.new()
	foam_mat.shader = fsh
	foam_mat.set_shader_parameter("foam", Color(1.0, 0.88, 0.84))
	foam_mi.material_override = foam_mat
	foam_mi.position = Vector3(0, 0.02, -13.5)
	foam_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(foam_mi)
	# --- rochas escuras: muralhas naturais ao redor da praia (laterais, fundo e primeiro plano)
	var ri := 0
	for sx in [-1.0, 1.0]:
		_rock(Vector3(sx * 17.5, 0.0, -2.0), Vector3(5.0, 7.0, 4.5), 100 + ri)
		_rock(Vector3(sx * 14.0, 0.0, -5.5), Vector3(3.6, 4.6, 3.0), 110 + ri)
		_rock(Vector3(sx * 20.0, 0.0, -7.0), Vector3(5.5, 9.0, 4.0), 120 + ri)
		_rock(Vector3(sx * 11.5, 0.0, -9.0), Vector3(3.0, 3.4, 2.4), 130 + ri)
		_rock(Vector3(sx * 15.5, 0.0, 4.2), Vector3(2.6, 2.4, 2.0), 140 + ri)   # primeiro plano, fora da área de luta
		_rock(Vector3(sx * 12.0, 0.0, 5.0), Vector3(1.5, 1.1, 1.3), 150 + ri)
		ri += 1
	for x in [-6.5, -2.5, 1.0, 4.5]:   # rochedos baixos na linha d'água
		_rock(Vector3(x + rng.randf_range(-1.0, 1.0), 0.0, -12.0 - rng.randf() * 1.5), Vector3(1.4 + rng.randf(), 0.9 + rng.randf() * 0.7, 1.0), 160 + int(x * 3.0))
	for x in [-9.0, -5.5, 2.0, 8.0, -1.5, 6.0]:   # pedras pequenas na areia
		_rock(Vector3(x, 0.0, rng.randf_range(-4.5, -2.4)), Vector3(0.25, 0.18, 0.22) * rng.randf_range(0.8, 1.6), 170 + int(x * 7.0))
	# --- mata: árvores colossais, parede de copas escuras e sombra no solo
	for i in 6:   # fundo denso da mata
		var bl := _rock(Vector3(6.0 + i * 3.0, 5.6 + (i % 2) * 0.9, -10.5 - float(i % 3)), Vector3(2.6, 2.0, 1.6), 180 + i)
		bl.material_override = mat_leaf
	_tree(Vector3(4.4, 0.0, -5.6), 8.0, 1)
	_tree(Vector3(7.8, 0.0, -6.6), 9.5, 2)
	_tree(Vector3(11.0, 0.0, -5.2), 7.0, 3)
	_tree(Vector3(-9.5, 0.0, -8.0), 8.5, 4)
	if quality > 0:
		_tree(Vector3(14.5, 0.0, -7.5), 10.0, 5)
	var shade := _shader_quad(SHADE_SHADER, Vector2(16, 6), Vector3(9.0, 0.012, -4.5), {})
	(shade_mesh()).rotation_degrees.x = -90
	# marcas de projétil e manchas de sangue nos troncos / no solo [C]
	for m in [Vector3(4.9, 1.7, -5.0), Vector3(4.7, 2.3, -5.0), Vector3(8.3, 1.2, -6.0), Vector3(8.0, 2.1, -6.0), Vector3(8.4, 1.6, -6.0)]:
		_box_lit(m, Vector3(0.07, 0.07, 0.04), _lit(Color(0.02, 0.01, 0.02)), self)
	for m in [Vector3(3.9, 0.012, -2.8), Vector3(6.6, 0.012, -2.4), Vector3(9.3, 0.012, -3.2)]:
		var st := MeshInstance3D.new()
		var sp := PlaneMesh.new()
		sp.size = Vector2(0.9, 0.7)
		st.mesh = sp
		st.material_override = _lit(Color(0.22, 0.03, 0.05, 0.75), 0.3)
		st.position = m
		add_child(st)
	# --- esqueletos da expedição perdida, com roupas (cores variadas) e o pingente naval de Jord
	_skeleton(Vector3(3.4, 0.0, -3.0), 8.0, Color(0.16, 0.26, 0.46), 2)
	_skeleton(Vector3(5.8, 0.0, -2.6), -22.0, Color(0.42, 0.10, 0.10), 3)
	_skeleton(Vector3(8.6, 0.0, -3.3), 74.0, Color(0.30, 0.26, 0.14), 4)
	_skeleton(Vector3(-6.2, 0.0, -3.2), 160.0, Color(0.22, 0.30, 0.18), 6)
	if quality > 0:
		_skeleton(Vector3(6.4, 0.0, -4.4), -50.0, Color(0.36, 0.22, 0.30), 8)
		_skeleton(Vector3(-4.5, 0.0, -5.2), 25.0, Color(0.20, 0.20, 0.34), 10)
	var badge := _lit(Color(0.10, 0.16, 0.40), 0.4)
	var bd := _seg(Vector3(2.45, 0.015, -2.5), Vector3(2.45, 0.04, -2.5), 0.11, 0.11, badge, self, 16)
	bd.material_override = badge
	_seg(Vector3(2.45, 0.04, -2.5), Vector3(2.45, 0.055, -2.5), 0.07, 0.07, _lit(Color(0.90, 0.74, 0.30), 0.3), self, 16)
	# --- luz: raios entre as copas e névoa baixa
	for i in 4:
		var m := _shader_quad(RAY_SHADER, Vector2(1.8, 9.0), Vector3(4.0 + i * 3.4, 4.0, -4.0 - i * 0.5), {"tint": Color(1.0, 0.62, 0.40, 0.10), "phase": float(i) * 1.7})
		rays.append(m)
	for i in 3:
		var mp := _shader_quad(GLOW_SHADER, Vector2(14, 1.8), Vector3(-9.0 + i * 9.0, 0.7, -1.8), {"tint": Color(1.0, 0.62, 0.58, 0.07), "power": 1.0})
	# parede de mata densa ao fundo (direita e esquerda, atrás das rochas)
	for i in 9:
		leaf_pts.append({"p": Vector3(4.0 + i * 2.2, 5.5 + 1.8 * sin(float(i) * 1.7), -9.5 - float(i % 3) * 0.8), "r": 3.0, "n": 30})
	for i in 4:
		leaf_pts.append({"p": Vector3(-24.0 + i * 3.2, 5.0 + float(i % 2), -11.0), "r": 3.2, "n": 24})
	for i in 5:   # camada baixa, na altura da base das árvores
		leaf_pts.append({"p": Vector3(5.0 + i * 3.4, 1.6, -9.0), "r": 2.2, "n": 18})
	_build_foliage()
	_clutter()
	_build_sky_extras()
	# --- partículas de areia da rajada (ficam no fundo, nunca na frente dos lutadores)
	var nsand := 40 if quality > 0 else 16
	for i in nsand:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.55, 0.03, 0.03)
		mi.mesh = b
		mi.material_override = _unshaded(Color(0.98, 0.80, 0.66, 0.0))
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		sand_p.append({"n": mi, "y": rng.randf_range(0.15, 2.4), "z": rng.randf_range(-6.0, -2.4), "d": rng.randf_range(0.0, 0.5), "s": rng.randf_range(0.8, 1.3)})


## Depois que a Stage3D cria as luzes: sol baixo vindo de trás à esquerda, luz de preenchimento fria à frente.
func post_build(key: DirectionalLight3D, fill: DirectionalLight3D, e: Environment) -> void:
	key.rotation_degrees = Vector3(-16, 150, 0)
	key.light_energy = 1.15
	key.light_color = Color(1.0, 0.58, 0.40)
	fill.rotation_degrees = Vector3(-18, -25, 0)
	fill.light_color = Color(0.70, 0.52, 0.92)
	fill.light_energy = 0.7
	e.ambient_light_energy = 0.55


# ---------------------------------------------------------------- eventos e interação (só visuais)
## Intro: câmera parte baixa, olhando o mar e as rochas e o evento-assinatura dispara no plano de apresentação.
func _init() -> void:
	intro_a = {"pos": Vector3(-6.0, 0.7, 11.5), "look": Vector3(2.0, 2.2, -12.0), "fov": 36.0}
func _do_beat() -> void:
	gust_next = 0.0
	wave_next = 0.5


func tick(dt: float, fill: DirectionalLight3D) -> void:
	clock += dt
	for t in sway:   # a mata balança... exceto no "silêncio"
		var amp: float = float(t["amp"]) * (0.0 if still > 0.0 else 1.0 + 3.0 * gust)
		(t["n"] as Node3D).rotation.z = sin(clock * 0.7 + float(t["ph"])) * amp
	if leaf_mat != null:
		leaf_mat.set_shader_parameter("gust", 0.0 if still > 0.0 else gust)
	for m in motes:
		var mn: MeshInstance3D = m["n"]
		mn.position.y += dt * float(m["sp"]) * 0.4
		mn.position.x += sin(clock * 0.6 + float(m["ph"])) * dt * 0.25 + dt * gust * 5.0
		if mn.position.y > 3.8:
			mn.position.y = 0.3
		if mn.position.x > 13.0:
			mn.position.x = -13.0
	for c in cloth:
		(c["n"] as Node3D).rotation.z = sin(clock * (2.0 + 6.0 * gust) + float(c["ph"])) * (0.05 + 0.35 * gust)
	# 1) rajada de areia atravessa a praia
	gust_next -= dt
	if gust_next <= 0.0 and gust <= 0.0:
		gust = 0.001
		arena_event.emit("rajada")
		gust_next = rng.randf_range(16.0, 26.0)
	if gust > 0.0:
		gust += dt / 3.2
		for sp in sand_p:
			var n: MeshInstance3D = sp["n"]
			n.visible = true
			var u: float = clampf(gust * float(sp["s"]) - float(sp["d"]), 0.0, 1.0)
			n.position = Vector3(-18.0 + u * 36.0, float(sp["y"]) + sin(u * 12.0) * 0.15, float(sp["z"]))
			(n.material_override as StandardMaterial3D).albedo_color.a = 0.6 * sin(u * PI)
		if gust >= 1.6:
			gust = 0.0
			for sp in sand_p:
				(sp["n"] as MeshInstance3D).visible = false
	# 2) onda maior que arrebenta e espirra
	wave_next -= dt
	if wave_next <= 0.0 and wave < 0.0:
		wave = 0.0
		arena_event.emit("onda")
		wave_next = rng.randf_range(20.0, 32.0)
		for i in 9:
			var sb := MeshInstance3D.new()
			var bx := BoxMesh.new()
			bx.size = Vector3(0.09, 0.09, 0.09)
			sb.mesh = bx
			sb.material_override = _unshaded(Color(1.0, 0.88, 0.84, 0.75))
			sb.position = Vector3(rng.randf_range(-10.0, 10.0), 0.1, -12.2)
			add_child(sb)
			splash.append({"n": sb, "v": Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(2.5, 4.0), rng.randf_range(-0.2, 0.5))})
	if wave >= 0.0:
		wave += dt / 2.8
		foam_mat.set_shader_parameter("surge", sin(clampf(wave, 0.0, 1.0) * PI))
		if wave >= 1.0:
			wave = -1.0
			foam_mat.set_shader_parameter("surge", 0.0)
	for sb in splash.duplicate():
		var n: MeshInstance3D = sb["n"]
		var v: Vector3 = sb["v"]
		v.y -= 9.0 * dt
		n.position += v * dt
		sb["v"] = v
		if n.position.y < 0.0:
			n.queue_free()
			splash.erase(sb)
	# 3) silêncio da mata: balanço para e a luz fica pálida (só ambiente; a leitura dos golpes não muda)
	still_next -= dt
	if still_next <= 0.0 and still <= 0.0:
		still = 3.5
		still_next = rng.randf_range(30.0, 45.0)
	if still > 0.0:
		still -= dt
		if fill != null:
			fill.light_energy = 0.7 + 0.18 * sin(clampf(still / 3.5, 0.0, 1.0) * PI)
	# nuvens de areia dos golpes
	for pf in puffs.duplicate():
		var n: MeshInstance3D = pf["n"]
		pf["t"] = float(pf["t"]) + dt
		n.position.y += dt * 0.8
		n.scale = Vector3.ONE * (1.0 + float(pf["t"]) * 1.6)
		(n.material_override as StandardMaterial3D).albedo_color.a = 0.4 * (1.0 - float(pf["t"]) / 0.9)
		if float(pf["t"]) >= 0.9:
			n.queue_free()
			puffs.erase(pf)


func on_hit(x: float, heavy: bool) -> void:
	if puffs.size() < 10:
		var pf := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.5, 0.3, 0.3)
		pf.mesh = bx
		pf.material_override = _unshaded(Color(0.92, 0.78, 0.64, 0.4))
		pf.position = Vector3(x, 0.15, 0.4)
		add_child(pf)
		puffs.append({"n": pf, "t": 0.0})
	if heavy and marks < 10:   # marca de impacto acumulada na areia
		marks += 1
		var d := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		var s := 0.5 + rng.randf() * 0.4
		pm.size = Vector2(s, s * 0.7)
		d.mesh = pm
		d.material_override = _lit(Color(0.50, 0.40, 0.34, 0.6), 1.0)
		d.position = Vector3(x, 0.012, 0.4 + rng.randf_range(-0.8, 0.8))
		add_child(d)
