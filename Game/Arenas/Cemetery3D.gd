extends Node3D
## Arena 3D provisória "cemitério sob a catedral" (CRIAÇÃO ORIGINAL; ambientação do GDD, sem detalhes canônicos).
## Construída por código com peças simples; a arte final entra na Etapa 5 sem mudar a cena de luta.

const SKY := """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec4 top : source_color = vec4(0.07, 0.05, 0.17, 1.0);
uniform vec4 mid : source_color = vec4(0.36, 0.20, 0.36, 1.0);
uniform vec4 low : source_color = vec4(0.78, 0.45, 0.42, 1.0);
void fragment() {
	float y = 1.0 - UV.y;
	vec3 c = mix(low.rgb, mid.rgb, smoothstep(0.0, 0.45, y));
	c = mix(c, top.rgb, smoothstep(0.40, 1.0, y));
	ALBEDO = c;
}
"""

const CemeteryDetail = preload("res://Game/Arenas/CemeteryDetail.gd")
const PostFx = preload("res://Game/Rendering/PostFx.gd")

var key_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var env: Environment


func _flat(c: Color, emit := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _box(pos: Vector3, size: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = _flat(c)
	mi.position = pos
	add_child(mi)
	return mi


func _pyramid(pos: Vector3, r: float, h: float, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.0
	cy.bottom_radius = r
	cy.height = h
	cy.radial_segments = 4
	mi.mesh = cy
	mi.material_override = _flat(c)
	mi.position = pos + Vector3(0, h * 0.5, 0)
	mi.rotation_degrees.y = 45
	add_child(mi)


func _disc(pos: Vector3, r: float, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = r
	cy.bottom_radius = r
	cy.height = 0.05
	cy.radial_segments = 40
	mi.mesh = cy
	mi.material_override = _flat(c)
	mi.position = pos
	mi.rotation_degrees.x = 90
	add_child(mi)


func build() -> void:
	# céu
	var sky := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(160, 70)
	sky.mesh = q
	var sh := Shader.new()
	sh.code = SKY
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sky.material_override = sm
	sky.position = Vector3(0, 22, -40)
	add_child(sky)
	_disc(Vector3(-9, 14, -38), 4.6, Color(0.95, 0.86, 0.78))
	_disc(Vector3(-9, 14, -38.1), 6.4, Color(0.62, 0.40, 0.50))
	# catedral ao fundo (3 camadas, mais escuras e nítidas à frente)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var layers := [[-30.0, Color(0.34, 0.20, 0.38), 1.0], [-20.0, Color(0.26, 0.15, 0.32), 0.8], [-12.0, Color(0.11, 0.07, 0.17), 0.6]]
	for L in layers:
		var z: float = L[0]
		var col: Color = L[1]
		var wh: float = 8.0 if L[2] == 1.0 else (5.0 if L[2] == 0.8 else 1.2)
		_box(Vector3(0, wh * 0.5, z), Vector3(70, wh, 1.0), col)
		var x := -32.0
		while x < 32.0:
			var h: float = rng.randf_range(7.0, 16.0) * float(L[2])
			var w: float = rng.randf_range(1.6, 3.0)
			_box(Vector3(x, h * 0.5, z), Vector3(w, h, 1.2), col)
			_pyramid(Vector3(x, h, z), w * 0.85, rng.randf_range(2.5, 5.0), col)
			if L[2] == 1.0 and rng.randf() < 0.7:
				_box(Vector3(x, h * 0.62, z + 0.7), Vector3(0.28, 0.7, 0.05), Color(1.0, 0.78, 0.36))
			x += w + rng.randf_range(1.0, 3.2)
	# chão
	var floor_c := _box(Vector3(0, -0.15, -0.5), Vector3(40, 0.3, 11), Color(0.20, 0.17, 0.24))
	floor_c.material_override = _lit(Color(0.30, 0.26, 0.34))
	CemeteryDetail.install(self, floor_c)
	for i in range(-18, 19):
		_box(Vector3(float(i) * 1.1, 0.004, 1.2), Vector3(0.03, 0.01, 4.8), Color(0.11, 0.09, 0.15))
	for zz in [-0.6, 0.8, 2.1, 3.2]:
		_box(Vector3(0, 0.004, zz), Vector3(40, 0.01, 0.03), Color(0.11, 0.09, 0.15))
	_box(Vector3(0, 0.08, -5.2), Vector3(40, 0.16, 0.6), Color(0.13, 0.10, 0.17))
	_box(Vector3(0, -0.15, -22.0), Vector3(90, 0.3, 32), Color(0.10, 0.07, 0.15))
	# cerca de ferro e lápides
	for i in range(-22, 23):
		var xf := float(i) * 0.9
		_box(Vector3(xf, 0.9, -5.6), Vector3(0.06, 1.8, 0.06), Color(0.07, 0.05, 0.10))
		_pyramid(Vector3(xf, 1.8, -5.6), 0.08, 0.22, Color(0.07, 0.05, 0.10))
	_box(Vector3(0, 1.5, -5.6), Vector3(40, 0.06, 0.06), Color(0.07, 0.05, 0.10))
	_box(Vector3(0, 0.45, -5.6), Vector3(40, 0.06, 0.06), Color(0.07, 0.05, 0.10))
	for i in 9:
		var gx: float = -12.0 + float(i) * 3.1 + rng.randf_range(-0.6, 0.6)
		var gz: float = rng.randf_range(-4.8, -3.0)
		var gh: float = rng.randf_range(0.8, 1.4)
		var gc := Color(0.15, 0.12, 0.20)
		if i % 3 == 1:
			_box(Vector3(gx, gh * 0.5, gz), Vector3(0.14, gh, 0.14), gc)
			_box(Vector3(gx, gh * 0.75, gz), Vector3(0.6, 0.14, 0.14), gc)
		else:
			_box(Vector3(gx, gh * 0.5, gz), Vector3(0.7, gh, 0.22), gc)
			var cy := MeshInstance3D.new()
			var cm_ := CylinderMesh.new()
			cm_.top_radius = 0.35
			cm_.bottom_radius = 0.35
			cm_.height = 0.22
			cy.mesh = cm_
			cy.material_override = _flat(gc)
			cy.position = Vector3(gx, gh, gz)
			cy.rotation_degrees.x = 90
			add_child(cy)
	# estátua de anjo (silhueta) à esquerda
	var sc := Color(0.10, 0.07, 0.15)
	_box(Vector3(-9.5, 0.8, -4.2), Vector3(1.8, 1.6, 1.4), sc)
	_box(Vector3(-9.5, 2.6, -4.2), Vector3(0.9, 2.2, 0.7), sc)
	_disc(Vector3(-9.5, 3.9, -4.2), 0.34, sc)
	for s in [-1.0, 1.0]:
		var w := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(2.2, 3.0, 0.1)
		w.mesh = pr
		w.material_override = _flat(sc)
		w.position = Vector3(-9.5 + s * 1.3, 3.2, -4.3)
		w.rotation_degrees.z = -s * 70.0
		add_child(w)
	# luzes
	key_light = DirectionalLight3D.new()
	var key := key_light
	key.light_color = Color(1.0, 0.84, 0.70)
	key.light_energy = 1.0
	key.rotation_degrees = Vector3(-32, 38, 0)
	add_child(key)
	fill_light = DirectionalLight3D.new()
	var fill := fill_light
	fill.light_color = Color(0.55, 0.62, 1.0)
	fill.light_energy = 0.45
	fill.rotation_degrees = Vector3(-12, -140, 0)
	add_child(fill)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.07, 0.05, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.52, 0.70)
	e.ambient_light_energy = 0.45
	we.environment = e
	env = e
	add_child(we)
	PostFx.install(self, e, key_light)


func _lit(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m
