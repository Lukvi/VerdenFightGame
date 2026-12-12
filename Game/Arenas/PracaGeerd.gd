extends "res://Game/Arenas/ArenaKit.gd"
## Praça de Geerd ao Entardecer (Veroogh) — povoado congelado do norte. Módulo próprio da arena.
## [C] de "Prelúdio e Agouro": praça central, estátuas simples de mármore cobertas por neve e lanternas com chamas vivas;
## a estalagem "O Porco Dourado" fica de frente para a praça.
## [A] fachada da estalagem com janelas acesas ao fundo (a transição para o interior fica fora desta versão), neve caindo,
## casas ao redor, eventos "neve" (rajada) e "lanternas" (as chamas ganham força) [A/O]. Tudo VISUAL: nada colide.
signal arena_event(name: String)   # "neve", "lanternas"

var stage: Node3D
var clock := 0.0
var lanterns: Array = []   # {l, f, ph}
var snow: Array = []       # {n, vx, vy, ph}
var gust := 0.0
var gust_next := 9.0
var boost := 0.0
var boost_next := 12.0
var windows: Array = []
var puffs: Array = []


func _init() -> void:
	intro_a = {"pos": Vector3(-7.0, 1.1, 11.5), "look": Vector3(1.5, 2.0, -6.0), "fov": 37.0}


func _do_beat() -> void:
	boost_next = 0.2


func _house(x: float, z: float, w: float, h: float, col: Color, lit: bool) -> void:
	var wall := _lit(col, 1.0)
	_slab(Vector3(x, h * 0.5, z), Vector3(w, h, 3.0), wall, self)
	_slab(Vector3(x, h + 0.25, z), Vector3(w + 0.6, 0.5, 3.4), _lit(Color(0.92, 0.94, 1.0), 1.0), self)   # telhado nevado
	var wm := _unshaded(Color(1.0, 0.72, 0.36) if lit else Color(0.10, 0.12, 0.18))
	if lit:
		windows.append(wm)
	var beam := _lit(Color(0.16, 0.10, 0.07), 0.9)
	for bxp in [-0.5, 0.5]:   # vigas de madeira nos cantos e friso sob o telhado
		_slab(Vector3(x + bxp * (w - 0.3), h * 0.5, z + 1.52), Vector3(0.3, h, 0.1), beam, self)
	_slab(Vector3(x, h - 0.15, z + 1.52), Vector3(w, 0.3, 0.1), beam, self)
	_slab(Vector3(x, 0.15, z + 1.55), Vector3(w, 0.3, 0.12), _lit(Color(0.95, 0.96, 1.0), 1.0), self)   # neve na base
	for i in int(w / 2.2):
		var q := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.7, 0.9, 0.05)
		q.mesh = bx
		q.material_override = wm
		q.position = Vector3(x - w * 0.5 + 1.2 + 2.2 * float(i), h * 0.55, z + 1.55)
		add_child(q)
		_slab(Vector3(x - w * 0.5 + 1.2 + 2.2 * float(i), h * 0.55, z + 1.52), Vector3(0.95, 1.15, 0.05), beam, self)


func _statue(x: float, z: float, sd: int) -> void:
	var marble := _lit(Color(0.80, 0.82, 0.88), 0.7)
	var snowm := _lit(Color(0.96, 0.97, 1.0), 1.0)
	_box_lit(Vector3(x, 0.4, z), Vector3(0.9, 0.8, 0.9), marble, self)
	_seg(Vector3(x, 0.8, z), Vector3(x, 2.1, z), 0.32, 0.22, marble, null, 8)
	var hd := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.2
	sp.height = 0.4
	hd.mesh = sp
	hd.material_override = marble
	hd.position = Vector3(x, 2.3, z)
	add_child(hd)
	var cap := MeshInstance3D.new()   # neve acumulada nos ombros e na cabeça
	var cs := SphereMesh.new()
	cs.radius = 0.26
	cs.height = 0.22
	cap.mesh = cs
	cap.material_override = snowm
	cap.position = Vector3(x, 2.46, z)
	add_child(cap)
	_slab(Vector3(x, 0.82, z), Vector3(1.0, 0.1, 1.0), snowm, self)


func _lantern(x: float, z: float) -> void:
	var iron := _lit(Color(0.08, 0.08, 0.10), 0.6)
	_seg(Vector3(x, 0, z), Vector3(x, 2.6, z), 0.07, 0.05, iron, null, 6)
	var fl := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.14
	sp.height = 0.34
	fl.mesh = sp
	fl.material_override = _unshaded(Color(1.0, 0.66, 0.28))
	fl.position = Vector3(x, 2.75, z)
	add_child(fl)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.66, 0.34)
	l.light_energy = 1.3
	l.omni_range = 6.0
	l.position = Vector3(x, 2.75, z + 0.4)
	add_child(l)
	lanterns.append({"l": l, "f": fl, "ph": rng.randf() * TAU})


func build(host: Node3D) -> void:
	stage = host
	rng.seed = 9393
	var cloud_tex := _noise_tex(53, 0.012, 256, 128)
	_shader_quad(GLOW_SHADER, Vector2(40, 22), Vector3(-6.0, 2.0, -41.5), {"tint": Color(0.96, 0.52, 0.40, 0.8), "power": 1.5})
	var cloud := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled;
uniform sampler2D noise_tex;
uniform vec4 tint : source_color;
void fragment() {
	float n = texture(noise_tex, UV * vec2(1.6, 0.9) + vec2(TIME * 0.004, 0.0)).r;
	float edge = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.55, UV.y);
	ALBEDO = tint.rgb * (0.75 + 0.5 * n);
	ALPHA = smoothstep(0.45, 0.78, n) * edge * tint.a;
}
"""
	_shader_quad(cloud, Vector2(140, 14), Vector3(0, 11.0, -38.0), {"noise_tex": cloud_tex, "tint": Color(0.55, 0.40, 0.55, 0.9)})
	_shader_quad(cloud, Vector2(140, 9), Vector3(-10, 5.5, -37.5), {"noise_tex": cloud_tex, "tint": Color(0.95, 0.60, 0.50, 0.7)})
	var ridge := _lit(Color(0.20, 0.22, 0.34), 1.0)
	for i in 9:   # montanhas nevadas do norte
		var m := _rock(Vector3(-40.0 + i * 10.0, 1.8, -33.0), Vector3(8.0 + (i % 3) * 2.0, 3.0 + float((i * 5) % 4) * 1.2, 3.0), 700 + i)
		m.material_override = ridge
	# chão de neve com marcas de pegadas
	var gr := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(90, 40)
	gr.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.82, 0.85, 0.96)
	gm.uv1_scale = Vector3(7, 3, 1)
	gm.roughness = 0.9
	gm.normal_enabled = true
	gm.normal_texture = _normal_tex(63, 0.05, 0.35)
	gr.material_override = gm
	gr.position = Vector3(0, 0.002, -8.0)
	add_child(gr)
	_slab(Vector3(0, 0.008, -1.0), Vector3(15, 0.02, 7.0), _lit(Color(0.70, 0.72, 0.82), 0.9), self)   # pavimento da praça sob a neve fina
	# fachada da estalagem "O Porco Dourado" ao fundo e casas ao redor
	_house(0.0, -9.0, 9.0, 4.6, Color(0.46, 0.30, 0.20), true)
	_slab(Vector3(0.0, 1.2, -7.42), Vector3(1.4, 2.4, 0.1), _lit(Color(0.20, 0.12, 0.08), 0.8), self)   # porta
	var sign_m := MeshInstance3D.new()
	var sq := BoxMesh.new()
	sq.size = Vector3(1.6, 0.8, 0.12)
	sign_m.mesh = sq
	sign_m.material_override = _lit(Color(0.78, 0.58, 0.20), 0.5)
	sign_m.position = Vector3(0.0, 3.3, -7.3)
	add_child(sign_m)
	_house(-11.5, -9.5, 7.0, 3.8, Color(0.36, 0.30, 0.34), false)
	_house(11.5, -9.5, 7.0, 4.0, Color(0.34, 0.30, 0.30), true)
	_house(-18.0, -12.0, 7.0, 3.6, Color(0.30, 0.28, 0.32), false)
	_house(18.0, -12.0, 7.0, 3.6, Color(0.30, 0.28, 0.32), false)
	# estátuas de mármore cobertas de neve e lanternas com chama viva
	_statue(-3.6, -6.2, 1)
	_statue(3.6, -6.2, 2)
	for lx in [-8.5, -3.2, 3.2, 8.5]:
		_lantern(lx, -4.2 if absf(lx) < 5.0 else -5.0)
	# neve caindo (nós animados) e flocos parados (MultiMesh; acompanham a qualidade)
	var sn := _unshaded(Color(1.0, 1.0, 1.0, 0.85))
	for i in (70 if quality >= 2 else 30 if quality == 1 else 12):
		var mi := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.04, 0.04, 0.04)
		mi.mesh = bx
		mi.material_override = sn
		mi.position = Vector3(rng.randf_range(-10, 10), rng.randf_range(0.2, 6.0), rng.randf_range(-8, 3))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		snow.append({"n": mi, "vx": rng.randf_range(-0.15, 0.1), "vy": rng.randf_range(-0.9, -0.4), "ph": rng.randf() * TAU})
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var fq := QuadMesh.new()
	fq.size = Vector2(0.05, 0.05)
	mm.mesh = fq
	mm.instance_count = 260 if quality >= 2 else 100 if quality == 1 else 36
	for i in mm.instance_count:
		var tr := Transform3D(Basis(), Vector3(rng.randf_range(-13, 13), rng.randf_range(0.4, 7.0), rng.randf_range(-12, 4)))
		tr.basis = tr.basis.scaled(Vector3.ONE * rng.randf_range(0.6, 1.6))
		mm.set_instance_transform(i, tr)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _unshaded(Color(1.0, 1.0, 1.0, 0.6))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func post_build(key: DirectionalLight3D, fill: DirectionalLight3D, e: Environment) -> void:
	key.rotation_degrees = Vector3(-14, 160, 0)
	key.light_energy = 0.9
	key.light_color = Color(1.0, 0.62, 0.48)
	fill.rotation_degrees = Vector3(-24, -30, 0)
	fill.light_color = Color(0.55, 0.65, 1.0)
	fill.light_energy = 0.75
	e.ambient_light_energy = 0.7


func tick(dt: float, fill: DirectionalLight3D) -> void:
	clock += dt
	gust_next -= dt
	if gust_next <= 0.0:
		gust_next = randf_range(10.0, 16.0)
		gust = 1.0
		arena_event.emit("neve")
	gust = maxf(0.0, gust - dt * 0.35)
	boost_next -= dt
	if boost_next <= 0.0:
		boost_next = randf_range(11.0, 17.0)
		boost = 1.0
		arena_event.emit("lanternas")
	boost = maxf(0.0, boost - dt * 0.7)
	for s in snow:
		var n: MeshInstance3D = s["n"]
		n.position.x += dt * (float(s["vx"]) + gust * 2.6 + sin(clock + float(s["ph"])) * 0.1)
		n.position.y += dt * float(s["vy"])
		if n.position.y < 0.05:
			n.position.y = 6.0
		if n.position.x > 11.0:
			n.position.x = -11.0
	for l in lanterns:
		var f := 1.0 + 0.1 * sin(clock * 8.0 + float(l["ph"])) + 0.05 * sin(clock * 21.0 + float(l["ph"]))
		(l["l"] as OmniLight3D).light_energy = 1.3 * f * (1.0 + 0.9 * boost)
		(l["f"] as MeshInstance3D).scale = Vector3.ONE * (0.9 + 0.2 * f + 0.5 * boost)
	for pf in puffs.duplicate():
		pf["t"] = float(pf["t"]) + dt
		var n: MeshInstance3D = pf["n"]
		n.scale = Vector3.ONE * (1.0 + float(pf["t"]) * 1.6)
		(n.material_override as StandardMaterial3D).albedo_color.a = 0.5 * (1.0 - float(pf["t"]) / 0.9)
		if float(pf["t"]) >= 0.9:
			n.queue_free()
			puffs.erase(pf)


func on_hit(x: float, heavy: bool) -> void:
	if puffs.size() < 10:   # neve levantada pelo golpe
		var pf := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.5, 0.3, 0.3)
		pf.mesh = bx
		pf.material_override = _unshaded(Color(0.95, 0.97, 1.0, 0.5))
		pf.position = Vector3(x, 0.15, 0.4)
		add_child(pf)
		puffs.append({"n": pf, "t": 0.0})
	if heavy:
		boost = maxf(boost, 0.5)
		gust = maxf(gust, 0.4)
