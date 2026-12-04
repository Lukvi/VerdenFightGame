extends Node
## Acabamento visual do Cemitério da Catedral (somente apresentação, nada de gameplay):
## piso de lajes procedural (relevo, desgaste, rachaduras), halo da lua, rosácea/vitrais, bruma em camadas,
## lanternas com luz quente cintilante, brasas/poeira flutuando. Instalado por Cemetery3D.build().

const FLOOR := """
shader_type spatial;
varying vec3 wp;
uniform vec3 base : source_color = vec3(0.34, 0.29, 0.41);
uniform float slab = 1.1;
float h21(vec2 p){ p = fract(p * vec2(233.34, 851.73)); p += dot(p, p + 23.45); return fract(p.x * p.y); }
float vn(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1,0)), f.x), mix(h21(i + vec2(0,1)), h21(i + vec2(1,1)), f.x), f.y);
}
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec2 uv = wp.xz / slab + vec2(0.0, 0.5 * floor(wp.x / slab));
	vec2 id = floor(uv); vec2 f = fract(uv);
	float r = h21(id);
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float wear = vn(wp.xz * 3.1) * 0.55 + vn(wp.xz * 12.0) * 0.25;
	vec3 c = base * (0.82 + r * 0.34) * (0.82 + wear * 0.4);
	c *= mix(0.42, 1.0, smoothstep(0.0, 0.07, edge));                 // juntas escuras
	c += vec3(0.05, 0.04, 0.07) * smoothstep(0.07, 0.03, edge) * smoothstep(0.0, 0.02, edge); // chanfro claro
	float cr = smoothstep(0.02, 0.0, abs(vn(wp.xz * 2.4 + r * 9.0) - 0.5)) * step(0.72, r);
	c *= 1.0 - cr * 0.55;
	ALBEDO = c;
	ROUGHNESS = 0.5 + wear * 0.35;
	SPECULAR = 0.30;
}
"""

const GLOW := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(0.95, 0.72, 0.80);
uniform float power = 2.2;
uniform float gain = 0.9;
void fragment(){
	float d = length(UV - 0.5) * 2.0;
	float g = pow(clamp(1.0 - d, 0.0, 1.0), power);
	ALBEDO = tint * g * gain;
}
"""

const MIST := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform vec3 tint : source_color = vec3(0.50, 0.36, 0.58);
uniform float density = 0.34;
uniform float speed = 0.012;
float h21(vec2 p){ p = fract(p * vec2(233.34, 851.73)); p += dot(p, p + 23.45); return fract(p.x * p.y); }
float vn(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1,0)), f.x), mix(h21(i + vec2(0,1)), h21(i + vec2(1,1)), f.x), f.y);
}
void fragment(){
	vec2 p = vec2(UV.x * 7.0 + TIME * speed * 20.0, UV.y * 2.0);
	float n = vn(p) * 0.6 + vn(p * 2.3 + 7.0) * 0.4;
	float band = smoothstep(0.0, 0.5, UV.y) * (1.0 - smoothstep(0.5, 1.0, UV.y));
	float edge = smoothstep(0.0, 0.18, UV.x) * (1.0 - smoothstep(0.82, 1.0, UV.x));
	ALBEDO = tint;
	ALPHA = clamp(n * band * edge * density * 2.0, 0.0, 0.5);
}
"""

const MOTE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.72, 0.42);
void vertex(){
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment(){
	float d = length(UV - 0.5) * 2.0;
	float g = pow(clamp(1.0 - d, 0.0, 1.0), 1.6);
	ALBEDO = tint * g * COLOR.rgb * 1.4;
}
"""

const ROSE := """
shader_type spatial;
render_mode unshaded, cull_disabled;
float h1(float x){ return fract(sin(x * 91.3) * 437.5); }
void fragment(){
	vec2 c = UV - 0.5;
	float r = length(c) * 2.0;
	if (r > 1.0) discard;
	float a = atan(c.y, c.x);
	float spokes = 12.0;
	float sa = fract(a / 6.28318 * spokes);
	float seg = floor(a / 6.28318 * spokes);
	float ring = floor(r * 4.0);
	float lead = smoothstep(0.06, 0.0, min(sa, 1.0 - sa)) + smoothstep(0.05, 0.0, abs(fract(r * 4.0) - 0.0)) * 0.0;
	lead = max(lead, smoothstep(0.03, 0.0, min(fract(r * 4.0), 1.0 - fract(r * 4.0))));
	float k = h1(seg * 3.0 + ring * 7.0);
	vec3 glass = k < 0.33 ? vec3(0.78, 0.18, 0.28) : (k < 0.66 ? vec3(0.95, 0.66, 0.22) : vec3(0.45, 0.30, 0.80));
	glass *= 0.55 + 0.45 * (1.0 - r * 0.6);
	vec3 col = mix(glass, vec3(0.05, 0.03, 0.07), clamp(lead, 0.0, 1.0));
	col = mix(col, vec3(0.04, 0.025, 0.06), smoothstep(0.92, 1.0, r));
	ALBEDO = col;
}
"""

var arena: Node3D
var lamps: Array = []
var t := 0.0


static func install(host: Node3D, key_floor: MeshInstance3D) -> void:
	var d: Node = (load("res://Game/Arenas/CemeteryDetail.gd") as GDScript).new()
	d.name = "CemeteryDetail"
	d.arena = host
	host.add_child(d)
	d.build(key_floor)


func _mat(code: String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = code
	var m := ShaderMaterial.new()
	m.shader = s
	return m


func _quad(pos: Vector3, size: Vector2, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena.add_child(mi)
	return mi


func build(floor_mesh: MeshInstance3D) -> void:
	if floor_mesh != null:
		floor_mesh.material_override = _mat(FLOOR)
	# halo da lua (atrás do disco)
	_quad(Vector3(-9, 14, -38.3), Vector2(30, 30), _mat(GLOW))
	var g2 := _mat(GLOW)
	g2.set_shader_parameter("tint", Color(0.55, 0.30, 0.55))
	g2.set_shader_parameter("power", 1.2)
	g2.set_shader_parameter("gain", 0.45)
	_quad(Vector3(-9, 14, -38.4), Vector2(62, 46), g2)
	# rosácea e vitrais na camada principal
	_quad(Vector3(3.5, 7.6, -29.35), Vector2(4.2, 4.2), _mat(ROSE))
	for i in 3:
		var lx := -6.0 + i * 3.2 - 8.0
		_quad(Vector3(lx, 4.8, -29.35), Vector2(0.9, 3.2), _mat(ROSE).duplicate())
	# bruma em camadas (movendo-se devagar)
	for L in [[-9.0, 3.2, 0.30], [-3.5, 2.2, 0.22], [-18.0, 5.0, 0.42]]:
		var mm := _mat(MIST)
		mm.set_shader_parameter("density", float(L[2]))
		_quad(Vector3(0, float(L[1]) * 0.5 - 0.1, float(L[0])), Vector2(70, float(L[1])), mm)
	# lanternas
	var lamp_x := [-16.5, -8.0, 0.5, 9.0, 17.5]
	for x in lamp_x:
		_lamp(Vector3(float(x), 0.0, -5.2))
	# brasas/poeira
	_motes()


func _lamp(p: Vector3) -> void:
	var post := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.09, 2.3, 0.09)
	post.mesh = bm
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.06, 0.05, 0.09)
	post.material_override = iron
	post.position = p + Vector3(0, 1.15, 0)
	arena.add_child(post)
	var cage := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(0.28, 0.34, 0.28)
	cage.mesh = cb
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_color = Color(1.0, 0.82, 0.45)
	cage.material_override = em
	cage.position = p + Vector3(0, 2.45, 0)
	cage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena.add_child(cage)
	var cap := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.42, 0.22, 0.42)
	cap.mesh = pm
	cap.material_override = iron
	cap.position = p + Vector3(0, 2.74, 0)
	arena.add_child(cap)
	var gm := _mat(GLOW)
	gm.set_shader_parameter("tint", Color(1.0, 0.66, 0.30))
	gm.set_shader_parameter("power", 1.8)
	gm.set_shader_parameter("gain", 0.75)
	var glow := _quad(p + Vector3(0, 2.45, 0.2), Vector2(2.2, 2.2), gm)
	var ol := OmniLight3D.new()
	ol.light_color = Color(1.0, 0.68, 0.36)
	ol.light_energy = 0.55
	ol.omni_range = 7.5
	ol.omni_attenuation = 1.6
	ol.shadow_enabled = false
	ol.position = p + Vector3(0, 2.4, 1.0)
	arena.add_child(ol)
	lamps.append({"light": ol, "glow": glow, "ph": randf() * 6.28, "base": 0.55})


func _motes() -> void:
	var gp := GPUParticles3D.new()
	gp.amount = 70
	gp.lifetime = 9.0
	gp.preprocess = 9.0
	gp.visibility_aabb = AABB(Vector3(-26, -1, -9), Vector3(52, 9, 14))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 1.2, 5)
	pm.direction = Vector3(0.25, 1, 0)
	pm.spread = 40.0
	pm.initial_velocity_min = 0.08
	pm.initial_velocity_max = 0.30
	pm.gravity = Vector3(0.05, 0.06, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	pm.color = Color(1, 0.8, 0.55, 1)
	gp.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	q.material = _mat(MOTE)
	gp.draw_pass_1 = q
	gp.position = Vector3(0, 0.6, -1.0)
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena.add_child(gp)


func _process(d: float) -> void:
	t += d
	for L in lamps:
		var f := 0.80 + 0.12 * sin(t * 7.3 + L["ph"]) + 0.08 * sin(t * 13.1 + L["ph"] * 2.0)
		(L["light"] as OmniLight3D).light_energy = float(L["base"]) * f
		var gm := (L["glow"] as MeshInstance3D).material_override as ShaderMaterial
		gm.set_shader_parameter("gain", 0.75 * f)
