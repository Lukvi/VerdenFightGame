extends "res://Game/Arenas/ArenaKit.gd"
## Câmara de Arenito — grande salão de adobe do Zigurate de Flerin, onde o Alto Comando se reunia. Módulo próprio da arena.
## [C] de "Prelúdio e Agouro": salão de adobe com teto alto, pilares esculpidos em runas antigas e tapeçarias históricas.
## [A] arena nobre iluminada por tochas; mesa oval de reuniões ao fundo; vasos de cerâmica que tombam com golpes fortes;
## feixes de luz poeirenta de aberturas no alto; eventos "tochas" e "poeira" [A/O]. Tudo VISUAL: nada colide.
signal arena_event(name: String)   # "tochas", "poeira"

var stage: Node3D
var clock := 0.0
var torch_lights: Array = []   # {l: OmniLight3D, ph}
var flare := 0.0
var flare_next := 9.0
var dust := 0.0
var dust_next := 13.0
var rays: Array = []           # ShaderMaterial
var vases: Array = []          # {n, v, t}
var puffs: Array = []
var rune_mats: Array = []


func _init() -> void:
	intro_a = {"pos": Vector3(-7.5, 1.0, 11.0), "look": Vector3(1.0, 2.2, -5.0), "fov": 38.0}


func _do_beat() -> void:
	flare_next = 0.2


func _pillar(x: float, z: float, h: float, sd: int) -> void:
	var stone := _lit(Color(0.45, 0.32, 0.22), 0.95)
	_seg(Vector3(x, 0, z), Vector3(x, h, z), 0.55, 0.5, stone, null, 10)
	_box_lit(Vector3(x, 0.15, z), Vector3(1.4, 0.3, 1.4), stone, self)
	_box_lit(Vector3(x, h, z), Vector3(1.3, 0.35, 1.3), stone, self)
	var rm := _unshaded(Color(1.0, 0.72, 0.30, 0.9))
	rune_mats.append(rm)
	for i in 5:   # runas entalhadas no fuste, brilho âmbar fraco
		var q := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.22 + 0.06 * float((i + sd) % 3), 0.05, 0.02)
		q.mesh = bx
		q.material_override = rm
		q.position = Vector3(x + (0.0 if i % 2 == 0 else 0.12), 1.0 + 0.7 * float(i), z + 0.53)
		add_child(q)


func _torch(pos: Vector3) -> void:
	var iron := _lit(Color(0.10, 0.08, 0.07), 0.6)
	_seg(pos + Vector3(0, -0.5, 0), pos, 0.05, 0.07, iron, null, 6)
	var fl := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.11
	sp.height = 0.34
	fl.mesh = sp
	fl.material_override = _unshaded(Color(1.0, 0.62, 0.22))
	fl.position = pos + Vector3(0, 0.22, 0)
	add_child(fl)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.30)
	l.light_energy = 2.4
	l.omni_range = 9.0
	l.position = pos + Vector3(0, 0.25, 0.4)
	add_child(l)
	torch_lights.append({"l": l, "ph": rng.randf() * TAU, "f": fl})


func build(host: Node3D) -> void:
	stage = host
	rng.seed = 5151
	var wall_c := _lit(Color(0.40, 0.27, 0.18), 1.0)
	var floor_t := _noise_tex(41, 0.05, 256, 256)
	# piso de arenito polido
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 22)
	fl.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.52, 0.38, 0.27)
	fm.roughness = 0.5
	fm.normal_enabled = true
	fm.normal_texture = _normal_tex(43, 0.05, 0.4)
	fm.normal_scale = 0.3
	fm.uv1_scale = Vector3(6, 3, 1)
	fl.material_override = fm
	fl.position = Vector3(0, 0.002, -5.0)
	add_child(fl)
	var carpet := _lit(Color(0.45, 0.10, 0.12), 0.9)   # tapete central do Alto Comando
	_slab(Vector3(0, 0.012, -1.0), Vector3(15, 0.02, 3.2), carpet, self)
	_slab(Vector3(0, 0.014, -1.0), Vector3(15, 0.02, 0.12), _lit(Color(0.85, 0.65, 0.25), 0.6), self)
	# parede de adobe ao fundo, teto alto e três planos de profundidade (pilares de frente e de fundo)
	_slab(Vector3(0, 4.5, -11.0), Vector3(40, 10, 0.6), wall_c, self)
	_slab(Vector3(0, 9.6, -5.0), Vector3(40, 0.5, 14), _lit(Color(0.34, 0.22, 0.16), 1.0), self)
	for sx in [-1.0, 1.0]:
		_slab(Vector3(sx * 15.0, 4.5, -4.0), Vector3(0.6, 10, 14), wall_c, self)
	for i in 5:
		_pillar(-12.0 + 6.0 * float(i), -9.6, 8.6, i)
	for sx in [-1.0, 1.0]:
		_pillar(sx * 8.5, -4.2, 8.6, 10 + int(sx))
	# tapeçarias históricas
	var cols := [Color(0.40, 0.08, 0.10), Color(0.12, 0.18, 0.34), Color(0.50, 0.36, 0.14), Color(0.20, 0.26, 0.16)]
	for i in 4:
		var tp := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(2.2, 5.0)
		tp.mesh = qm
		tp.material_override = _lit(cols[i], 1.0)
		tp.position = Vector3(-9.0 + 6.0 * float(i), 4.2, -10.6)
		add_child(tp)
		_slab(Vector3(-9.0 + 6.0 * float(i), 6.8, -10.55), Vector3(2.5, 0.12, 0.12), _lit(Color(0.2, 0.15, 0.1), 0.7), self)
	# mesa oval de reuniões ao fundo
	var wood := _lit(Color(0.30, 0.18, 0.10), 0.5)
	var tb := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.4
	cyl.bottom_radius = 2.3
	cyl.height = 0.18
	tb.mesh = cyl
	tb.material_override = wood
	tb.scale = Vector3(1.0, 1.0, 0.45)
	tb.position = Vector3(0, 0.95, -6.4)
	add_child(tb)
	for sx in [-1.2, 1.2]:
		_seg(Vector3(sx, 0, -6.4), Vector3(sx, 0.95, -6.4), 0.18, 0.14, wood, null, 8)
	# vasos de cerâmica que tombam
	for vx in [-4.6, 3.9, 6.2]:
		var vs := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.28
		sp.height = 0.7
		vs.mesh = sp
		vs.material_override = _lit(Color(0.66, 0.32, 0.20), 0.7)
		vs.position = Vector3(vx, 0.35, -3.2)
		add_child(vs)
		vases.append({"n": vs, "x": vx, "t": -1.0})
	# tochas nos pilares
	for tx in [-9.0, -3.0, 3.0, 9.0]:
		_torch(Vector3(tx, 3.3, -9.2))
	# feixes de luz poeirenta de aberturas no alto
	for i in 3:
		var rm := _shader_quad(RAY_SHADER, Vector2(2.4, 9.0), Vector3(-6.0 + 6.0 * float(i), 5.0, -8.0 + float(i) * 0.4), {"tint": Color(1.0, 0.82, 0.55, 0.28), "phase": float(i)})
		rays.append(rm)
	# poeira em suspensão (MultiMesh; quantidade acompanha a qualidade)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var fq := QuadMesh.new()
	fq.size = Vector2(0.022, 0.022)
	mm.mesh = fq
	mm.instance_count = 200 if quality >= 2 else 80 if quality == 1 else 30
	for i in mm.instance_count:
		var tr := Transform3D(Basis(), Vector3(rng.randf_range(-12, 12), rng.randf_range(0.3, 7.0), rng.randf_range(-9, 3)))
		tr.basis = tr.basis.scaled(Vector3.ONE * rng.randf_range(0.6, 1.8))
		mm.set_instance_transform(i, tr)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _unshaded(Color(1.0, 0.86, 0.6, 0.55))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func post_build(key: DirectionalLight3D, fill: DirectionalLight3D, e: Environment) -> void:
	key.rotation_degrees = Vector3(-40, 20, 0)
	key.light_energy = 0.35
	key.light_color = Color(1.0, 0.80, 0.56)
	fill.rotation_degrees = Vector3(-20, -30, 0)
	fill.light_color = Color(0.80, 0.55, 0.40)
	fill.light_energy = 0.5
	e.ambient_light_energy = 0.32


func tick(dt: float, fill: DirectionalLight3D) -> void:
	clock += dt
	flare_next -= dt
	if flare_next <= 0.0:
		flare_next = randf_range(10.0, 16.0)
		flare = 1.0
		arena_event.emit("tochas")
	flare = maxf(0.0, flare - dt * 0.8)
	dust_next -= dt
	if dust_next <= 0.0:
		dust_next = randf_range(14.0, 22.0)
		dust = 1.0
		arena_event.emit("poeira")
	dust = maxf(0.0, dust - dt * 0.25)
	for t in torch_lights:
		var f := 1.0 + 0.12 * sin(clock * 9.0 + float(t["ph"])) + 0.06 * sin(clock * 23.0 + float(t["ph"]))
		(t["l"] as OmniLight3D).light_energy = 2.4 * f * (1.0 + 0.8 * flare)
		((t["f"] as MeshInstance3D)).scale = Vector3.ONE * (0.9 + 0.2 * f + 0.4 * flare)
	for rm in rays:
		(rm as ShaderMaterial).set_shader_parameter("tint", Color(1.0, 0.82, 0.55, 0.22 + 0.25 * dust))
	for rn in rune_mats:
		(rn as StandardMaterial3D).albedo_color.a = 0.55 + 0.35 * sin(clock * 0.9)
	for v in vases:   # vaso atingido rola e para
		if float(v["t"]) >= 0.0:
			v["t"] = float(v["t"]) + dt
			var n: MeshInstance3D = v["n"]
			var k := minf(float(v["t"]) / 0.7, 1.0)
			n.rotation.z = k * 1.4 * float(v["dir"])
			n.position = Vector3(float(v["x"]) + k * 0.8 * float(v["dir"]), 0.28 + 0.4 * sin(k * PI), -3.2)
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
		pf.material_override = _unshaded(Color(0.78, 0.62, 0.46, 0.4))
		pf.position = Vector3(x, 0.15, 0.4)
		add_child(pf)
		puffs.append({"n": pf, "t": 0.0})
	if heavy:
		flare = maxf(flare, 0.5)
		for v in vases:   # o vaso mais próximo tomba
			if float(v["t"]) < 0.0 and absf(float(v["x"]) - x) < 3.0:
				v["t"] = 0.0
				v["dir"] = 1.0 if x < float(v["x"]) else -1.0
				break
