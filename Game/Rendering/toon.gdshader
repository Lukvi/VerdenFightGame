shader_type spatial;
render_mode cull_disabled;   // tecidos finos (capas/mantos) têm uma face só: sem isso o avesso some e só o contorno preto aparece
// Cel shading do projeto. Sombra em degrau duro com tom frio, luz de borda e brilho metálico em degrau.
uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 shadow_tint : source_color = vec4(0.52, 0.46, 0.70, 1.0);
uniform float cut = 0.12;          // limiar da sombra
uniform float softness = 0.03;
uniform vec4 rim_color : source_color = vec4(0.75, 0.85, 1.0, 1.0);
uniform float rim_strength = 0.35;
uniform float rim_power = 3.0;
uniform float metal = 0.0;         // 0 = tecido/pele, 1 = metal
uniform float emission_amount = 0.0;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_tex = false;
// Animação de rosto (só personagens com Face/rig.json; face_on = 0 deixa tudo igual a antes).
// O rosto é uma região limpa do atlas (vértices com COLOR.r = 1). As variantes de olho e boca ficam em faixas à direita da região.
uniform float face_on = 0.0;
uniform vec4 face_geo = vec4(1024.0, 1024.0, 0.0, 0.0);      // x tamanho da região, y deslocamento x das variantes, z/w faixa dos olhos (linhas)
uniform vec4 face_mband = vec4(0.0);                          // x/y faixa da boca (linhas)
uniform float face_origin_y = 2048.0;                         // linha do atlas onde a região de rosto começa
uniform vec4 face_eye = vec4(0.0);                            // x peso "meio fechado", y peso "fechado", z/w linha da faixa dessas variantes
uniform vec4 face_mouth = vec4(0.0);                          // pesos das bocas A, B, O
uniform vec4 face_moff = vec4(0.0);
uniform vec4 face_glow = vec4(0.0);                           // rgb cor do brilho dos olhos, a intensidade (0 = apagado)                           // linha da faixa das bocas A, B, O

// Ferimentos pintados na própria textura (presos à pele/roupa, acompanham o movimento). Preenchidos por WoundLayer.gd.
uniform float hit_flash = 0.0;       // clarão branco do impacto (0..1), só apresentação
uniform int wound_n = 0;
uniform vec4 wound_a[12];   // u, v (UV), tamanho em texels, ângulo
uniform vec4 wound_b[12];   // tipo (0 corte, 1 hematoma, 2 arranhões, 3 sujeira/ralado, 4 sangue), crescimento 0..1, semente, -

float wh(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float wn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(wh(i), wh(i + vec2(1.0, 0.0)), f.x), mix(wh(i + vec2(0.0, 1.0)), wh(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 wound_apply(vec3 tc, vec2 px) {
	for (int i = 0; i < 12; i++) {
		if (i >= wound_n) { break; }
		vec4 a = wound_a[i];
		vec4 b = wound_b[i];
		vec2 d = px - a.xy * vec2(textureSize(albedo_tex, 0));
		float g = b.y;
		float s = a.z * (0.4 + 0.6 * g);
		if (abs(d.x) > s * 1.7 || abs(d.y) > s * 1.7) { continue; }
		float ca = cos(a.w);
		float sa = sin(a.w);
		vec2 q = vec2(ca * d.x + sa * d.y, -sa * d.x + ca * d.y);
		float n = wn(q * 0.16 + b.z * 13.0);
		int k = int(b.x + 0.5);
		if (k == 1) {   // hematoma: mancha irregular roxa com borda amarelada, escurece a pele
			float r = length(q / vec2(s * 1.0, s * 0.72));
			float m = smoothstep(1.0, 0.2, r + (n - 0.5) * 0.55);
			vec3 bc = mix(vec3(0.70, 0.62, 0.30), vec3(0.36, 0.17, 0.38), smoothstep(0.95, 0.35, r));
			tc = mix(tc, tc * bc * 1.5, m * 0.78 * g);
		} else if (k == 0) {   // corte: fio escuro e úmido, afinando nas pontas, com borda inflamada
			float curve = sin(q.x / s * 2.4 + b.z * 6.0) * s * 0.10;
			float dist = abs(q.y - curve);
			float ax = abs(q.x) / s;
			float len = 1.0 - smoothstep(0.78, 1.0, ax);
			float w = mix(2.3, 0.7, ax);
			float core = (1.0 - smoothstep(w * 0.6, w, dist)) * len;
			float edge = (1.0 - smoothstep(w, w * 3.2, dist)) * len;
			tc = mix(tc, tc * vec3(0.82, 0.55, 0.55), edge * 0.7 * g);
			tc = mix(tc, vec3(0.34, 0.02, 0.04), core * g);
			tc = mix(tc, vec3(0.78, 0.10, 0.10), core * smoothstep(0.62, 0.8, n) * 0.6 * g);   // brilho úmido
		} else if (k == 2) {   // arranhões: três riscos paralelos, claros
			float acc = 0.0;
			for (int j = 0; j < 3; j++) {
				float fj = float(j) - 1.0;
				float line = 1.0 - smoothstep(0.55, 1.5, abs(q.y - fj * s * 0.2 - sin(q.x * 0.06 + fj) * 1.4));
				float len = 1.0 - smoothstep(0.55, 1.0, abs(q.x - fj * s * 0.15) / s);
				acc = max(acc, line * len);
			}
			tc = mix(tc, mix(tc, vec3(0.74, 0.26, 0.24), 0.85), acc * 0.85 * g);
		} else if (k == 3) {   // ralado/sujeira: borrão escuro
			float r = length(q / (s * 0.85));
			float m = smoothstep(1.0, 0.15, r + (n - 0.5) * 0.7);
			tc = mix(tc, tc * vec3(0.46, 0.40, 0.38), m * 0.65 * g);
		} else {   // respingos: poucas gotas, nunca uma nuvem
			float acc = 0.0;
			for (int j = 0; j < 6; j++) {
				float fj = float(j);
				vec2 c = (vec2(wh(vec2(fj, b.z)), wh(vec2(b.z, fj + 3.0))) - 0.5) * s * 1.5;
				float rr = 1.1 + wh(vec2(fj * 2.0, b.z + 1.0)) * 2.8;
				acc = max(acc, 1.0 - smoothstep(rr * 0.8, rr, length(q - c)));
			}
			tc = mix(tc, vec3(0.46, 0.03, 0.05), acc * 0.9 * g);
		}
	}
	return tc;
}

void fragment() {
	vec3 base = albedo.rgb;
	vec3 eyeglow = vec3(0.0);
	if (use_tex) {
		vec3 tc = texture(albedo_tex, UV).rgb;
		if (face_on > 0.5 && COLOR.r > 0.5) {
			vec2 asz = vec2(textureSize(albedo_tex, 0));
			vec2 px = UV * asz;
			vec2 gx = dFdx(UV);
			vec2 gy = dFdy(UV);
			float ly = px.y - face_origin_y;
			if (px.x < face_geo.x) {
				if (ly >= face_geo.z && ly < face_geo.w) {
					float r = ly - face_geo.z;
					if (face_eye.x > 0.002) { tc = mix(tc, textureGrad(albedo_tex, vec2(px.x + face_geo.y, face_origin_y + face_eye.z + r) / asz, gx, gy).rgb, face_eye.x); }
					if (face_eye.y > 0.002) { tc = mix(tc, textureGrad(albedo_tex, vec2(px.x + face_geo.y, face_origin_y + face_eye.w + r) / asz, gx, gy).rgb, face_eye.y); }
					if (face_glow.a > 0.002) {   // brilho só nos pixels coloridos (íris), some ao piscar
						float sat = max(max(tc.r, tc.g), tc.b) - min(min(tc.r, tc.g), tc.b);
						eyeglow = face_glow.rgb * face_glow.a * smoothstep(0.28, 0.55, sat) * (1.0 - face_eye.y);
					}
				}
				if (ly >= face_mband.x && ly < face_mband.y) {
					float r2 = ly - face_mband.x;
					if (face_mouth.x > 0.002) { tc = mix(tc, textureGrad(albedo_tex, vec2(px.x + face_geo.y, face_origin_y + face_moff.x + r2) / asz, gx, gy).rgb, face_mouth.x); }
					if (face_mouth.y > 0.002) { tc = mix(tc, textureGrad(albedo_tex, vec2(px.x + face_geo.y, face_origin_y + face_moff.y + r2) / asz, gx, gy).rgb, face_mouth.y); }
					if (face_mouth.z > 0.002) { tc = mix(tc, textureGrad(albedo_tex, vec2(px.x + face_geo.y, face_origin_y + face_moff.z + r2) / asz, gx, gy).rgb, face_mouth.z); }
				}
			}
		}
		if (wound_n > 0 && !(face_on > 0.5 && COLOR.r > 0.5)) {
			tc = wound_apply(tc, UV * vec2(textureSize(albedo_tex, 0)));   // nunca no remendo do rosto
		}
		base *= tc;
	}
	base = mix(base, vec3(1.0), hit_flash * 0.75);
	ALBEDO = base;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	EMISSION = rim_color.rgb * rim * rim_strength * base + base * emission_amount + eyeglow + vec3(hit_flash * 0.6);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(cut - softness, cut + softness, ndl * ATTENUATION);
	vec3 tone = mix(shadow_tint.rgb, vec3(1.0), lit);
	DIFFUSE_LIGHT += tone * LIGHT_COLOR / PI * ATTENUATION * 1.0;
	if (metal > 0.0) {
		vec3 h = normalize(LIGHT + VIEW);
		float s = smoothstep(0.90, 0.93, pow(max(dot(NORMAL, h), 0.0), 24.0));
		SPECULAR_LIGHT += s * metal * LIGHT_COLOR * ATTENUATION;
	}
}
