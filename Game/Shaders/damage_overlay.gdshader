shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
// Dano visual progressivo: manchas, arranhões e sujeira sobre o corpo, presos ao modelo (posição de repouso).
uniform float level : hint_range(0.0, 1.0) = 0.0;
varying vec3 lp;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	lp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = vn(lp.xy * 6.0 + lp.z * 4.0);
	float bruise = smoothstep(0.58, 0.78, n) * smoothstep(0.15, 0.5, level);
	float s = abs(sin((lp.x * 0.8 + lp.y * 1.3 + lp.z * 0.5) * 34.0));
	float scr = smoothstep(0.93, 1.0, s) * smoothstep(0.5, 0.85, vn(lp.xy * 4.0 + 7.0)) * smoothstep(0.3, 0.7, level);
	float dirt = (1.0 - smoothstep(0.0, 1.1, lp.y)) * level * 0.45;
	vec3 col = mix(vec3(0.16, 0.05, 0.08), vec3(0.45, 0.03, 0.05), scr);
	col = mix(col, vec3(0.10, 0.07, 0.05), dirt * 0.8);
	ALBEDO = col;
	ALPHA = clamp(bruise * 0.7 + scr * 0.9 + dirt * 1.2, 0.0, 0.85);
}
