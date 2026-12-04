extends "res://Game/Arenas/ArenaKit.gd"
## Rodi — Canais ao Alvorecer. Módulo próprio da arena.
## [A] ADAPTAÇÃO VISUAL de "Prelúdio e Agouro" (cena da chegada a Rodi): "uma cidade construída sobre canais, suas ruas líquidas
## refletindo fachadas coloridas e janelas antigas ainda adormecidas" [C]; "lamparinas penduradas em varais de ferro" [C];
## "gôndolas balançavam suavemente nos cais, encostadas em estacas de madeira" [C]; céu "começava a tingir-se de um azul mais
## claro, prometendo o alvorecer" [C]; "uma pequena taverna ainda mantinha as luzes acesas", com um velho de cachimbo na entrada
## [C]; "pontezinha de madeira" com tábuas úmidas [C]; silêncio respeitoso, cidade cansada da noite [C]. Os encapuzados de túnica
## escura que "perambulam pela vila, pelas margens" sem olhar ninguém [C] aparecem só como silhuetas distantes, nunca perto da luta.
## Posição das peças, cores exatas das fachadas, o cais de pedra onde se luta, barris, reflexos e os eventos são composição minha
## [A/O]. A localização da cidade (deserto ao fundo) NÃO é mostrada: o livro dá só a trilha pelas dunas [P].
## Só variante de alvorecer. Tudo aqui é VISUAL: nada colide nem altera a simulação.
signal arena_event(name: String)   # "alvorecer", "brisa", "encapuzados", "taverna": gancho para áudio ambiente

const WATER_SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec4 low : source_color;
uniform vec4 top : source_color;
uniform float hit_x = 0.0;
uniform float hit_age = 9.0;
uniform float dawn = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float zf = clamp((-wp.z - 3.3) / 6.2, 0.0, 1.0);
	vec3 base = mix(low.rgb, top.rgb, zf);
	base = mix(base, base * vec3(1.35, 1.05, 0.95) + vec3(0.05, 0.02, 0.0), dawn * 0.6);
	float r = sin(wp.x * 2.6 + TIME * 0.8 + sin(wp.z * 2.0) * 1.5) * 0.5 + 0.5;
	r *= sin(wp.z * 6.5 - TIME * 0.55 + wp.x * 0.7) * 0.5 + 0.5;
	base += vec3(0.05, 0.06, 0.08) * r * (0.35 + 0.65 * zf);
	float lip = smoothstep(0.0, 0.5, (-wp.z - 3.3));
	base *= 0.55 + 0.45 * lip;
	float d = length(vec2(wp.x - hit_x, (wp.z + 3.8) * 1.5));
	float ring = exp(-pow((d - hit_age * 4.5) * 3.2, 2.0)) * exp(-hit_age * 1.3);
	base += vec3(0.38, 0.44, 0.5) * ring * step(hit_age, 1.6);
	ALBEDO = base;
}
"""
const PLASTER_SHADER := """
shader_type spatial;
uniform sampler2D noise_tex : repeat_enable;
uniform vec4 tint : source_color;
uniform float lit_amt = 0.0;
uniform float dawn = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise_tex, wp.xy * 0.18 + wp.zz * 0.05).r;
	float stain = smoothstep(0.35, 0.8, texture(noise_tex, wp.xy * vec2(0.5, 0.12)).r);
	vec3 c = tint.rgb * (0.78 + 0.34 * n);
	c *= 1.0 - 0.28 * stain * smoothstep(3.5, 0.0, wp.y);   // umidade escorrendo perto da água
	c *= mix(vec3(0.50, 0.54, 0.74), vec3(1.0, 0.90, 0.80), dawn);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	EMISSION = tint.rgb * lit_amt * 0.12;
}
"""

var key: DirectionalLight3D
var env_ref: Environment
var key_base := 0.55
var water_mat: ShaderMaterial
var sun_mat: ShaderMaterial
var stars: MultiMeshInstance3D
var star_mat: ShaderMaterial
var clock := 0.0
var dawn := 0.0              # 0 noite azul -> 1 alvorecer claro
var dawn_dir := 0.0          # +1 subindo, -1 voltando, 0 parado
var next_dawn := 12.0
var lamps: Array = []        # {n: Node3D pendulum, ph, glow: ShaderMaterial, base}
var swing := 0.0             # intensidade extra (brisa/golpes)
var next_breeze := 9.0
var boats: Array = []        # {n, x, ph, bump}
var hooded: Array = []       # {n, x, dir}
var hood_t := -1.0
var next_hood := 15.0
var tav_light: OmniLight3D
var tav_glow: ShaderMaterial
var door_t := -1.0
var next_door := 8.0
var smoke: Array = []        # {n, t}
var smoke_acc := 0.0
var puffs: Array = []
var chips := 0
var win_glows: Array = []
var plasters: Array = []

func build(host: Node3D) -> void:
	rng.seed = 7777
	var noise := _noise_tex(61, 0.03, 256, 256)
	# ---------------- cais de pedra onde se luta (cobbles) com borda; água do canal ao fundo
	var cob := _brick_textures(4, 7, Color(0.42, 0.40, 0.42), 11)
	var m_cob := _stone_mat(cob, Vector3(0.22, 0.22, 0.22), 0.8, 0.25)
	var qd := MeshInstance3D.new()
	var qpm := PlaneMesh.new()
	qpm.size = Vector2(46, 6.6)
	qd.mesh = qpm
	qd.material_override = m_cob
	qd.position = Vector3(0, 0.003, 0.0)
	add_child(qd)
	var m_lip := _stone_mat(cob, Vector3(0.3, 0.3, 0.3), 0.75)
	_slab(Vector3(0, 0.05, -3.35), Vector3(48, 0.14, 0.45), m_lip)           # borda do cais
	# argolas de atracação
	var m_iron := _lit(Color(0.10, 0.10, 0.12), 0.5)
	m_iron.metallic = 0.6
	for rx in [-5.4, -1.0, 3.0, 5.6]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.07
		tm.outer_radius = 0.11
		ring.mesh = tm
		ring.material_override = m_iron
		ring.position = Vector3(float(rx), 0.1, -3.12)
		ring.rotation_degrees = Vector3(90, 0, 0)
		add_child(ring)
	# água
	water_mat = ShaderMaterial.new()
	var wsh := Shader.new()
	wsh.code = WATER_SHADER
	water_mat.shader = wsh
	water_mat.set_shader_parameter("low", Color(0.03, 0.06, 0.12))
	water_mat.set_shader_parameter("top", Color(0.20, 0.32, 0.50))
	var wp := MeshInstance3D.new()
	var wpm := PlaneMesh.new()
	wpm.size = Vector2(80, 6.4)
	wp.mesh = wpm
	wp.material_override = water_mat
	wp.position = Vector3(0, 0.008, -6.55)
	wp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wp)
	# muro da margem oposta, com argolas e degraus
	var m_wall := _stone_mat(_brick_textures(5, 4, Color(0.30, 0.30, 0.33), 17), Vector3(0.3, 0.3, 0.3), 0.85, 0.2)
	_slab(Vector3(0, 0.35, -9.8), Vector3(80, 0.8, 0.7), m_wall)
	_slab(Vector3(0, 0.78, -9.8), Vector3(80, 0.14, 0.95), m_lip)
	# ---------------- fachadas coloridas atrás do canal
	var plaster := Shader.new()
	plaster.code = PLASTER_SHADER
	var pal := [Color(0.82, 0.60, 0.36), Color(0.78, 0.40, 0.42), Color(0.34, 0.58, 0.60), Color(0.70, 0.70, 0.52), Color(0.50, 0.46, 0.66), Color(0.86, 0.52, 0.36), Color(0.46, 0.58, 0.62), Color(0.74, 0.62, 0.50)]
	var roof_m := _lit(Color(0.30, 0.15, 0.13), 0.9)
	var win_dark := _lit(Color(0.05, 0.05, 0.08), 0.4)
	var shut_cols := [Color(0.18, 0.30, 0.28), Color(0.40, 0.16, 0.14), Color(0.16, 0.20, 0.34)]
	var bx := -26.0
	var bi := 0
	while bx < 27.0:
		var bw := rng.randf_range(3.2, 4.6)
		var bh := rng.randf_range(5.2, 8.4)
		var bz := -11.8 - float(bi % 2) * 0.5
		var tavern := bx + bw * 0.5 > 1.6 and bx - bw * 0.5 < 4.8 and tavern_x < -90.0
		if tavern:
			tavern_x = 3.4
			bw = 5.2
			bx = tavern_x
			bh = 4.6
		var pm := ShaderMaterial.new()
		pm.shader = plaster
		pm.set_shader_parameter("noise_tex", noise)
		pm.set_shader_parameter("tint", pal[(bi * 3 + 1) % pal.size()])
		plasters.append(pm)
		var body := _box_lit(Vector3(bx, bh * 0.5 + 0.6, bz), Vector3(bw, bh, 3.4), pm, self)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# telhado de duas águas
		var rr := _box_lit(Vector3(bx - bw * 0.25, bh + 1.25, bz), Vector3(bw * 0.62, 0.22, 3.9), roof_m, self)
		rr.rotation.z = deg_to_rad(18)
		var rl := _box_lit(Vector3(bx + bw * 0.25, bh + 1.25, bz), Vector3(bw * 0.62, 0.22, 3.9), roof_m, self)
		rl.rotation.z = deg_to_rad(-18)
		# chaminé
		if bi % 3 == 0:
			_box_lit(Vector3(bx + bw * 0.28, bh + 2.0, bz + 0.2), Vector3(0.5, 1.1, 0.5), _lit(Color(0.34, 0.22, 0.20), 0.9), self)
		# janelas: a maioria dorme (escuras), algumas acesas
		var cols := maxi(2, int(bw / 1.3))
		var rows := maxi(2, int(bh / 2.3))
		for r in rows:
			for c in cols:
				var wx := bx - bw * 0.5 + (float(c) + 0.5) * bw / float(cols)
				var wy := 2.3 + float(r) * 2.2
				if wy > bh + 0.4:
					continue
				var lit := rng.randf() < 0.14 or (tavern and r == 0)
				var wm: Material = win_dark
				if lit:
					wm = _unshaded(Color(1.0, 0.72, 0.38))
				_box_lit(Vector3(wx, wy, bz + 1.72), Vector3(0.6, 0.9, 0.06), wm, self)
				var sc: Color = shut_cols[(bi + c + r) % 3]
				_box_lit(Vector3(wx - 0.42, wy, bz + 1.74), Vector3(0.22, 0.95, 0.05), _lit(sc, 0.9), self)
				_box_lit(Vector3(wx + 0.42, wy, bz + 1.74), Vector3(0.22, 0.95, 0.05), _lit(sc, 0.9), self)
				if lit:
					var g := _shader_quad(GLOW_SHADER, Vector2(1.8, 1.8), Vector3(wx, wy, bz + 1.9), {"tint": Color(1.0, 0.65, 0.3, 0.35), "power": 1.6})
					win_glows.append(g)
					# reflexo alongado na água
					_shader_quad(GLOW_SHADER, Vector2(0.5, 3.0), Vector3(wx, 0.02, -6.9), {"tint": Color(1.0, 0.65, 0.3, 0.25), "power": 1.3})
					shade_mesh().rotation_degrees = Vector3(-90, 0, 0)
		bx += bw + rng.randf_range(0.05, 0.35)
		bi += 1
	# ---------------- taverna iluminada [C] com porta, placa, o velho de cachimbo e fumaça
	var tz := -9.95
	var door := _box_lit(Vector3(tavern_x - 0.9, 1.9, tz + 0.4), Vector3(1.1, 1.7, 0.1), _lit(Color(0.30, 0.17, 0.10), 0.8), self)
	door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tav_glow = _shader_quad(GLOW_SHADER, Vector2(3.2, 3.4), Vector3(tavern_x - 0.9, 1.7, tz + 0.7), {"tint": Color(1.0, 0.62, 0.28, 0.5), "power": 1.3})
	_shader_quad(GLOW_SHADER, Vector2(0.9, 4.0), Vector3(tavern_x - 0.9, 0.02, -7.2), {"tint": Color(1.0, 0.6, 0.28, 0.35), "power": 1.2})
	shade_mesh().rotation_degrees = Vector3(-90, 0, 0)
	_box_lit(Vector3(tavern_x + 1.4, 2.9, tz + 0.5), Vector3(0.9, 0.5, 0.06), _lit(Color(0.34, 0.20, 0.12), 0.8), self)   # placa
	_seg(Vector3(tavern_x + 1.0, 3.5, tz + 0.5), Vector3(tavern_x + 1.0, 2.7, tz + 0.5), 0.03, 0.03, m_iron, self, 5)
	tav_light = OmniLight3D.new()
	tav_light.light_color = Color(1.0, 0.62, 0.30)
	tav_light.light_energy = 1.1
	tav_light.omni_range = 9.0
	tav_light.position = Vector3(tavern_x - 0.9, 2.0, -7.0)
	add_child(tav_light)
	var old := Node3D.new()                         # silhueta do velho encostado na entrada
	old.position = Vector3(tavern_x - 2.0, 1.28, tz + 0.55)
	add_child(old)
	var m_cl := _lit(Color(0.10, 0.08, 0.09), 0.9)
	var body_o := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.27
	cap.height = 1.4
	body_o.mesh = cap
	body_o.material_override = m_cl
	body_o.position = Vector3(0, 0.75, 0)
	body_o.rotation_degrees = Vector3(0, 0, 8)
	old.add_child(body_o)
	var hd := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.19
	sph.height = 0.38
	hd.mesh = sph
	hd.material_override = m_cl
	hd.position = Vector3(0.1, 1.5, 0.0)
	old.add_child(hd)
	_seg(Vector3(0.22, 1.52, 0.1), Vector3(0.5, 1.46, 0.12), 0.02, 0.03, _lit(Color(0.25, 0.14, 0.08), 0.7), old, 5)   # cachimbo
	var ember := _shader_quad(GLOW_SHADER, Vector2(0.18, 0.18), Vector3(0, 0, 0), {"tint": Color(1.0, 0.45, 0.15, 0.9), "power": 1.0})
	shade_mesh().position = old.position + Vector3(0.5, 1.46, 0.13)
	# ---------------- pontezinha de madeira [C] ligando o cais à taverna
	var m_wood := _lit(Color(0.36, 0.22, 0.14), 0.85)
	m_wood.albedo_texture = noise
	m_wood.uv1_scale = Vector3(2.0, 2.0, 1.0)
	var bxb := 1.9
	for i in 14:
		var zz := -3.4 - float(i) * 0.46
		var yy := 0.2 + sin(float(i) / 13.0 * PI) * 0.55
		_box_lit(Vector3(bxb, yy, zz), Vector3(1.5, 0.07, 0.4), m_wood, self)
	for sx in [-0.75, 0.75]:
		for i in 7:
			var zz2 := -3.4 - float(i) * 0.92
			var yy2 := 0.2 + sin(float(i) * 2.0 / 13.0 * PI) * 0.55
			_seg(Vector3(bxb + sx, yy2, zz2), Vector3(bxb + sx, yy2 + 0.85, zz2), 0.04, 0.04, m_wood, self, 5)
		_seg(Vector3(bxb + sx, 0.95, -3.4), Vector3(bxb + sx, 1.2, -6.5), 0.035, 0.035, m_wood, self, 5)
		_seg(Vector3(bxb + sx, 1.2, -6.5), Vector3(bxb + sx, 0.95, -9.7), 0.035, 0.035, m_wood, self, 5)
	# ---------------- gôndolas em estacas [C]
	var m_hull := _lit(Color(0.16, 0.09, 0.10), 0.45)
	var m_trim := _lit(Color(0.55, 0.40, 0.18), 0.5)
	m_trim.metallic = 0.4
	for bd in [{"x": -4.3, "z": -4.6, "r": 4.0}, {"x": 0.2, "z": -5.3, "r": -3.0}, {"x": 5.2, "z": -4.4, "r": 6.0}]:
		var boat := Node3D.new()
		boat.position = Vector3(float(bd["x"]), 0.02, float(bd["z"]))
		boat.rotation_degrees.y = float(bd["r"])
		add_child(boat)
		var hull := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radial_segments = 14
		hs.rings = 6
		hull.mesh = hs
		hull.scale = Vector3(1.9, 0.7, 0.5)
		hull.material_override = m_hull
		hull.position = Vector3(0, 0.0, 0)
		boat.add_child(hull)
		for sx in [-1.0, 1.0]:     # proa e popa curvas
			var pr := MeshInstance3D.new()
			var pc := CylinderMesh.new()
			pc.top_radius = 0.025
			pc.bottom_radius = 0.06
			pc.height = 0.9
			pr.mesh = pc
			pr.material_override = m_trim
			pr.position = Vector3(sx * 1.78, 0.45, 0)
			pr.rotation_degrees = Vector3(0, 0, -sx * 28.0)
			boat.add_child(pr)
		_box_lit(Vector3(0, 0.33, 0), Vector3(1.5, 0.05, 0.55), m_trim, boat)
		# banco / remo apoiado
		_seg(Vector3(-0.2, 0.2, 0.2), Vector3(1.6, 1.4, 0.35), 0.03, 0.03, m_wood, boat, 5)
		# estaca e corda
		var st := _seg(Vector3(float(bd["x"]) - 1.6, -0.1, float(bd["z"]) + 0.3), Vector3(float(bd["x"]) - 1.6, 0.9, float(bd["z"]) + 0.3), 0.07, 0.06, m_wood, self, 6)
		boats.append({"n": boat, "x": float(bd["x"]), "ph": rng.randf() * 6.0, "bump": 0.0, "ry": float(bd["r"])})
	# ---------------- varais de ferro com lamparinas [C] atravessando o canal
	var m_glass := _unshaded(Color(1.0, 0.74, 0.40))
	var pole_xs := [-8.0, -2.4, 3.8, 9.0]
	for px in pole_xs:
		_seg(Vector3(float(px), 1.3, -9.4), Vector3(float(px), 6.0, -9.4), 0.06, 0.05, m_iron, self, 5)
	for k in 3:
		var xa: float = pole_xs[k]
		var xb: float = pole_xs[k + 1]
		var seg_n := 12
		var pv := Vector3(xa, 5.8, -9.4)
		for s in range(1, seg_n + 1):
			var u := float(s) / float(seg_n)
			var pt := Vector3(lerpf(xa, xb, u), 5.8 - sin(u * PI) * 0.7, -9.4 + sin(u * PI) * 3.4 * (1.0 if k % 2 == 0 else -0.0))
			_seg(pv, pt, 0.012, 0.012, m_iron, self, 4)
			pv = pt
		var nl := 4 if quality > 0 else 2
		for l in nl:
			var u2 := (float(l) + 0.7) / (float(nl) + 0.4)
			var lp := Node3D.new()
			lp.position = Vector3(lerpf(xa, xb, u2), 5.8 - sin(u2 * PI) * 0.7, -9.4 + sin(u2 * PI) * 3.4 * (1.0 if k % 2 == 0 else 0.0))
			add_child(lp)
			_seg(Vector3(0, 0, 0), Vector3(0, -0.28, 0), 0.008, 0.008, m_iron, lp, 3)
			_box_lit(Vector3(0, -0.45, 0), Vector3(0.18, 0.26, 0.18), m_glass, lp)
			_box_lit(Vector3(0, -0.29, 0), Vector3(0.22, 0.04, 0.22), m_iron, lp)
			var gm := _shader_quad(GLOW_SHADER, Vector2(1.5, 1.5), Vector3(0, 0, 0), {"tint": Color(1.0, 0.68, 0.34, 0.5), "power": 1.5})
			var gq := shade_mesh()
			remove_child(gq)
			lp.add_child(gq)
			gq.position = Vector3(0, -0.45, 0.05)
			lamps.append({"n": lp, "ph": rng.randf() * 6.0, "mat": gm, "base": 0.5, "x": lp.position.x})
			# reflexo na água
			_shader_quad(GLOW_SHADER, Vector2(0.4, 2.4), Vector3(lp.position.x, 0.03, -6.4), {"tint": Color(1.0, 0.65, 0.3, 0.22), "power": 1.3})
			shade_mesh().rotation_degrees = Vector3(-90, 0, 0)
	# ---------------- postes de ferro no cais e barris
	for lx in [-5.2, 5.0]:
		_seg(Vector3(lx, 0.0, -2.7), Vector3(lx, 2.4, -2.7), 0.06, 0.04, m_iron, self, 5)
		_box_lit(Vector3(lx, 2.55, -2.7), Vector3(0.24, 0.32, 0.24), m_glass, self)
		_shader_quad(GLOW_SHADER, Vector2(2.2, 2.2), Vector3(lx, 2.55, -2.6), {"tint": Color(1.0, 0.68, 0.34, 0.45), "power": 1.5})
		var ol := OmniLight3D.new()
		ol.light_color = Color(1.0, 0.7, 0.4)
		ol.light_energy = 0.9
		ol.omni_range = 7.0
		ol.position = Vector3(lx, 2.4, -2.2)
		add_child(ol)
	var m_barrel := _lit(Color(0.30, 0.18, 0.11), 0.85)
	for br in [Vector3(-5.8, 0.35, -2.2), Vector3(-5.2, 0.35, -2.5), Vector3(5.9, 0.35, -2.4)]:
		var b := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.32
		cy.bottom_radius = 0.3
		cy.height = 0.7
		cy.radial_segments = 10
		b.mesh = cy
		b.material_override = m_barrel
		b.position = br
		add_child(b)
		for hy in [-0.2, 0.2]:
			var hoop := MeshInstance3D.new()
			var tm2 := TorusMesh.new()
			tm2.inner_radius = 0.3
			tm2.outer_radius = 0.34
			hoop.mesh = tm2
			hoop.material_override = m_iron
			hoop.position = br + Vector3(0, hy, 0)
			add_child(hoop)
	# ---------------- céu de alvorecer: sol baixo atrás dos telhados e estrelas que somem
	sun_mat = _shader_quad(GLOW_SHADER, Vector2(60, 30), Vector3(-6.0, 6.0, -55.0), {"tint": Color(1.0, 0.62, 0.42, 0.12), "power": 2.0})
	_shader_quad(GLOW_SHADER, Vector2(14, 14), Vector3(-6.0, 7.0, -54.5), {"tint": Color(1.0, 0.82, 0.62, 0.35), "power": 1.0})
	var sm := MultiMesh.new()
	sm.transform_format = MultiMesh.TRANSFORM_3D
	var ns := 90 if quality > 0 else 40
	var sq := QuadMesh.new()
	sq.size = Vector2(0.18, 0.18)
	sm.mesh = sq
	sm.instance_count = ns
	for i in ns:
		sm.set_instance_transform(i, Transform3D(Basis(), Vector3(rng.randf_range(-40.0, 40.0), rng.randf_range(14.0, 34.0), -50.0)))
	star_mat = ShaderMaterial.new()
	var ssh := Shader.new()
	ssh.code = "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, fog_disabled;\nuniform float vis = 1.0;\nvoid fragment() {\n\tfloat d = clamp(1.0 - length(UV - vec2(0.5)) * 2.0, 0.0, 1.0);\n\tALBEDO = vec3(0.85, 0.90, 1.0);\n\tALPHA = pow(d, 1.6) * vis * (0.5 + 0.5 * sin(TIME * 2.0 + FRAGCOORD.x * 0.37));\n}\n"
	star_mat.shader = ssh
	stars = MultiMeshInstance3D.new()
	stars.multimesh = sm
	stars.material_override = star_mat
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stars.custom_aabb = AABB(Vector3(-60, 0, -60), Vector3(120, 60, 20))
	add_child(stars)
	# ---------------- encapuzados distantes [C] (silhuetas paradas que cruzam a margem; só aparecem em evento)
	for hx in [-14.0, 11.0, 16.0]:
		var h := Node3D.new()
		h.position = Vector3(hx, 0.85, -9.6)
		h.visible = false
		add_child(h)
		var m_h := _lit(Color(0.03, 0.03, 0.05), 1.0)
		var hb := MeshInstance3D.new()
		var cc := CylinderMesh.new()
		cc.top_radius = 0.12
		cc.bottom_radius = 0.34
		cc.height = 1.6
		cc.radial_segments = 8
		hb.mesh = cc
		hb.material_override = m_h
		hb.position = Vector3(0, 0.8, 0)
		h.add_child(hb)
		var hh := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.17
		cone.height = 0.4
		cone.radial_segments = 8
		hh.mesh = cone
		hh.material_override = m_h
		hh.position = Vector3(0, 1.8, 0)
		h.add_child(hh)
		hooded.append({"n": h, "x": hx, "dir": 1.0 if hx < 0.0 else -1.0})
	_apply_dawn()


var tavern_x := -99.0
func shade_mesh_pos(p: Vector3) -> void:
	shade_mesh().position = p


func post_build(k: DirectionalLight3D, fill: DirectionalLight3D, e: Environment) -> void:
	key = k
	env_ref = e
	k.rotation_degrees = Vector3(-24, 28, 0)
	fill.rotation_degrees = Vector3(-22, -150, 0)
	fill.light_color = Color(0.55, 0.62, 0.95)
	fill.light_energy = 0.5
	e.ambient_light_energy = 0.42
	_apply_dawn()


func _apply_dawn() -> void:
	if key != null:
		key.light_color = Color(0.55, 0.65, 0.95).lerp(Color(1.0, 0.72, 0.52), dawn)
		key.light_energy = lerpf(0.32, 1.0, dawn)
	if env_ref != null:
		env_ref.ambient_light_energy = lerpf(0.42, 0.9, dawn)
	if sun_mat != null:
		sun_mat.set_shader_parameter("tint", Color(1.0, 0.62, 0.42, lerpf(0.10, 0.45, dawn)))
	if star_mat != null:
		star_mat.set_shader_parameter("vis", 1.0 - dawn)
	if water_mat != null:
		water_mat.set_shader_parameter("dawn", dawn)
	for pmx in plasters:
		(pmx as ShaderMaterial).set_shader_parameter("dawn", dawn)
	for lm in lamps:
		(lm["mat"] as ShaderMaterial).set_shader_parameter("tint", Color(1.0, 0.68, 0.34, lerpf(0.5, 0.22, dawn)))


# ---------------------------------------------------------------- vida da cena e eventos
## Intro: câmera parte baixa, olhando o canal, a taverna e os varais; o céu começa a clarear no plano de apresentação.
func _init() -> void:
	intro_a = {"pos": Vector3(-5.5, 0.8, 11.5), "look": Vector3(2.0, 3.0, -9.0), "fov": 38.0}
func _do_beat() -> void:
	next_dawn = 0.0
	next_breeze = 1.5


func tick(dt: float, fill: DirectionalLight3D) -> void:
	clock += dt
	# lamparinas balançam; brisa e golpes aumentam o balanço
	swing = maxf(0.0, swing - dt * 0.35)
	for lm in lamps:
		var n: Node3D = lm["n"]
		n.rotation.z = sin(clock * 1.5 + float(lm["ph"])) * (0.04 + 0.28 * swing)
		n.rotation.x = cos(clock * 1.2 + float(lm["ph"])) * (0.02 + 0.12 * swing)
	# gôndolas boiam e giram suavemente
	for bt in boats:
		var n2: Node3D = bt["n"]
		bt["bump"] = float(bt["bump"]) * (1.0 - minf(dt * 1.6, 1.0))
		var amp := 0.015 + 0.06 * float(bt["bump"]) + 0.03 * swing
		n2.position.y = 0.02 + sin(clock * 1.3 + float(bt["ph"])) * amp
		n2.rotation.z = sin(clock * 1.1 + float(bt["ph"]) * 1.7) * (0.02 + 0.1 * float(bt["bump"]) + 0.04 * swing)
		n2.rotation.y = deg_to_rad(float(bt["ry"])) + sin(clock * 0.4 + float(bt["ph"])) * 0.03
	# 1) alvorecer: o céu clareia por um tempo e volta ao azul
	next_dawn -= dt
	if next_dawn <= 0.0 and dawn_dir == 0.0:
		dawn_dir = 1.0
		next_dawn = rng.randf_range(34.0, 48.0)
		arena_event.emit("alvorecer")
	if dawn_dir != 0.0:
		dawn = clampf(dawn + dawn_dir * dt / 7.0, 0.0, 1.0)
		_apply_dawn()
		if dawn >= 1.0 and dawn_dir > 0.0:
			dawn_dir = 0.0
			next_dawn = maxf(next_dawn, 0.0)
			dawn_hold = 6.0
		if dawn <= 0.0 and dawn_dir < 0.0:
			dawn_dir = 0.0
	if dawn_hold > 0.0:
		dawn_hold -= dt
		if dawn_hold <= 0.0:
			dawn_dir = -1.0
	# 2) brisa pelos varais
	next_breeze -= dt
	if next_breeze <= 0.0:
		next_breeze = rng.randf_range(16.0, 26.0)
		swing = 1.0
		arena_event.emit("brisa")
	# 3) encapuzados cruzam devagar a margem distante [C]
	next_hood -= dt
	if next_hood <= 0.0 and hood_t < 0.0:
		hood_t = 0.0
		next_hood = rng.randf_range(30.0, 45.0)
		arena_event.emit("encapuzados")
		for hd in hooded:
			(hd["n"] as Node3D).visible = true
	if hood_t >= 0.0:
		hood_t += dt
		for hd in hooded:
			var hn: Node3D = hd["n"]
			hn.position.x += float(hd["dir"]) * 0.45 * dt
			hn.position.y = 0.85 + sin(hood_t * 1.6 + float(hd["x"])) * 0.02
		if hood_t > 14.0:
			hood_t = -1.0
			for hd in hooded:
				(hd["n"] as Node3D).visible = false
				hd["n"].position.x = float(hd["x"])
	# 4) a porta da taverna range: a luz invade o cais por instantes; fumaça do cachimbo sobe sempre
	next_door -= dt
	if next_door <= 0.0 and door_t < 0.0:
		door_t = 0.0
		next_door = rng.randf_range(20.0, 32.0)
		arena_event.emit("taverna")
	var spill := 0.0
	if door_t >= 0.0:
		door_t += dt
		spill = sin(clampf(door_t / 3.5, 0.0, 1.0) * PI)
		if door_t > 3.5:
			door_t = -1.0
	tav_light.light_energy = (1.1 + 1.3 * spill) * (0.92 + 0.08 * sin(clock * 9.0))
	tav_glow.set_shader_parameter("tint", Color(1.0, 0.62, 0.28, 0.5 + 0.3 * spill))
	smoke_acc += dt
	if smoke_acc > 0.55 and smoke.size() < 14:
		smoke_acc = 0.0
		var sp := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.22, 0.22)
		sp.mesh = q
		var gm := ShaderMaterial.new()
		var gs := Shader.new()
		gs.code = GLOW_SHADER
		gm.shader = gs
		gm.set_shader_parameter("tint", Color(0.8, 0.82, 0.9, 0.22))
		gm.set_shader_parameter("power", 1.0)
		sp.material_override = gm
		sp.position = Vector3(tavern_x - 1.5, 2.8, -9.4)
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sp)
		smoke.append({"n": sp, "t": 0.0})
	for s in smoke.duplicate():
		s["t"] = float(s["t"]) + dt
		var sn: MeshInstance3D = s["n"]
		sn.position += Vector3(0.12 + 0.1 * swing, 0.35, 0.0) * dt
		sn.scale = Vector3.ONE * (1.0 + float(s["t"]) * 0.9)
		if float(s["t"]) > 4.0:
			smoke.erase(s)
			sn.queue_free()
	# poeira dos golpes
	for pf in puffs.duplicate():
		pf["t"] = float(pf["t"]) + dt
		var pn: MeshInstance3D = pf["n"]
		pn.position.y += 0.5 * dt
		pn.scale = Vector3.ONE * (1.0 + float(pf["t"]) * 2.2)
		(pn.material_override as StandardMaterial3D).albedo_color.a = 0.3 * (1.0 - float(pf["t"]) / 0.6)
		if float(pf["t"]) >= 0.6:
			puffs.erase(pf)
			pn.queue_free()
	hit_age_w += dt
	water_mat.set_shader_parameter("hit_age", hit_age_w)


var dawn_hold := 0.0
var hit_age_w := 9.0


func on_hit(x: float, heavy: bool) -> void:
	hit_age_w = 0.0                           # anel na água do canal na altura do golpe
	water_mat.set_shader_parameter("hit_x", x)
	if puffs.size() < 8:
		var pf := MeshInstance3D.new()
		var bx := BoxMesh.new()
		bx.size = Vector3(0.4, 0.2, 0.3)
		pf.mesh = bx
		pf.material_override = _unshaded(Color(0.78, 0.76, 0.78, 0.3))
		pf.position = Vector3(x, 0.1, 0.4)
		pf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pf)
		puffs.append({"n": pf, "t": 0.0})
	if heavy:
		swing = minf(swing + 0.6, 1.0)        # as lamparinas balançam com o impacto
		for bt in boats:                      # gôndolas próximas balançam
			var d := absf(float(bt["x"]) - x)
			if d < 4.5:
				bt["bump"] = maxf(float(bt["bump"]), 1.0 - d / 4.5)
		if chips < 8:                         # lascas nas pedras do cais
			chips += 1
			var c := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			var s := 0.25 + rng.randf() * 0.3
			pm.size = Vector2(s, s * 0.7)
			c.mesh = pm
			c.material_override = _lit(Color(0.12, 0.12, 0.14, 0.8), 0.6)
			c.position = Vector3(x + rng.randf_range(-0.5, 0.5), 0.012, 0.3 + rng.randf_range(-0.9, 0.9))
			c.rotation.y = rng.randf() * TAU
			add_child(c)
