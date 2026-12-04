shader_type spatial;
// Flipbook/sprite de VFX: grade cols x rows, mistura entre quadros, rotação no plano da tela, espelhamento, billboard.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec2 grid = vec2(1.0, 1.0);
uniform float frame = 0.0;
uniform float frames = 1.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float energy = 1.0;
uniform float alpha_mul = 1.0;
uniform float rot = 0.0;
uniform float flip_x = 1.0;
uniform float additive = 1.0;
uniform float hdr = 1.0;           // >1 em energia aditiva: passa do limiar do bloom (Forward+)
uniform float soft = 0.35;
uniform vec2 depth_map = vec2(1.0, 0.0);   // (escala, deslocamento) do z de profundidade: Forward+ (1,0), Compatibility (2,-1)         // suavização na interseção com a geometria (partícula "soft")
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec2 v_uv;

vec2 cell_uv(vec2 uv, float f) {
	float i = clamp(floor(f), 0.0, frames - 1.0);
	float col = mod(i, grid.x);
	float row = floor(i / grid.x);
	return (vec2(col, row) + uv) / grid;
}

void vertex() {
	vec2 p = VERTEX.xy;
	float c = cos(rot);
	float s = sin(rot);
	p = vec2(p.x * c - p.y * s, p.x * s + p.y * c);
	vec4 wp = MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	float sc = length(MODEL_MATRIX[0].xyz);
	// billboard: a quad sempre de frente para a câmera
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX = vec3(p * sc, 0.0);
	v_uv = vec2(flip_x > 0.0 ? UV.x : 1.0 - UV.x, UV.y);
}

void fragment() {
	float f0 = floor(frame);
	float k = fract(frame);
	vec4 a = texture(tex, cell_uv(v_uv, f0));
	vec4 b = texture(tex, cell_uv(v_uv, min(f0 + 1.0, frames - 1.0)));
	vec4 t = mix(a, b, k);
	vec3 col = t.rgb * tint.rgb * energy;
	float al = t.a * tint.a * alpha_mul;
	// aditivo: premultiplica pelo alfa e usa luminância (brilho sem borda escura)
	// soft particles: some perto do chão/corpos em vez de cortar em linha dura
	float dz = texture(depth_tex, SCREEN_UV).r;
	vec4 ndc = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, dz * depth_map.x + depth_map.y, 1.0);
	float scene_z = -(ndc.xyz / ndc.w).z;
	float fade = clamp((scene_z - (-VERTEX.z)) / max(soft, 0.001), 0.0, 1.0);
	al *= mix(1.0, fade, step(0.0001, soft));
	col *= mix(1.0, hdr, additive);
	ALBEDO = mix(col, col * al, additive);
	ALPHA = mix(al, clamp(max(max(col.r, col.g), col.b) * al * 1.6, 0.0, 1.0), additive);
}
