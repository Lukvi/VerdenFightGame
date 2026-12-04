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

void fragment() {
	vec3 base = albedo.rgb;
	if (use_tex) { base *= texture(albedo_tex, UV).rgb; }
	ALBEDO = base;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	EMISSION = rim_color.rgb * rim * rim_strength * base + base * emission_amount;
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
