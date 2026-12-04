shader_type canvas_item;
// Pós-processo "Raio-X" das cenas de ultimate (Caesar/Razor/Penélope): luminância invertida, contornos de osso e varredura.
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 col_a : source_color = vec4(0.55, 0.85, 1.0, 1.0);
uniform vec4 col_b : source_color = vec4(0.02, 0.06, 0.16, 1.0);

float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

void fragment() {
	vec2 px = 1.5 / vec2(textureSize(scr, 0));
	vec3 c = texture(scr, SCREEN_UV).rgb;
	float l = lum(c);
	float tl = lum(texture(scr, SCREEN_UV + px * vec2(-1.0, -1.0)).rgb);
	float tr = lum(texture(scr, SCREEN_UV + px * vec2(1.0, -1.0)).rgb);
	float bl = lum(texture(scr, SCREEN_UV + px * vec2(-1.0, 1.0)).rgb);
	float br = lum(texture(scr, SCREEN_UV + px * vec2(1.0, 1.0)).rgb);
	float edge = clamp(length(vec2(tl + 2.0 * lum(texture(scr, SCREEN_UV + px * vec2(-1.0, 0.0)).rgb) + bl - tr - 2.0 * lum(texture(scr, SCREEN_UV + px * vec2(1.0, 0.0)).rgb) - br,
		tl + 2.0 * lum(texture(scr, SCREEN_UV + px * vec2(0.0, -1.0)).rgb) + tr - bl - 2.0 * lum(texture(scr, SCREEN_UV + px * vec2(0.0, 1.0)).rgb) - br)) * 1.6, 0.0, 1.0);
	float scan = 0.9 + 0.1 * sin(SCREEN_UV.y * 900.0);
	// fundo escuro com brilho suave pela luminância; ossos/contornos acendem na cor do raio-X
	vec3 x = mix(col_b.rgb, col_a.rgb * 0.38, pow(l, 1.4));
	x += col_a.rgb * edge * 1.25;
	x += col_a.rgb * smoothstep(0.7, 1.0, l) * 0.35;
	x *= scan;
	COLOR = vec4(mix(c, x, amount), 1.0);
}
