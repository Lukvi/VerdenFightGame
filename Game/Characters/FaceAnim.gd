extends Node
## Animação de rosto por troca de região da textura (os modelos não têm blendshapes nem ossos de rosto).
## Dados: Assets/Characters/<id>/Face/rig.json (gerado por Tools/Audit/face_paint.py). Sem rig: não faz nada.
## Estados: piscar automático, olhar pesado ("glare", meio fechado), boca por fala (vogais -> A/B/O) e abertura manual.
const TOON_PARAMS := ["face_on", "face_geo", "face_mband", "face_origin_y", "face_eye", "face_mouth", "face_moff", "face_glow"]
var mats: Array = []
var ok := false
var rig := {}
var t := 0.0
var blink_t := -1.0          # >= 0: piscando (0..BLINK_LEN)
var next_blink := 2.0
var auto_blink := true
## Brilho dos olhos (poder canônico: Marie brilho sinistro, Penélope olhos esverdeados brilhando); liga junto com o olhar pesado.
const GLOW := {"marie": Color(1.0, 0.18, 0.22), "penelope": Color(0.5, 1.0, 0.7)}
## Olhos sem gráfico no atlas (Razor: chapéu/sombra): dois pontos de luz presos ao osso Head (posição local x,y,z; raio).
const EYES3D := {"razor": {"c": Color(1.0, 0.12, 0.1), "l": Vector3(-0.0165, 0.077, 0.122), "sep": 0.034, "r": 0.013}}
var eye_spr: Array = []
var glow_color := Color(0, 0, 0)
var glow_cur := 0.0
var glare := 0.0             # alvo 0..1 (olhar pesado)
var glare_cur := 0.0
var closed_cur := 0.0
var talk: Array = []         # [{t0, t1, m: 0 fechada | 1 A | 2 B | 3 O}]
var talk_t := -1.0
var talking := false
var manual := false           # true: quem usa chama tick() (testes)
var mouth_cur := Vector3.ZERO   # pesos A, B, O
var mouth_hold := -1         # força um formato (-1 = nenhum)
var rng := RandomNumberGenerator.new()
const BLINK_LEN := 0.16

func setup(cm: Node, id: String) -> bool:
	glow_color = GLOW.get(id, Color(0, 0, 0, 0))
	_make_eyes3d(cm, id)
	var path := "res://Assets/Characters/%s/Face/rig.json" % id
	var af := ProjectSettings.globalize_path(path)
	var txt := ""
	if FileAccess.file_exists(af):
		txt = FileAccess.get_file_as_string(af)
	elif ResourceLoader.exists(path):
		txt = FileAccess.get_file_as_string(path)
	if txt == "":
		return false
	var j = JSON.parse_string(txt)
	if not (j is Dictionary):
		return false
	rig = j
	mats.clear()
	for mi in cm.model.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("Outline_") or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m = mi.get_surface_override_material(s)
			if m == null:
				m = mi.mesh.surface_get_material(s)
			if m is ShaderMaterial and not mats.has(m):
				mats.append(m)
	if mats.is_empty():
		return false
	var eb: Array = rig["eye_band"]; var mb: Array = rig["mouth_band"]
	var es: Dictionary = rig["eye_states"]; var ms: Dictionary = rig["mouth_states"]
	for m in mats:
		(m as ShaderMaterial).set_shader_parameter("face_on", 1.0)
		(m as ShaderMaterial).set_shader_parameter("face_geo", Vector4(float(rig["chart"]), float(rig["variant_x"]), float(eb[0]), float(eb[1])))
		(m as ShaderMaterial).set_shader_parameter("face_mband", Vector4(float(mb[0]), float(mb[1]), 0, 0))
		(m as ShaderMaterial).set_shader_parameter("face_origin_y", float(rig["chart_origin"][1]))
		(m as ShaderMaterial).set_shader_parameter("face_moff", Vector4(float(ms["A"]), float(ms["B"]), float(ms["O"]), 0))
	rng.seed = hash(id)
	next_blink = rng.randf_range(1.5, 3.5)
	ok = true
	return true

func _make_eyes3d(cm: Node, id: String) -> void:
	eye_spr.clear()
	if not EYES3D.has(id) or cm.skeleton == null:
		return
	var sk: Skeleton3D = cm.skeleton
	if sk.find_bone("Head") < 0:
		return
	var d: Dictionary = EYES3D[id]
	var att := BoneAttachment3D.new()
	att.bone_name = "Head"
	sk.add_child(att)
	var c: Color = d["c"]
	for sx in [-1.0, 1.0]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE * float(d["r"]) * 2.0
		q.mesh = qm
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.albedo_color = Color(c.r, c.g, c.b, 0.0)
		mt.albedo_texture = _dot()
		q.material_override = mt
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l: Vector3 = d["l"]
		q.position = l + Vector3(float(d["sep"]) * 0.5 * sx, 0, 0)
		q.visible = false
		att.add_child(q)
		eye_spr.append(q)

static func _dot() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5)
	t.width = 64; t.height = 64
	return t

## Fala: gera o movimento da boca a partir do texto (vogais abrem, labiais fecham) durante `dur` segundos.
func speak(text: String, dur: float, delay := 0.0) -> void:
	talk.clear()
	var syl: Array = []
	for c in text.to_lower():
		match c:
			"a", "á", "à", "ã", "â": syl.append(2)
			"e", "é", "ê", "i", "í": syl.append(1)
			"o", "ó", "ô", "õ", "u", "ú": syl.append(3)
			"b", "m", "p": syl.append(0)
			" ", ",", ".", "?", "!": syl.append(0)
	if syl.is_empty():
		return
	var step := dur / float(syl.size())
	for i in syl.size():
		talk.append({"t0": i * step, "t1": (i + 1) * step, "m": syl[i]})
	talk_t = -delay
	talking = true

func stop_speaking() -> void:
	talk.clear(); talk_t = -1.0; talking = false

## Força um formato de boca (1 A, 2 B, 3 O, 0 fechada, -1 solta). Útil para gritos/dor.
func hold_mouth(m: int) -> void:
	mouth_hold = m

func _process(delta: float) -> void:
	if not manual:
		tick(delta)

func blink() -> void:
	if blink_t < 0.0:
		blink_t = 0.0

func tick(dt: float) -> void:
	if not ok:
		return
	t += dt
	if auto_blink and blink_t < 0.0:
		next_blink -= dt
		if next_blink <= 0.0:
			blink_t = 0.0
			next_blink = rng.randf_range(2.2, 5.0)
	var closed_t := 0.0
	if blink_t >= 0.0:
		blink_t += dt
		var k := blink_t / BLINK_LEN
		closed_t = sin(clampf(k, 0.0, 1.0) * PI)
		if blink_t >= BLINK_LEN:
			blink_t = -1.0
	glare_cur = lerpf(glare_cur, glare, minf(1.0, dt * 10.0))
	closed_cur = maxf(closed_t, 0.0)
	# olho: glare mistura "meio fechado"; piscada sobe para "fechado" (e esconde o meio fechado)
	var half_w := glare_cur * (1.0 - closed_cur)
	var eye := Vector4(half_w, closed_cur, float(rig["eye_states"]["half"]), float(rig["eye_states"]["closed"]))
	# boca
	var want := Vector3.ZERO
	var m := mouth_hold
	if talking:
		talk_t += dt
		m = 0
		for s in talk:
			if talk_t >= float(s["t0"]) and talk_t < float(s["t1"]):
				m = int(s["m"])
				break
		if talk_t > float((talk[talk.size() - 1] as Dictionary)["t1"]):
			stop_speaking(); m = mouth_hold
	if m == 1: want = Vector3(1, 0, 0)
	elif m == 2: want = Vector3(0, 1, 0)
	elif m == 3: want = Vector3(0, 0, 1)
	mouth_cur = mouth_cur.lerp(want, minf(1.0, dt * 22.0))
	glow_cur = lerpf(glow_cur, glare if glow_color.a > 0.0 else 0.0, minf(1.0, dt * 6.0))
	for q in eye_spr:
		var mt := (q as MeshInstance3D).material_override as StandardMaterial3D
		var a := glare_cur * (1.0 - closed_cur)
		(q as MeshInstance3D).visible = a > 0.02
		mt.albedo_color.a = a * 1.2
	var gv := Vector4(glow_color.r, glow_color.g, glow_color.b, glow_cur * 1.6)
	for mt in mats:
		(mt as ShaderMaterial).set_shader_parameter("face_glow", gv)
		(mt as ShaderMaterial).set_shader_parameter("face_eye", eye)
		(mt as ShaderMaterial).set_shader_parameter("face_mouth", Vector4(mouth_cur.x, mouth_cur.y, mouth_cur.z, 0))
