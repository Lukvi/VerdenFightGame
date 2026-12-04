extends "res://Game/Arenas/ArenaKit.gd"
## Floresta Gron — Clareira dos Haddock (noite). Módulo próprio da arena.
## [A] ADAPTAÇÃO VISUAL de "Prelúdio e Agouro": grande floresta de árvores cujas copas impedem a luz da lua de chegar ao solo,
## chão úmido [C] (cap. 31); a entrada da clareira é um arco natural de árvores imensas, "quase um portal para outro mundo",
## com árvores antigas e um brilho suave emanando das folhas, cheiro de ervas e terra molhada [C]; fogueira de chamas esverdeadas
## no meio da clareira [C]; a tribo Haddock dançando e cuidando de plantas [C]; dálias do norte, sensíveis a auras ruins [C].
## Posição das peças, cabanas, toras, lanternas, esporos luminosos e a reação das dálias aos golpes são composição minha [A/O].
## Os Haddock aparecem só como silhuetas distantes, nunca perto da luta. Só variante noturna. Tudo é VISUAL: nada colide.
signal arena_event(name: String)   # "brilho", "vento", "neblina", "fogueira": gancho para áudio ambiente

const GRASS_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 col1 : source_color;
uniform vec4 col2 : source_color;
uniform float gust = 0.0;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	VERTEX.x += sin(TIME * 1.6 + wp.x * 1.3 + wp.z * 0.7) * 0.5 * h * (1.0 + gust * 3.0);
}
void fragment() {
	float tip = clamp(1.0 - UV.y, 0.0, 1.0);
	ALBEDO = mix(col1.rgb, col2.rgb, tip);
	EMISSION = col2.rgb * tip * 0.15;
	ROUGHNESS = 1.0;
}
"""
const MIST_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled;
uniform sampler2D noise_tex;
uniform vec4 tint : source_color;
uniform float amount = 0.3;
void fragment() {
	vec2 uv = UV * vec2(2.5, 1.0) + vec2(TIME * 0.03, 0.0);
	float n = texture(noise_tex, uv).r;
	float e = smoothstep(0.0, 0.5, UV.y) * smoothstep(1.0, 0.5, UV.y) * smoothstep(0.0, 0.15, UV.x) * smoothstep(1.0, 0.85, UV.x);
	ALBEDO = tint.rgb;
	ALPHA = smoothstep(0.25, 0.8, n) * e * amount * tint.a;
}
"""

var clock := 0.0
var key: DirectionalLight3D
var env_ref: Environment
var key_base := 0.45
var amb_base := 0.5
var fog_base := 0.02
var cloth: Array = []
var glow_t := -1.0
var next_glow := 8.0
var wind_t := -1.0
var next_wind := 15.0
var mist_amt := 0.0
var mist_t := 0.0
var next_mist := 22.0
var next_burst := 12.0
var burst_t := -1.0
var sparks: Array = []         # {n, v, life}
var leaves_fall: Array = []    # {n, v, life, ph}
var mist_mats: Array = []
var mist_quads: Array = []
var grass_mat: ShaderMaterial
var fire_light: OmniLight3D
var fire_parts: Node3D
var fire_ph := 0.0
var dahlias: Array = []        # {pet: Array[Node3D], x}
var shut_t := 0.0
var motes: Array = []
var dancers: Array = []        # {n, ph, x0}
var puffs: Array = []
var divots := 0


func build(host: Node3D) -> void:
	rng.seed = 2323
	var cloud_tex := _noise_tex(91, 0.02, 256, 128)
	# ---------------- chão úmido: terra escura com musgo e relevo; a faixa de fundo fica acima da laje escura da Stage3D
	var soil_tex := _noise_tex(81, 0.025, 256, 256)
	var soil := StandardMaterial3D.new()
	soil.albedo_texture = soil_tex
	soil.albedo_color = Color(0.20, 0.27, 0.19)
	soil.uv1_scale = Vector3(6.0, 3.0, 1.0)
	soil.roughness = 0.62
	soil.normal_enabled = true
	soil.normal_texture = _normal_tex(82, 0.05, 5.0)
	soil.normal_scale = 0.9
	soil.rim_enabled = true
	soil.rim = 0.25
	soil.rim_tint = 0.5
	var fl := MeshInstance3D.new()
	var fpm := PlaneMesh.new()
	fpm.size = Vector2(44, 12)
	fl.mesh = fpm
	fl.material_override = soil
	fl.position = Vector3(0, 0.003, -0.5)
	add_child(fl)
	var back := MeshInstance3D.new()
	var bpm := PlaneMesh.new()
	bpm.size = Vector2(90, 40)
	back.mesh = bpm
	back.material_override = soil
	back.position = Vector3(0, 0.006, -26.0)
	add_child(back)
	# ---------------- grama baixa que balança com o vento (MultiMesh) e dálias do norte
	var gsh := Shader.new()
	gsh.code = GRASS_SHADER
	grass_mat = ShaderMaterial.new()
	grass_mat.shader = gsh
	grass_mat.set_shader_parameter("col1", Color(0.05, 0.12, 0.06))
	grass_mat.set_shader_parameter("col2", Color(0.20, 0.45, 0.30))
	var blade := CylinderMesh.new()
	blade.top_radius = 0.0
	blade.bottom_radius = 0.025
	blade.height = 1.0
	blade.radial_segments = 3
	blade.rings = 2
	var ng := 520 if quality > 1 else 220
	var mmg := MultiMesh.new()
	mmg.transform_format = MultiMesh.TRANSFORM_3D
	mmg.mesh = blade
	mmg.instance_count = ng
	for i in ng:
		var z := rng.randf_range(-7.0, 3.6)
		var near := z > -1.2   # na linha de luta a grama é rala e baixa: os pés dos lutadores continuam legíveis
		if near and rng.randf() < 0.65:
			z = rng.randf_range(-7.0, -1.4)
		var hgt := rng.randf_range(0.08, 0.14) if z > -1.2 else rng.randf_range(0.14, 0.38)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, hgt, 1.0))
		mmg.set_instance_transform(i, Transform3D(b, Vector3(rng.randf_range(-12.0, 12.0), hgt * 0.5, z)))
	var gmi := MultiMeshInstance3D.new()
	gmi.multimesh = mmg
	gmi.material_override = grass_mat
	gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gmi)
	var petal_m := _lit(Color(0.78, 0.40, 0.62), 0.7)
	petal_m.emission_enabled = true
	petal_m.emission = Color(0.55, 0.20, 0.45)
	petal_m.emission_energy_multiplier = 0.5
	var stem_m := _lit(Color(0.12, 0.24, 0.12), 0.9)
	for dx in [-8.4, -6.2, -4.4, -2.6, 2.2, 5.2, 7.0, 8.8]:
		var dpos := Vector3(float(dx) + rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-4.8, -2.6))
		var h := rng.randf_range(0.5, 0.9)
		_seg(dpos, dpos + Vector3(0, h, 0), 0.02, 0.015, stem_m, self, 4)
		var head := Node3D.new()
		head.position = dpos + Vector3(0, h, 0)
		add_child(head)
		var pets: Array = []
		for pi in 8:
			var pv := Node3D.new()
			pv.rotation.y = float(pi) / 8.0 * TAU
			head.add_child(pv)
			var pb := _box_lit(Vector3(0.0, 0.0, 0.1), Vector3(0.07, 0.015, 0.2), petal_m, pv)
			pv.rotation.x = 0.0
			pets.append(pv)
		dahlias.append({"pets": pets, "x": dpos.x})
	# ---------------- arco natural: duas árvores imensas cujos galhos se encontram no alto (a "entrada da clareira")
	_ensure_tree_mats()
	_tree(Vector3(-3.6, 0.0, -5.6), 12.5, 31)
	_tree(Vector3(3.9, 0.0, -5.8), 13.0, 32)
	for sx in [-1.0, 1.0]:
		var p0 := Vector3(sx * 3.4, 7.8, -5.7)
		var p1 := Vector3(sx * 2.0, 10.2, -5.7)
		var p2 := Vector3(sx * 0.6, 11.4, -5.7)
		_seg(p0, p1, 0.34, 0.26, mat_bark, self, 7)
		_seg(p1, p2, 0.26, 0.18, mat_bark, self, 7)
		for vx in [0.4, 0.9, 1.5]:
			var vp := Vector3(sx * (2.4 - vx), 10.4, -5.6)
			_seg(vp, vp + Vector3(0.0, -rng.randf_range(2.0, 4.2), 0.0), 0.03, 0.015, mat_bark, self, 4)
	leaf_pts.append({"p": Vector3(0.0, 11.4, -5.8), "r": 2.4, "n": 30})
	# floresta ao redor: árvores antigas mais afastadas e copas que cobrem o céu (a lua não chega ao chão)
	for tp in [{"x": -8.2, "z": -7.5, "h": 12.0}, {"x": 9.0, "z": -7.0, "h": 13.5}, {"x": -12.8, "z": -9.5, "h": 14.0}, {"x": 13.5, "z": -10.0, "h": 12.5}, {"x": -1.0, "z": -13.0, "h": 15.0}]:
		_tree(Vector3(float(tp["x"]), 0.0, float(tp["z"])), float(tp["h"]), int(float(tp["x"]) * 3.0) + 40)
	for i in 9:
		leaf_pts.append({"p": Vector3(-16.0 + float(i) * 4.0, 10.8 + 1.2 * sin(float(i) * 1.7), -7.0 - float(i % 3) * 1.5), "r": 3.6, "n": 34})
	for i in 5:   # cortina de folhas baixas ao fundo, escurecendo o limite da clareira
		leaf_pts.append({"p": Vector3(-14.0 + float(i) * 7.0, 3.0 + float(i % 2) * 1.2, -11.0), "r": 3.2, "n": 24})
	# ---------------- fogueira de chamas esverdeadas no meio da clareira [C]
	var fire_pos := Vector3(3.2, 0.0, -3.3)
	var log_m := _lit(Color(0.16, 0.10, 0.07), 0.95)
	for i in 5:
		var a := float(i) / 5.0 * TAU
		_seg(fire_pos + Vector3(cos(a) * 0.55, 0.06, sin(a) * 0.55), fire_pos + Vector3(-cos(a) * 0.1, 0.34, -sin(a) * 0.1), 0.07, 0.06, log_m, self, 5)
	for i in 8:
		var a := float(i) / 8.0 * TAU
		_rock(fire_pos + Vector3(cos(a) * 0.85, 0.0, sin(a) * 0.85), Vector3(0.17, 0.11, 0.15), 600 + i, self)
	fire_parts = Node3D.new()
	fire_parts.position = fire_pos + Vector3(0, 0.2, 0)
	add_child(fire_parts)
	var fm := _unshaded(Color(0.45, 1.0, 0.60, 0.88))
	for tg in [{"x": 0.0, "z": 0.0, "h": 1.0, "r": 0.34}, {"x": -0.2, "z": 0.1, "h": 0.75, "r": 0.24}, {"x": 0.22, "z": -0.1, "h": 0.8, "r": 0.26}, {"x": 0.05, "z": 0.2, "h": 0.55, "r": 0.2}]:
		var tc := CylinderMesh.new()
		tc.top_radius = 0.0
		tc.bottom_radius = float(tg["r"])
		tc.height = float(tg["h"])
		tc.radial_segments = 6
		var tm := MeshInstance3D.new()
		tm.mesh = tc
		tm.material_override = fm
		tm.position = Vector3(float(tg["x"]), float(tg["h"]) * 0.5, float(tg["z"]))
		fire_parts.add_child(tm)
	var core := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.0
	cc.bottom_radius = 0.14
	cc.height = 0.55
	cc.radial_segments = 6
	core.mesh = cc
	core.material_override = _unshaded(Color(0.92, 1.0, 0.88, 0.95))
	core.position = Vector3(0, 0.27, 0)
	fire_parts.add_child(core)
	_shader_quad(GLOW_SHADER, Vector2(4.4, 4.4), fire_pos + Vector3(0, 0.9, 0.3), {"tint": Color(0.30, 1.0, 0.55, 0.55), "power": 1.7})
	fire_light = OmniLight3D.new()
	fire_light.light_color = Color(0.40, 1.0, 0.62)
	fire_light.light_energy = 2.4
	fire_light.omni_range = 11.0
	fire_light.position = fire_pos + Vector3(0, 1.0, 0.8)
	add_child(fire_light)
	# toras como bancos ao redor
	_seg(fire_pos + Vector3(-1.6, 0.18, 0.2), fire_pos + Vector3(-0.9, 0.18, 1.3), 0.2, 0.2, log_m, self, 7)
	_seg(fire_pos + Vector3(1.4, 0.18, 0.7), fire_pos + Vector3(1.9, 0.18, -0.6), 0.2, 0.2, log_m, self, 7)
	# lanternas penduradas de luz esverdeada nas árvores do arco [A]
	for lx in [-3.2, 3.6]:
		var ln := Node3D.new()
		ln.position = Vector3(lx, 4.6, -4.7)
		add_child(ln)
		_seg(Vector3(0, 0.0, 0), Vector3(0, 1.2, 0), 0.01, 0.01, mat_bark, ln, 3)
		_box_lit(Vector3(0, -0.1, 0), Vector3(0.22, 0.3, 0.22), _unshaded(Color(0.55, 1.0, 0.7, 0.9)), ln)
		_shader_quad(GLOW_SHADER, Vector2(1.6, 1.6), ln.position + Vector3(0, -0.1, 0.2), {"tint": Color(0.35, 1.0, 0.6, 0.45), "power": 1.6})
		cloth.append({"n": ln, "ph": rng.randf() * 6.0})
	# ---------------- tribo Haddock ao longe: silhuetas dançando em volta de outra fogueira [C: dançando, cuidando das plantas]
	var sil := _lit(Color(0.03, 0.05, 0.04), 1.0)
	var far_fire := Vector3(-5.5, 0.0, -14.0)
	_shader_quad(GLOW_SHADER, Vector2(5.0, 3.0), far_fire + Vector3(0, 0.9, 0.4), {"tint": Color(0.30, 1.0, 0.55, 0.5), "power": 1.5})
	for i in 5:
		var a := float(i) / 5.0 * TAU
		var dn := Node3D.new()
		dn.position = far_fire + Vector3(cos(a) * 2.0, 0.0, sin(a) * 1.4)
		add_child(dn)
		_seg(Vector3(0, 0.0, 0), Vector3(0, 1.2, 0), 0.19, 0.14, sil, dn, 6)
		_blob(Vector3(0, 1.4, 0), Vector3(0.13, 0.15, 0.13), 700 + i, sil, dn)
		_seg(Vector3(0.12, 1.05, 0), Vector3(0.4, 1.5, 0), 0.03, 0.03, sil, dn, 4)
		_seg(Vector3(-0.12, 1.05, 0), Vector3(-0.4, 1.5, 0), 0.03, 0.03, sil, dn, 4)
		dancers.append({"n": dn, "ph": float(i) * 1.3, "x0": dn.position.x, "z0": dn.position.z, "a": a})
	# ---------------- raios de lua entre as copas, névoa rasteira e esporos luminosos
	for i in 3:
		var rm := _shader_quad(RAY_SHADER, Vector2(1.6, 11.0), Vector3(-5.0 + float(i) * 5.5, 5.5, -6.5), {"tint": Color(0.55, 0.78, 1.0, 0.13), "phase": float(i) * 2.0})
		var rq: MeshInstance3D = get_child(get_child_count() - 1)
		rq.rotation_degrees.z = -14.0
	var msh := Shader.new()
	msh.code = MIST_SHADER
	for ml in [{"z": -2.2, "y": 0.55, "w": 34.0, "h": 1.6, "a": 0.55}, {"z": -8.0, "y": 1.0, "w": 50.0, "h": 2.4, "a": 0.8}]:
		var mm := ShaderMaterial.new()
		mm.shader = msh
		mm.set_shader_parameter("noise_tex", cloud_tex)
		mm.set_shader_parameter("tint", Color(0.55, 0.85, 0.80, 0.55))
		mm.set_shader_parameter("amount", float(ml["a"]) * 0.45)
		var mq := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(float(ml["w"]), float(ml["h"]))
		mq.mesh = qm
		mq.material_override = mm
		mq.position = Vector3(0, float(ml["y"]), float(ml["z"]))
		mq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mq)
		mist_mats.append({"m": mm, "base": float(ml["a"]) * 0.45})
		mist_quads.append(mq)
	var nm := 30 if quality > 1 else 12
	for i in nm:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.1, 0.1)
		mi.mesh = q
		var gm := ShaderMaterial.new()
		var gs := Shader.new()
		gs.code = GLOW_SHADER
		gm.shader = gs
		gm.set_shader_parameter("tint", Color(0.55, 1.0, 0.75, 0.9))
		gm.set_shader_parameter("power", 1.2)
		mi.material_override = gm
		mi.position = Vector3(rng.randf_range(-11.0, 11.0), rng.randf_range(0.4, 4.5), rng.randf_range(-8.0, -1.5))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		motes.append({"n": mi, "ph": rng.randf() * 6.0, "sp": rng.randf_range(0.1, 0.35)})
	_build_foliage()
	leaf_mat.set_shader_parameter("tint", Color(0.10, 0.20, 0.14))
	leaf_mat.set_shader_parameter("glow_col", Color(0.35, 1.0, 0.65))
	leaf_mat.set_shader_parameter("glow", 0.35)


## Luar quase bloqueado pela copa: pouca luz fria; quem ilumina é a fogueira verde e as folhas.
func post_build(k: DirectionalLight3D, fill: DirectionalLight3D, e: Environment) -> void:
	key = k
	env_ref = e
	k.rotation_degrees = Vector3(-50, 20, 0)
	k.light_color = Color(0.50, 0.68, 0.95)
	k.light_energy = key_base
	fill.rotation_degrees = Vector3(-20, -140, 0)
	fill.light_color = Color(0.30, 0.65, 0.50)
	fill.light_energy = 0.55
	e.ambient_light_energy = amb_base
	fog_base = e.fog_density if e.fog_enabled else 0.02


# ---------------------------------------------------------------- eventos e interação (só visuais)
func _spark_burst(n: int, big: bool) -> void:
	for i in n:
		var sp := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.07, 0.07)
		sp.mesh = q
		var gm := ShaderMaterial.new()
		var gs := Shader.new()
		gs.code = GLOW_SHADER
		gm.shader = gs
		gm.set_shader_parameter("tint", Color(0.55, 1.0, 0.7, 1.0))
		gm.set_shader_parameter("power", 1.0)
		sp.material_override = gm
		sp.position = fire_parts.global_position + Vector3(rng.randf_range(-0.2, 0.2), 0.8, rng.randf_range(-0.1, 0.1))
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sp)
		sparks.append({"n": sp, "v": Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(1.4, 3.0) * (1.5 if big else 1.0), rng.randf_range(-0.3, 0.3)), "life": rng.randf_range(0.8, 1.8)})


## Intro: câmera parte baixa, olhando a fogueira e a copa e o evento-assinatura dispara no plano de apresentação.
func _init() -> void:
	intro_a = {"pos": Vector3(5.5, 0.8, 11.0), "look": Vector3(2.5, 2.6, -5.0), "fov": 38.0}
func _do_beat() -> void:
	next_glow = 0.0
	next_wind = 1.2


func tick(dt: float, fill: DirectionalLight3D) -> void:
	clock += dt
	# fogueira oscila continuamente
	fire_ph += dt
	var fk := 0.85 + 0.2 * sin(fire_ph * 9.0) + 0.1 * sin(fire_ph * 23.0)
	fire_parts.scale = Vector3(1.0, 0.8 + 0.4 * fk, 1.0)
	fire_light.light_energy = 2.4 * fk * (1.5 if burst_t >= 0.0 else 1.0)
	# 1) onda de brilho: as folhas acendem em pulso, uma onda atravessa a floresta
	next_glow -= dt
	if next_glow <= 0.0 and glow_t < 0.0:
		glow_t = 0.0
		next_glow = rng.randf_range(18.0, 28.0)
		arena_event.emit("brilho")
	var gl := 0.35
	if glow_t >= 0.0:
		glow_t += dt
		gl = 0.35 + 0.9 * sin(clampf(glow_t / 3.6, 0.0, 1.0) * PI)
		if glow_t >= 3.6:
			glow_t = -1.0
	leaf_mat.set_shader_parameter("glow", gl)
	# 2) vento nas copas: árvores e grama inclinam, folhas luminosas se soltam
	next_wind -= dt
	if next_wind <= 0.0 and wind_t < 0.0:
		wind_t = 0.0
		next_wind = rng.randf_range(24.0, 36.0)
		arena_event.emit("vento")
		for i in 14:
			_drop_leaf(Vector3(rng.randf_range(-9.0, 9.0), rng.randf_range(7.0, 11.0), rng.randf_range(-7.0, -3.0)))
	var gust := 0.0
	if wind_t >= 0.0:
		wind_t += dt
		gust = sin(clampf(wind_t / 4.0, 0.0, 1.0) * PI)
		if wind_t >= 4.0:
			wind_t = -1.0
	leaf_mat.set_shader_parameter("gust", gust)
	grass_mat.set_shader_parameter("gust", gust)
	for t in sway:
		(t["n"] as Node3D).rotation.z = sin(clock * 0.7 + float(t["ph"])) * float(t["amp"]) * (1.0 + 4.0 * gust)
	for c in cloth:
		(c["n"] as Node3D).rotation.z = sin(clock * 1.4 + float(c["ph"])) * (0.05 + 0.2 * gust)
	# 3) neblina rasteira passa pela clareira
	next_mist -= dt
	if next_mist <= 0.0 and mist_t <= 0.0:
		mist_t = 10.0
		next_mist = rng.randf_range(34.0, 48.0)
		arena_event.emit("neblina")
	var mt := 0.0
	if mist_t > 0.0:
		mist_t -= dt
		mt = 1.0
	mist_amt = move_toward(mist_amt, mt, dt * 0.25)
	for i in mist_mats.size():
		(mist_mats[i]["m"] as ShaderMaterial).set_shader_parameter("amount", float(mist_mats[i]["base"]) * (1.0 + 1.1 * mist_amt))
	# 4) a fogueira estala: faíscas verdes sobem e a luz dá um clarão
	next_burst -= dt
	if next_burst <= 0.0 and burst_t < 0.0:
		burst_t = 0.0
		next_burst = rng.randf_range(16.0, 26.0)
		_spark_burst(18, true)
		arena_event.emit("fogueira")
	if burst_t >= 0.0:
		burst_t += dt
		if burst_t > 0.5:
			burst_t = -1.0
	for s in sparks.duplicate():
		var n: MeshInstance3D = s["n"]
		s["life"] = float(s["life"]) - dt
		var v: Vector3 = s["v"]
		v.x += sin(clock * 3.0 + n.position.y) * dt * 0.8
		n.position += v * dt
		n.scale = Vector3.ONE * clampf(float(s["life"]), 0.0, 1.0)
		if float(s["life"]) <= 0.0:
			n.queue_free()
			sparks.erase(s)
	for lf in leaves_fall.duplicate():
		var n: MeshInstance3D = lf["n"]
		lf["life"] = float(lf["life"]) - dt
		n.position += Vector3(sin(clock * 1.7 + float(lf["ph"])) * 0.5 + 0.7 * gust, -0.9, 0.0) * dt
		n.rotation.z += dt * 2.0
		n.rotation.y += dt * 1.2
		if n.position.y < 0.05 or float(lf["life"]) <= 0.0:
			n.queue_free()
			leaves_fall.erase(lf)
	# poeira de esporos luminosos flutua; silhuetas distantes dançam
	for m in motes:
		var mn: MeshInstance3D = m["n"]
		mn.position.y += dt * float(m["sp"]) * 0.5
		mn.position.x += sin(clock * 0.5 + float(m["ph"])) * dt * 0.3
		(mn.material_override as ShaderMaterial).set_shader_parameter("tint", Color(0.55, 1.0, 0.75, 0.55 + 0.4 * sin(clock * 1.5 + float(m["ph"]))))
		if mn.position.y > 5.0:
			mn.position.y = 0.4
	for d in dancers:
		var dn: Node3D = d["n"]
		var a: float = float(d["a"]) + clock * 0.35
		dn.position.x = -5.5 + cos(a) * 2.0
		dn.position.z = -14.0 + sin(a) * 1.4
		dn.position.y = absf(sin(clock * 2.6 + float(d["ph"]))) * 0.12
		dn.rotation.y = -a
	# dálias sensível a aura ruim: fecham quando há golpe forte e reabrem devagar
	shut_t = maxf(0.0, shut_t - dt)
	var open_k := 1.0 - clampf(shut_t / 6.0, 0.0, 1.0)
	for dh in dahlias:
		for pv in dh["pets"]:
			(pv as Node3D).rotation.x = lerpf(1.2, 0.15, open_k * (0.9 + 0.1 * sin(clock + float(dh["x"]))))
	for pf in puffs.duplicate():
		var n: MeshInstance3D = pf["n"]
		pf["t"] = float(pf["t"]) + dt
		n.position.y += dt * 0.5
		n.scale = Vector3.ONE * (1.0 + float(pf["t"]) * 1.6)
		(n.material_override as StandardMaterial3D).albedo_color.a = 0.3 * (1.0 - float(pf["t"]) / 0.9)
		if float(pf["t"]) >= 0.9:
			n.queue_free()
			puffs.erase(pf)


func _drop_leaf(pos: Vector3) -> void:
	if leaves_fall.size() > 24:
		return
	var lf := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.08)
	lf.mesh = q
	var m := _unshaded(Color(0.40, 0.95, 0.60, 0.85))
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	lf.material_override = m
	lf.position = pos
	lf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lf)
	leaves_fall.append({"n": lf, "life": 9.0, "ph": rng.randf() * 6.0})


func on_hit(x: float, heavy: bool) -> void:
	if puffs.size() < 8:
		var pf := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.45, 0.25, 0.3)
		pf.mesh = bx
		pf.material_override = _unshaded(Color(0.55, 0.78, 0.65, 0.3))   # esporos e terra úmida
		pf.position = Vector3(x, 0.12, 0.4)
		pf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pf)
		puffs.append({"n": pf, "t": 0.0})
	if heavy:
		shut_t = 6.0                 # as dálias se fecham diante da aura do combate [C: sensíveis a auras ruins]
		for i in 3:
			_drop_leaf(Vector3(x + rng.randf_range(-2.0, 2.0), rng.randf_range(5.0, 8.0), rng.randf_range(-5.0, -3.0)))
		if divots < 10:              # buracos de pisada na terra mole
			divots += 1
			var d := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			var s := 0.45 + rng.randf() * 0.4
			pm.size = Vector2(s, s * 0.6)
			d.mesh = pm
			d.material_override = _lit(Color(0.07, 0.10, 0.07, 0.7), 0.5)
			d.position = Vector3(x, 0.012, 0.4 + rng.randf_range(-0.8, 0.8))
			add_child(d)
