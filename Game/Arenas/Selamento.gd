extends "res://Game/Arenas/ArenaKit.gd"
## Círculo de Selamento — planície sombria de Karamarraw onde Razor ficou preso por mil anos. Módulo próprio da arena.
## [C] de "Prelúdio e Agouro": planície sombria na ilha de Karamarraw, círculo perfeito de terra queimada, solo morto e
## ossadas antigas espalhadas, o lugar do selo onde Razor esteve preso por mil anos.
## [A] runas que brilham no anel (ligadas ao selo divino estudado por Varhen: Casthiel, Lunarys, Plads), pulso das runas,
## cinzas à deriva, árvores mortas e céu de brasa; Varhen reage no selo (runas douradas) [O]. Composição e eventos [A/O].
## Tudo aqui é VISUAL: nada colide nem altera a simulação.
signal arena_event(name: String)   # "pulso", "cinzas": gancho para o áudio ambiente (AmbientBed)

const SEAL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled;
uniform vec4 glow : source_color;
uniform float pulse = 0.2;
uniform float flash = 0.0;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	vec2 q = p * 7.0; vec2 iq = floor(q); vec2 fq = fract(q); fq = fq * fq * (3.0 - 2.0 * fq);
	float nz = mix(mix(h21(iq), h21(iq + vec2(1.0, 0.0)), fq.x), mix(h21(iq + vec2(0.0, 1.0)), h21(iq + vec2(1.0, 1.0)), fq.x), fq.y);
	float scorch = (1.0 - smoothstep(0.80, 0.97, r)) * (0.5 + 0.3 * nz);
	float ring_o = smoothstep(0.012, 0.0, abs(r - 0.90));
	float ring_m = smoothstep(0.010, 0.0, abs(r - 0.70));
	float ring_i = smoothstep(0.010, 0.0, abs(r - 0.34));
	float seg = floor((a + 3.14159) / 6.28318 * 24.0);
	float cell = fract((a + 3.14159) / 6.28318 * 24.0);
	float g = step(0.5, h21(vec2(seg, 3.0)));
	float glyph = step(0.78, r) * step(r, 0.88) * step(0.2, cell) * step(cell, 0.8) * (0.45 + 0.55 * g) * step(0.35, h21(vec2(seg, 9.0)) + 0.3 * sin(cell * 9.0));
	float tri = step(abs(fract(a * 3.0 / 6.28318 + 0.0) - 0.5), 0.02) * step(r, 0.70) * step(0.34, r);
	float rune = clamp(ring_o + ring_m + ring_i + glyph + tri * 0.8, 0.0, 1.0);
	float k = (0.35 + 0.65 * pulse + flash) * rune;
	vec3 col = glow.rgb * (1.0 + flash);
	float dark = scorch * 0.78;
	ALBEDO = mix(vec3(0.02, 0.012, 0.015), col, clamp(k, 0.0, 1.0));
	ALPHA = clamp(dark + k, 0.0, 0.97) * (1.0 - smoothstep(0.96, 1.0, r));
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
	ALPHA = smoothstep(0.48, 0.78, n) * edge * tint.a;
}
"""

var stage: Node3D
var clock := 0.0
var mat_bone: StandardMaterial3D
var seal_mat: ShaderMaterial
var pulse := 0.2
var pulse_t := -1.0
var pulse_next := 8.0
var flash := 0.0
var ash: Array = []        # {n, vx, vy, ph}
var puffs: Array = []
var gust := 0.0
var gust_next := 11.0
var cracks := 0


func _init() -> void:
	intro_a = {"pos": Vector3(-7.0, 0.9, 11.0), "look": Vector3(1.5, 1.0, -4.0), "fov": 36.0}


func _do_beat() -> void:
	pulse_next = 0.2


func _bone(pos: Vector3, yaw: float, s: float, sd: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = sd
	match sd % 3:
		0:   # osso longo
			var a := pos
			var b := pos + Vector3(cos(yaw), 0.0, sin(yaw)) * 0.55 * s
			_seg(a, b, 0.035 * s, 0.035 * s, mat_bone, null, 5)
			for e in [a, b]:
				var k := MeshInstance3D.new()
				var sp := SphereMesh.new()
				sp.radius = 0.055 * s
				sp.height = 0.11 * s
				k.mesh = sp
				k.material_override = mat_bone
				k.position = e
				add_child(k)
		1:   # caixa torácica: costelas em arco
			for i in 5:
				var o := pos + Vector3(cos(yaw + 1.57), 0.0, sin(yaw + 1.57)) * float(i - 2) * 0.1 * s
				_seg(o + Vector3(0, 0.01, 0), o + Vector3(cos(yaw), 0.18 * s, sin(yaw)) * 0.2 * s, 0.018 * s, 0.012 * s, mat_bone, null, 4)
				_seg(o + Vector3(cos(yaw), 0.18 * s, sin(yaw)) * 0.2 * s, o + Vector3(cos(yaw) * 0.4 * s, 0.02, sin(yaw) * 0.4 * s), 0.012 * s, 0.012 * s, mat_bone, null, 4)
		_:   # crânio
			var k := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.055 * s
			sp.height = 0.09 * s
			k.mesh = sp
			k.material_override = mat_bone
			k.position = pos + Vector3(0, 0.04 * s, 0)
			add_child(k)
			var jaw := MeshInstance3D.new()
			var bx := BoxMesh.new()
			bx.size = Vector3(0.05, 0.025, 0.04) * s
			jaw.mesh = bx
			jaw.material_override = mat_bone
			jaw.position = pos + Vector3(0.03 * s, 0.012 * s, 0.0)
			add_child(jaw)


func _dead_tree(base: Vector3, h: float, sd: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var wood := _lit(Color(0.07, 0.05, 0.06), 1.0)
	var top := base + Vector3(r.randf_range(-0.4, 0.4), h, 0)
	_seg(base, top, 0.22, 0.07, wood, null, 6)
	for i in 4:
		var f := 0.4 + 0.15 * float(i)
		var o := base.lerp(top, f)
		var dirx := (-1.0 if i % 2 == 0 else 1.0)
		var tip := o + Vector3(dirx * r.randf_range(0.8, 1.7), r.randf_range(0.3, 1.0), r.randf_range(-0.3, 0.3))
		_seg(o, tip, 0.06, 0.015, wood, null, 5)
		_seg(tip, tip + Vector3(dirx * 0.4, r.randf_range(0.2, 0.6), 0), 0.02, 0.008, wood, null, 4)


func build(host: Node3D) -> void:
	stage = host
	rng.seed = 7117
	mat_bone = _lit(Color(0.55, 0.50, 0.44), 0.95)
	var cloud_tex := _noise_tex(77, 0.012, 256, 128)
	# --- céu de brasa: lua pálida velada, brilho avermelhado no horizonte e nuvens pesadas
	_shader_quad(GLOW_SHADER, Vector2(40, 30), Vector3(3.0, 3.0, -41.5), {"tint": Color(0.70, 0.16, 0.16, 0.85), "power": 1.5})
	_shader_quad(GLOW_SHADER, Vector2(7, 7), Vector3(9.0, 13.0, -41.0), {"tint": Color(0.88, 0.80, 0.74, 0.9), "power": 0.6})
	_shader_quad(CLOUD_SHADER, Vector2(140, 14), Vector3(0, 12.0, -38.0), {"noise_tex": cloud_tex, "tint": Color(0.36, 0.14, 0.18, 0.9), "drift": 0.004})
	_shader_quad(CLOUD_SHADER, Vector2(140, 9), Vector3(12, 6.5, -37.5), {"noise_tex": cloud_tex, "tint": Color(0.55, 0.22, 0.20, 0.75), "drift": 0.006})
	var ridge := _lit(Color(0.06, 0.03, 0.05), 1.0)
	for i in 9:   # serras mortas ao longe
		var m := _rock(Vector3(-40.0 + i * 10.0, 1.2, -33.0), Vector3(8.0 + (i % 3) * 2.0, 2.0 + float((i * 7) % 5) * 0.8, 3.0), 300 + i)
		m.material_override = ridge
	# --- chão: planície de terra morta e cinza
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(90, 40)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = _noise_tex(19, 0.03, 256, 256)
	gm.albedo_color = Color(0.30, 0.22, 0.21)
	gm.uv1_scale = Vector3(7.0, 3.0, 1.0)
	gm.roughness = 1.0
	gm.normal_enabled = true
	gm.normal_texture = _normal_tex(21, 0.06, 0.5)
	gm.normal_scale = 0.6
	ground.material_override = gm
	ground.position = Vector3(0, 0.002, -8.0)
	add_child(ground)
	# --- o círculo de selamento (terra queimada com runas que pulsam)
	var seal := MeshInstance3D.new()
	var sq := PlaneMesh.new()
	sq.size = Vector2(13.0, 13.0)
	seal.mesh = sq
	var sh := Shader.new()
	sh.code = SEAL_SHADER
	seal_mat = ShaderMaterial.new()
	seal_mat.shader = sh
	seal_mat.set_shader_parameter("glow", Color(1.0, 0.34, 0.22))
	seal.material_override = seal_mat
	seal.position = Vector3(0, 0.014, 0.2)
	seal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(seal)
	# --- ossadas antigas espalhadas
	for i in (26 if quality >= 1 else 12):
		var ang := rng.randf() * TAU
		var rad := rng.randf_range(1.0, 7.5)
		_bone(Vector3(cos(ang) * rad * 1.3, 0.03, sin(ang) * rad * 0.7 + 0.2), rng.randf() * TAU, rng.randf_range(0.8, 1.6), 400 + i)
	# --- rochas escuras e árvores mortas ao redor
	var rk := _lit(Color(0.07, 0.05, 0.06), 1.0)
	for sx in [-1.0, 1.0]:
		for j in 3:
			var m := _rock(Vector3(sx * (13.0 + 3.0 * j), 0.0, -3.0 - 2.5 * j), Vector3(3.0 + j, 3.0 + 1.5 * j, 2.6), 500 + j + int(sx > 0.0) * 5)
			m.material_override = rk
		_dead_tree(Vector3(sx * 9.5, 0.0, -6.0), 4.8, 610 + int(sx))
		_dead_tree(Vector3(sx * 6.4, 0.0, -9.5), 3.6, 620 + int(sx))
	_dead_tree(Vector3(-2.5, 0.0, -13.0), 5.5, 630)
	# --- fragmentos de cinza e brasa no chão (MultiMesh; a quantidade acompanha a qualidade gráfica)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var fq := QuadMesh.new()
	fq.size = Vector2(0.06, 0.06)
	mm.mesh = fq
	mm.instance_count = 320 if quality >= 2 else 140 if quality == 1 else 50
	for i in mm.instance_count:
		var tr := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(rng.randf_range(-11, 11), 0.02, rng.randf_range(-9, 3.5)))
		tr.basis = tr.basis.scaled(Vector3.ONE * rng.randf_range(0.5, 2.2))
		mm.set_instance_transform(i, tr)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _unshaded(Color(0.70, 0.30, 0.22, 0.75))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	# --- cinzas à deriva e brasas
	var ash_m := _unshaded(Color(0.85, 0.55, 0.45, 0.55))
	for i in (60 if quality >= 2 else 24 if quality == 1 else 10):
		var mi := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.03, 0.03, 0.03)
		mi.mesh = bx
		mi.material_override = ash_m
		mi.position = Vector3(rng.randf_range(-9, 9), rng.randf_range(0.2, 4.5), rng.randf_range(-7, 3))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		ash.append({"n": mi, "vx": rng.randf_range(0.05, 0.25), "vy": rng.randf_range(-0.12, 0.1), "ph": rng.randf() * TAU})


func post_build(key: DirectionalLight3D, fill: DirectionalLight3D, e: Environment) -> void:
	key.rotation_degrees = Vector3(-18, 160, 0)
	key.light_energy = 0.95
	key.light_color = Color(1.0, 0.42, 0.30)
	fill.rotation_degrees = Vector3(-20, -30, 0)
	fill.light_color = Color(0.55, 0.45, 0.85)
	fill.light_energy = 0.55
	e.ambient_light_energy = 0.5


func tick(dt: float, fill: DirectionalLight3D) -> void:
	clock += dt
	pulse_next -= dt
	if pulse_next <= 0.0:
		pulse_next = randf_range(9.0, 15.0)
		pulse_t = 0.0
		arena_event.emit("pulso")
	if pulse_t >= 0.0:
		pulse_t += dt
		pulse = 0.2 + 0.8 * sin(minf(pulse_t / 2.4, 1.0) * PI)
		if pulse_t >= 2.4:
			pulse_t = -1.0
	else:
		pulse = 0.2 + 0.08 * sin(clock * 1.3)
	flash = maxf(0.0, flash - dt * 1.6)
	seal_mat.set_shader_parameter("pulse", pulse)
	seal_mat.set_shader_parameter("flash", flash)
	gust_next -= dt
	if gust_next <= 0.0:
		gust_next = randf_range(10.0, 18.0)
		gust = 1.0
		arena_event.emit("cinzas")
	gust = maxf(0.0, gust - dt * 0.35)
	for a in ash:
		var n: MeshInstance3D = a["n"]
		n.position.x += dt * (float(a["vx"]) + gust * 2.2)
		n.position.y += dt * (float(a["vy"]) + sin(clock * 0.8 + float(a["ph"])) * 0.05)
		if n.position.x > 10.0:
			n.position.x = -10.0
		if n.position.y < 0.1:
			n.position.y = 4.5
	for pf in puffs.duplicate():
		pf["t"] = float(pf["t"]) + dt
		var n: MeshInstance3D = pf["n"]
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
		pf.material_override = _unshaded(Color(0.40, 0.28, 0.26, 0.4))
		pf.position = Vector3(x, 0.15, 0.4)
		add_child(pf)
		puffs.append({"n": pf, "t": 0.0})
	if heavy:   # golpe forte faz as runas do selo reagirem
		flash = maxf(flash, 0.45)
		pulse_t = maxf(pulse_t, 0.0) if pulse_t >= 0.0 else 0.0


## Ultimate: o selo acende por inteiro.
func on_ult(start: bool) -> void:
	if start:
		flash = 1.2
		pulse_t = 0.0
		arena_event.emit("pulso")
