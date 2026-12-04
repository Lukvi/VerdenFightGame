shader_type spatial;
// Contorno por "casco invertido": funciona com malhas deformadas por esqueleto.
render_mode cull_front, unshaded;
uniform vec4 line_color : source_color = vec4(0.05, 0.03, 0.06, 1.0);
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_tex = false;
uniform float tex_tint = 0.30;     // contorno = cor local da textura escurecida (traço colorido, sem manchas pretas)
uniform float width = 0.010;
uniform float ref_dist = 7.0;      // distância da câmera em que a largura é a nominal
void vertex() {
	// largura adaptativa: longe afina menos, perto (closes/cinemáticas) não engrossa demais
	float d = max(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z, 0.5);
	float k = clamp(pow(d / ref_dist, 0.6), 0.55, 1.6);
	VERTEX += NORMAL * width * k;
}
void fragment() {
	ALBEDO = use_tex ? texture(tex, UV).rgb * tex_tint + vec3(0.012, 0.008, 0.016) : line_color.rgb;
}
