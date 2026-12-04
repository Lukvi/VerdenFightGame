shader_type canvas_item;
// Passe de tela do projeto (abaixo do HUD): grading, vignette, aberração cromática, grão e pulso de impacto.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float vignette = 0.28;
uniform float chroma = 0.0005;       // aberração em repouso (bordas)
uniform float grain = 0.020;
uniform float contrast = 1.06;
uniform float saturation = 1.08;
uniform vec3 shadow_tone : source_color = vec3(0.93, 0.95, 1.06);    // sombras frias
uniform vec3 light_tone : source_color = vec3(1.05, 1.00, 0.93);     // luzes quentes
uniform float tone_mix = 0.55;
uniform float punch = 0.0;           // 0..1: pulso de impacto (aberração forte + clarão)
uniform vec3 punch_color : source_color = vec3(1.0, 0.92, 0.80);
uniform float seed = 0.0;
// --- ultimates: quadro de impacto, onda de choque, linhas radiais, desfoque de zoom e grade de cena
uniform float impact = 0.0;          // 0..1: quadro de impacto (alto contraste preto/branco com a cor de acento)
uniform vec3 accent : source_color = vec3(1.0, 0.85, 0.5);
uniform vec2 shock_c = vec2(0.5, 0.5);
uniform float shock_t = -1.0;        // 0..1 progresso da onda (<0 desligada)
uniform float rays = 0.0;            // 0..1 linhas de velocidade radiais
uniform float zoomblur = 0.0;        // 0..1 desfoque radial
uniform float ult = 0.0;             // 0..1 grade de cena de ultimate (vignette forte + contraste)


float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	if (shock_t >= 0.0) {
		vec2 sd = (uv - shock_c) * vec2(1.78, 1.0);
		float sr = length(sd);
		float front = shock_t * 0.9;
		float band = exp(-pow((sr - front) * 18.0, 2.0)) * (1.0 - shock_t);
		uv += normalize(sd + vec2(1e-5)) * band * 0.035 * vec2(0.56, 1.0);
	}
	vec2 c = uv - 0.5;
	float r2 = dot(c, c);
	float ca = chroma * (0.35 + r2 * 4.0) + punch * 0.010 * (0.4 + r2 * 3.0);
	vec2 dir = normalize(c + vec2(1e-5));
	vec3 col;
	col.r = texture(screen_tex, uv + dir * ca).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - dir * ca).b;
	if (zoomblur > 0.0) {
		vec3 acc = col;
		for (int i = 1; i <= 6; i++) {
			acc += texture(screen_tex, uv - c * zoomblur * 0.035 * float(i)).rgb;
		}
		col = acc / 7.0;
	}
	// grading: contraste em torno do cinza médio, saturação, tom dividido
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = (col - 0.5) * contrast + 0.5;
	col = mix(vec3(l), col, saturation);
	vec3 tone = mix(shadow_tone, light_tone, smoothstep(0.15, 0.85, l));
	col *= mix(vec3(1.0), tone, tone_mix);
	// vignette suave
	float v = smoothstep(0.18, 0.78, r2 * 2.2);
	col *= 1.0 - v * vignette;
	// clarão de impacto, mais forte no centro
	col += punch_color * punch * 0.10 * (1.0 - clamp(r2 * 3.0, 0.0, 1.0));
	if (ult > 0.0) {
		col = (col - 0.5) * (1.0 + 0.22 * ult) + 0.5;
		col *= 1.0 - ult * 0.55 * smoothstep(0.10, 0.7, r2 * 2.0);
	}
	if (rays > 0.0) {
		float ang = atan(c.y, c.x);
		float rn = hash(vec2(floor(ang * 38.0), floor(seed * 0.5)));
		float line = smoothstep(0.78, 1.0, rn) * smoothstep(0.10, 0.45, sqrt(r2));
		col = mix(col, vec3(1.0), line * rays * 0.85);
	}
	if (impact > 0.0) {
		float lum = dot(col, vec3(0.299, 0.587, 0.114));
		float k = smoothstep(0.30, 0.55, lum);
		vec3 ink = mix(vec3(0.02, 0.01, 0.04), accent, k * 0.35);
		vec3 paper = mix(vec3(1.0), accent, 0.15);
		vec3 fr = mix(ink, paper, k);
		col = mix(col, fr, impact);
	}
	// grão de filme (mais visível nas sombras)
	float g = hash(uv * vec2(1280.0, 720.0) + seed) - 0.5;
	col += g * grain * (1.2 - l);
	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
