extends RefCounted
## Acabamento visual comum às arenas: poça de luz no piso (assenta os lutadores), feixes de luz no fundo e poeira em suspensão.
## Só apresentação. A quantidade de partículas segue a qualidade dos cenários (0 baixa, 1 média, 2 alta).

const SHAFT := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float strength = 0.25;
uniform float phase = 0.0;
void fragment() {
	float across = pow(max(0.0, 1.0 - abs(UV.x * 2.0 - 1.0)), 1.6);
	float along = pow(max(0.0, 1.0 - UV.y), 1.3) * smoothstep(0.0, 0.06, UV.y);
	float sway = 0.85 + 0.15 * sin(TIME * 0.5 + phase) + 0.08 * sin(TIME * 1.3 + phase * 2.0);
	ALBEDO = col.rgb * across * along * strength * sway;
	ALPHA = 1.0;
}
"""
const POOL := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float strength = 0.2;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(vec2(p.x, p.y * 1.5));
	float a = pow(max(0.0, 1.0 - r), 1.8);
	ALBEDO = col.rgb * a * strength * (0.92 + 0.08 * sin(TIME * 0.7));
	ALPHA = 1.0;
}
"""
const DUST := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float strength = 0.5;
void vertex() {
	float id = float(INSTANCE_ID);
	vec3 drift = vec3(sin(TIME * 0.21 + id * 1.7) * 0.7, mod(TIME * (0.06 + 0.05 * fract(id * 0.37)) + id * 0.31, 6.0) - 1.0, sin(TIME * 0.17 + id * 2.9) * 0.5);
	vec4 wp = MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	vec3 centre = wp.xyz + drift;
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	vec3 world = centre + (right * VERTEX.x + up * VERTEX.y) * length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	COLOR = vec4(1.0, 1.0, 1.0, smoothstep(-1.0, 0.5, drift.y) * (1.0 - smoothstep(3.6, 5.0, drift.y + 0.0)));
}
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float a = smoothstep(1.0, 0.0, d);
	ALBEDO = col.rgb * a * strength;
	ALPHA = 1.0;
}
"""


static func _lum(c: Color) -> float:
	return c.r * 0.3 + c.g * 0.59 + c.b * 0.11


static func _quad(parent: Node3D, code: String, size: Vector2, pos: Vector3, rot: Vector3, params: Dictionary) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	var sh := Shader.new()
	sh.code = code
	var sm := ShaderMaterial.new()
	sm.shader = sh
	for k in params:
		sm.set_shader_parameter(k, params[k])
	mi.material_override = sm
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## `full` = arenas antigas (sem módulo próprio): ganham também feixes de luz e poeira.
static func apply(stage: Node3D, th: Dictionary, quality: int, full: bool) -> void:
	var root := Node3D.new()
	root.name = "Polish"
	stage.add_child(root)
	var key: Color = th["key"]
	var sky_top: Color = th["sky"][0]
	var bright: float = clampf(maxf(_lum(th["sky"][2]), _lum(th["floor"]) * 1.2), 0.0, 1.0)
	var k: float = lerpf(1.0, 0.45, clampf((bright - 0.35) / 0.5, 0.0, 1.0))   # cenário claro: menos luz aditiva
	var warm := key.lerp(Color(1.0, 0.92, 0.75), 0.4)
	# poça de luz sob a luta
	_quad(root, POOL, Vector2(15.0, 7.0), Vector3(0.0, 0.03, 0.3), Vector3(-90, 0, 0), {"col": warm, "strength": 0.20 * k})
	if not full:
		return
	# feixes de luz inclinados no fundo
	var n := 4 if quality > 0 else 2
	for i in n:
		var x := -11.0 + float(i) * (22.0 / float(maxi(1, n - 1)))
		_quad(root, SHAFT, Vector2(3.2 + float(i % 2) * 1.2, 15.0), Vector3(x, 6.4, -5.6 - float(i % 2) * 0.8), Vector3(0, 0, -14.0 + float(i) * 3.0),
			{"col": warm.lerp(sky_top.lightened(0.4), 0.25), "strength": 0.20 * k, "phase": float(i) * 1.7})
	# poeira em suspensão (MultiMesh, animada na GPU)
	var count: int = [24, 48, 80][clampi(quality, 0, 2)]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var dq := QuadMesh.new()
	dq.size = Vector2(1.0, 1.0)
	mm.mesh = dq
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(th.get("name", "")))
	for i in count:
		var s := rng.randf_range(0.035, 0.085)
		var t := Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(rng.randf_range(-11.0, 11.0), rng.randf_range(0.2, 4.0), rng.randf_range(-3.5, 3.5)))
		mm.set_instance_transform(i, t)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var sh := Shader.new()
	sh.code = DUST
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("col", warm.lightened(0.2))
	sm.set_shader_parameter("strength", 0.55 * k)
	mmi.material_override = sm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)
