shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// Passe de autoria do rig de rosto. mode 0/1/2 = posição X/Y/Z no espaço do osso Head (16 bits em R,G; B=1 marca geometria);
// mode 3 = cor da textura sem iluminação (bytes crus: sem hint de cor, o renderer não converte).
uniform int mode = 0;
uniform mat4 to_local;
uniform sampler2D tex : filter_linear_mipmap, repeat_enable;
void fragment() {
	if (mode == 3) {
		ALBEDO = texture(tex, UV).rgb;
	} else {
		vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 l = (to_local * vec4(w, 1.0)).xyz;
		float v = (mode == 0 ? l.x : (mode == 1 ? l.y : l.z)) + 0.5;
		float q = floor(clamp(v, 0.0, 1.0) * 65535.0 + 0.5);
		float hi = floor(q / 256.0);
		float lo = q - hi * 256.0;
		ALBEDO = vec3(hi / 255.0, lo / 255.0, 1.0);
	}
}
