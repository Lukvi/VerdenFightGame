extends Node3D
## Apresentação 3D de um lutador: lê o estado da simulação (FighterLogic) e escolhe clipe/pose.
## Não decide nada de combate. Trocar o modelo = trocar o GLB (Documentation/Contrato-Modelo.md).
const FaceAnim = preload("res://Game/Characters/FaceAnim.gd")
const CharacterModel = preload("res://Game/Characters/CharacterModel.gd")
const AnimLibrary = preload("res://Game/Characters/AnimLibrary.gd")
const PresentationMap = preload("res://Game/Combat/PresentationMap.gd")
const FighterLogic = preload("res://Game/Combat/FighterLogic.gd")
const Cinematics = preload("res://Game/Combat/Cinematics.gd")
const KinemIQ = preload("res://Game/Characters/KinemIQ.gd")
const IntroSeq = preload("res://Game/Characters/IntroSeq.gd")
const WoundLayer = preload("res://Game/VFX/WoundLayer.gd")
const FormRig = preload("res://Game/Combat/FormRig.gd")

var cm
var face            ## FaceAnim (só personagens com Face/rig.json)
var _speak_key := ""
var wounds
var squash := 0.0   ## achata/estica no impacto (apresentação); decai sozinho
var form_nodes: Dictionary = {}   # forma -> Node3D (corpos rígidos: Pantera/Ave); animação procedural
var form_active := 0
var form_phase := 0.0
var form_rigs: Dictionary = {}   # forma -> FormRig (esqueleto das formas animais)
var form_yaw: Dictionary = {}
const ToonMaterialFactory = preload("res://Game/Rendering/ToonMaterialFactory.gd")
# orientação de cada modelo rígido (yaw para olhar +x quando facing=+1) e deslocamento
const CharacterTextures = preload("res://Game/Rendering/CharacterTextures.gd")
const Cinematics5 = preload("res://Game/Combat/Cinematics5.gd")
const FORM_YAW := {1: PI, 2: -0.25}
var style := "sword"
var t := 0.0
var clip := ""
var last_pose: Dictionary = {}
var blend_from: Dictionary = {}
var blend_n := 99
var ko_frames := 0
var shadow: MeshInstance3D
var cid := ""
var kin_last: Dictionary = {}
var kin_from: Dictionary = {}
var kin_n := 99
var elapsed := 0.0
var prev_state := -1
var gait := 0.0
var just_landed := false
var cine_pose: Dictionary = {}
var prev_name := ""
var aux := ""
# reação da vítima numa ultimate (só apresentação): recuo, inclinação, tremor e clarão de dano
var react := 0.0
var react_dir := 1
var react_amp := 0.0
var flash := 0.0
var _mats: Array = []
var _react_dirty := false


func setup(id: String, data: Dictionary) -> bool:
	style = data.get("style", "sword")
	cid = id
	cm = CharacterModel.new()
	add_child(cm)
	var ok: bool = cm.load_model("res://Assets/Characters/%s/Model/%s.glb" % [id, id])
	if ok:
		face = FaceAnim.new()
		add_child(face)
		if not face.setup(cm, id):
			face.queue_free()
			face = null
	if data.has("forms"):
		for k in data["forms"]:
			var nm := "pantera" if int(k) == 1 else "ave"
			var rigged := true
			var node = CharacterModel.load_scene("res://Assets/Characters/%s/Forms/%s_rig.glb" % [id, nm])
			if node == null:
				rigged = false
				node = CharacterModel.load_scene("res://Assets/Characters/%s/Forms/%s.glb" % [id, nm])
			if node != null:
				if rigged:
					var rg := FormRig.new(node)
					if rg.ok:
						form_rigs[int(k)] = rg
					else:
						rigged = false
				form_yaw[int(k)] = 0.0 if rigged else float(FORM_YAW.get(int(k), 0.0))
				ToonMaterialFactory.apply(node)
				CharacterTextures.apply(node, id + "_" + nm, "res://Assets/Characters/%s/Forms/%s_albedo" % [id, nm])
				var holder := Node3D.new()
				holder.add_child(node)
				holder.visible = false
				add_child(holder)
				form_nodes[int(k)] = holder
	wounds = WoundLayer.new()
	add_child(wounds)
	wounds.setup(cm)
	shadow = MeshInstance3D.new()   # (sombra circular antiga removida: a sombra real vem da luz principal)
	shadow.visible = false
	add_child(shadow)
	return ok


## Reação a golpe de ultimate. amp = distância de recuo (m).
func hit_react(dir: int, amp: float) -> void:
	react = 1.0
	react_dir = dir
	react_amp = amp
	flash = 1.0
	_react_dirty = true


func _flash_mats(v: float, col := Color(1, 0.93, 0.8)) -> void:
	if _mats.is_empty():
		for mi in _all_meshes(cm):
			if String(mi.name).begins_with("Outline_"):
				continue
			for si in mi.get_surface_override_material_count():
				var m = mi.get_surface_override_material(si)
				if m is ShaderMaterial and (m as ShaderMaterial).shader != null and (m as ShaderMaterial).shader.code.contains("emission_amount"):
					var b0 = m.get_shader_parameter("emission_amount")
					_mats.append([m, float(b0) if b0 != null else 0.0])
	for e in _mats:
		(e[0] as ShaderMaterial).set_shader_parameter("emission_amount", maxf(float(e[1]), v))


func _all_meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out += _all_meshes(c)
	return out


func _react_step(paused: bool) -> void:
	if paused:
		return
	react = maxf(0.0, react - 1.0 / 34.0)
	flash = maxf(0.0, flash - 1.0 / 9.0)
	_flash_mats(flash * 1.1)
	if react <= 0.0 and flash <= 0.0:
		_react_dirty = false


## ctx: {idx, winner, intro, paused}
## Gira a cabeça para olhar um ponto do mundo (câmera dos closes): vira o rosto de frente e tira o rolamento do clipe.
func _head_look(target: Vector3, k: float, max_deg: float) -> void:
	var sk: Skeleton3D = cm.skeleton
	var h := sk.find_bone("Head")
	if h < 0:
		return
	var par := sk.get_bone_parent(h)
	var gh: Transform3D = sk.global_transform * sk.get_bone_global_pose(h)
	var gp: Transform3D = sk.global_transform * sk.get_bone_global_pose(par)
	var hb := gh.basis.orthonormalized()
	var f := hb.z
	var d := (target - gh.origin).normalized()
	var ang := f.angle_to(d)
	var nb := hb
	var ax := f.cross(d)
	if ang > 0.001 and ax.length() > 0.0001:
		nb = Basis(ax.normalized(), minf(ang * k, deg_to_rad(max_deg))) * hb
	var fwd := nb.z.normalized()
	var up_t := (Vector3.UP - fwd * Vector3.UP.dot(fwd))
	if up_t.length() > 0.01:
		var roll := clampf(nb.y.signed_angle_to(up_t.normalized(), fwd), -0.6, 0.6)
		nb = Basis(fwd, roll * 0.8) * nb
	var local := gp.basis.orthonormalized().inverse() * nb
	var rb := sk.get_bone_rest(h).basis.orthonormalized()
	sk.set_bone_pose_rotation(h, (rb.inverse() * local).get_rotation_quaternion())


## Entrada em salto do parceiro (duplas): vem de trás, em arco, em ~16 quadros. Só apresentação.
var enter_t := -1


func start_enter() -> void:
	enter_t = 0


func update_from(fl, ctx: Dictionary) -> void:
	if _react_dirty and not ctx.has("cine"):
		react = 0.0
		flash = 0.0
		_react_step(false)
		if cm != null:
			cm.rotation.z = 0.0
	if ctx.has("cine"):
		_update_cine(fl, ctx)
		return
	cm.rotation_degrees.z = 0.0
	position = Vector3(fl.x, fl.y, 0.0)
	if enter_t >= 0:
		var k: float = clampf(float(enter_t) / 16.0, 0.0, 1.0)
		var inv: float = 1.0 - k
		position += Vector3(-float(fl.facing) * 5.0 * inv * inv, sin(k * PI) * 1.5 * inv, 0.0)
		enter_t += 1
		if enter_t > 16:
			enter_t = -1
	cm.face(fl.facing)
	if not form_nodes.is_empty():
		_form_show(fl.form)
		if fl.form != 0 and form_nodes.has(fl.form):
			_form_pose(fl, ctx)
			return
	if not ctx.get("paused", false):
		t += 1.0 / 60.0
	var c: Dictionary = PresentationMap.clip_for(fl)
	var name: String = c["clip"]
	var prog: float = c["progress"]
	var winner: int = ctx.get("winner", -1)
	if ctx.get("intro", false):
		# intro por confronto: só o lutador em destaque faz a pose (variante escolhida pelo confronto); o outro fica em guarda
		if int(ctx.get("intro_who", -1)) == int(ctx["idx"]):
			var iv := "intro_%d" % int(ctx.get("intro_var", 0))
			name = iv if KinemIQ.MAP.get(cid, {}).has(iv) else "intro"
			var sq := IntroSeq.intro(cid, int(ctx.get("intro_var", 0)), float(ctx.get("intro_t", 0.0)))
			if sq != "":
				name = sq
		if face != null:
			var sp = ctx.get("intro_speak", null)
			face.glare = 0.75 if (sp != null or ctx.has("intro_glare")) else 0.0
			if sp != null and _speak_key != String(sp["line"]):
				_speak_key = String(sp["line"])
				face.speak(_speak_key, float(sp["dur"]) * 0.62, float(sp["dur"]) * 0.2)
			elif sp == null and _speak_key != "":
				_speak_key = ""
				face.stop_speaking()
		if ctx.has("intro_clip"):   # cutscene em close: o plano manda no clipe (vazio = guarda)
			var ic := String(ctx["intro_clip"])
			name = ic if ic != "" else "idle"
	elif winner == ctx["idx"] and fl.state != FighterLogic.S.KO and String(ctx.get("rt", "")) in ["", "hold", "getup"]:
		name = "win"
		var ws := IntroSeq.win(cid, float(ctx.get("win_t", 0.0)))
		if ws != "":
			name = ws
		if face != null:   # close de vitória: olhar firme e fala do vencedor
			var wsp = ctx.get("intro_speak", null)
			face.glare = 0.6 if ctx.has("intro_glare") else 0.0
			if wsp != null and _speak_key != String(wsp["line"]):
				_speak_key = String(wsp["line"])
				face.speak(_speak_key, float(wsp["dur"]) * 0.55, float(wsp["dur"]) * 0.2)
	elif fl.charging and fl.state == FighterLogic.S.IDLE and winner < 0:
		# recarga de energia: postura firme de concentração (reaproveita a guarda alta do personagem)
		if KinemIQ.MAP.get(cid, {}).has("block_stand"):
			name = "block_stand"
	elif ctx.get("taunt", false) and fl.state == FighterLogic.S.IDLE and winner < 0:
		# provocação (só apresentação): reaproveita a pose de introdução do personagem
		for tv in ["intro_1", "intro_0", "intro"]:
			if tv == "intro" or KinemIQ.MAP.get(cid, {}).has(tv):
				name = tv
				break
	if ctx.has("rt_clip") and fl.state == FighterLogic.S.IDLE:
		name = String(ctx["rt_clip"])   # preparação do lutador ao voltar à posição inicial (transição entre rounds)
	if fl.state == FighterLogic.S.KO:
		if not ctx.get("paused", false):
			ko_frames += 1
		name = "ko"
		prog = clampf(float(ko_frames) / 60.0, 0.0, 1.0)
	else:
		ko_frames = 0
	var info := {}
	if fl.state == FighterLogic.S.ATTACK and not fl.move.is_empty():
		var tot := float(int(fl.move["startup"]) + int(fl.move["active"]) + int(fl.move["recovery"]))
		info = {"s": float(fl.move["startup"]) / tot, "a": float(fl.move["active"]) / tot}
	# transições apenas visuais (não bloqueiam comandos): aterrissagem e recuperação após golpe pesado
	var calm: bool = fl.state == FighterLogic.S.IDLE or fl.state == FighterLogic.S.CROUCH
	var real_name := name
	if prev_state == FighterLogic.S.JUMP and calm:
		aux = "aux_land"
		just_landed = true
		elapsed = 0.0
	elif prev_name == "hit_heavy" and calm and name != "hit_heavy" and prev_state != FighterLogic.S.GETUP:
		aux = "aux_getup"
		elapsed = 0.0
	if aux != "":
		var dur := 0.40 if aux == "aux_land" else 0.45
		if not calm or elapsed > dur or fl.state == FighterLogic.S.KO:
			aux = ""
		else:
			name = aux
	prev_state = fl.state
	prev_name = real_name
	if name != clip:
		elapsed = 0.0
	elif not ctx.get("paused", false):
		elapsed += 1.0 / 60.0
	var speed: float = (float(fl.vx) + float(fl.knock_vx)) * float(fl.facing)
	if not ctx.get("paused", false):
		# fase do passo avança com a velocidade do clipe (integrada: sem saltos quando a velocidade muda)
		var gm: Dictionary = KinemIQ.MAP.get(cid, {}).get(name, {})
		var gs: float = 0.0
		if gm.has("match") and KinemIQ.has(cid, gm["clip"]):
			gs = float(KinemIQ.load_char(cid)["clips"][gm["clip"]].get("gs", 0.0))
		var sp := absf(float(fl.vx) + float(fl.knock_vx)) * 60.0
		var rt := 1.0
		if gs > 0.01 and sp > 0.01:
			rt = clampf(sp / gs, float(gm["match"][0]), float(gm["match"][1]))
		gait += (1.0 / 60.0) * (rt if gm.has("match") else 1.0)
	var kinfo := info.duplicate()
	kinfo["speed"] = absf(float(fl.vx) + float(fl.knock_vx)) * 60.0
	var kp := KinemIQ.pose_for(cid, name, prog, gait, elapsed, kinfo)
	if not kp.is_empty():
		if name != clip:
			clip = name
			kin_from = kin_last
			kin_n = 0
		if kin_n < 5 and not kin_from.is_empty():
			kin_n += 1
			var kb := float(kin_n) / 5.0
			kb = kb * kb * (3.0 - 2.0 * kb)
			var dl := {}
			for b in kp["deltas"]:
				dl[b] = (kin_from["deltas"][b] as Basis).slerp(kp["deltas"][b], kb) if kin_from["deltas"].has(b) else kp["deltas"][b]
			kp = {"deltas": dl, "offsets": {"Hips": (kin_from["offsets"]["Hips"] as Vector3).lerp(kp["offsets"]["Hips"], kb)}}
		kin_last = kp
		cm.pose(kp["deltas"], kp["offsets"])
		if ctx.has("intro_look"):
			_head_look(ctx["intro_look"], 0.85, 42.0)
		last_pose = {}
		shadow.scale = Vector3(1.0 + minf(fl.y, 2.0) * -0.15, 1.0, 0.7)
		return
	kin_last = {}
	var an := name
	var apg := prog
	if name == "down":
		an = "ko"; apg = prog * 0.9
	elif name == "getup":
		an = "ko"; apg = 0.9 - 0.9 * prog
	var pose := AnimLibrary.sample(an, apg, t, style, info)
	if name != clip:
		clip = name
		blend_from = last_pose
		blend_n = 0
	last_pose = pose
	var out := pose
	if blend_n < 4 and not blend_from.is_empty():
		blend_n += 1
		var k := float(blend_n) / 4.0
		out = AnimLibrary._lerp_pose(blend_from, pose, k * k * (3.0 - 2.0 * k))
	var ap := AnimLibrary.to_apply(out, t, speed, cm.bone_names)
	cm.pose(ap["deltas"], ap["offsets"])
	if ctx.has("intro_look"):
		_head_look(ctx["intro_look"], 0.85, 42.0)
	shadow.scale = Vector3(1.0 + minf(fl.y, 2.0) * -0.15, 1.0, 0.7)


func _form_show(f: int) -> void:
	if f != form_active and f != 0 and form_nodes.has(f):
		pass
	form_active = f
	if cm != null:
		cm.visible = (f == 0 or not form_nodes.has(f))
	for k in form_nodes:
		form_nodes[k].visible = (k == f)


## Corpo animal durante a cena: balança, "pop" de escala ao se transformar e avança/inclina em cada golpe.
func _form_cine(f: int, cid: String, fr: float, dirf: float) -> void:
	var h: Node3D = form_nodes[f]
	form_phase += 1.0 / 60.0
	var ave: bool = f == 2
	var start := fr
	for w in Cinematics.morph_windows(cid):
		if fr >= float(w[0]) and fr < float(w[1]):
			start = fr - float(w[0])
	var pop := 0.25 + 0.75 * clampf(start / 10.0, 0.0, 1.0)
	pop = 1.0 + (pop - 1.0) * (1.0 + 0.35 * (1.0 - clampf(start / 10.0, 0.0, 1.0)))   # estica um pouco ao surgir
	var sp := Cinematics.strike_pulse(cid, fr)
	var bob := sin(form_phase * 3.0) * (0.03 if ave else 0.012) + (0.45 if ave else 0.0)
	var fwd := 0.5 * sp
	var pitch := 0.4 * sp
	var yaw: float = float(form_yaw.get(f, FORM_YAW.get(f, 0.0)))
	if form_rigs.has(f):
		var kc := {"t": form_phase, "kind": "idle"}
		if sp > 0.02:
			kc["kind"] = "attack"
			kc["strike"] = clampf(sp, 0.02, 1.0)
			kc["big"] = true
		elif ave:
			kc["kind"] = "jump"   # paira batendo as asas
			kc["vy"] = 0.0
		else:
			kc["kind"] = "walk" if absf(fwd) > 0.01 else "idle"
		(form_rigs[f] as FormRig).apply(FormRig.rots(f, kc))
		pitch *= 0.4
	var rz := -pitch * dirf
	h.position = Vector3(fwd * dirf, bob, 0.0)
	h.basis = Basis(Vector3.BACK, rz) * Basis(Vector3.UP, yaw if dirf > 0.0 else yaw + PI) * Basis.from_scale(Vector3.ONE * pop * Vector3(1.0 + squash * 0.5, 1.0 - squash, 1.0 + squash * 0.5))


## Animação procedural dos corpos rígidos (Pantera/Ave): balanço, avanço nos golpes, inclinação no salto/dano, queda no K.O.
func _form_pose(fl, ctx: Dictionary) -> void:
	var h: Node3D = form_nodes[fl.form]
	var paused: bool = ctx.get("paused", false)
	if not paused:
		form_phase += 1.0 / 60.0
	var dirf := float(fl.facing)
	var yaw: float = float(form_yaw.get(fl.form, FORM_YAW.get(fl.form, 0.0)))
	var bob := 0.0
	var pitch := 0.0   # + = nariz para baixo
	var roll := 0.0
	var fwd := 0.0
	var sy := 1.0
	var spd: float = absf(float(fl.vx) + float(fl.knock_vx))
	var ave: bool = fl.form == 2
	match fl.state:
		FighterLogic.S.IDLE, FighterLogic.S.CROUCH:
			bob = sin(form_phase * 3.0) * (0.012 if not ave else 0.03)
			sy = 1.0 + sin(form_phase * 3.0) * 0.012
			if fl.crouching:
				sy = 0.88
		FighterLogic.S.WALK:
			bob = absf(sin(form_phase * (11.0 if not ave else 7.0))) * (0.05 if not ave else 0.04)
			pitch = 0.12
			fwd = sin(form_phase * 11.0) * 0.02
		FighterLogic.S.DASH:
			pitch = 0.28
			sy = 0.9
			fwd = 0.1
		FighterLogic.S.JUMP:
			pitch = clampf(-fl.vy * 1.8, -0.5, 0.5) * (1.0 if not ave else 0.6)
			bob = 0.0
			sy = 1.0 + clampf(fl.vy, -0.2, 0.2) * 0.25
			if ave:
				roll = sin(form_phase * 14.0) * 0.08   # bater de asas (balanço)
		FighterLogic.S.ATTACK:
			var tot := float(int(fl.move["startup"]) + int(fl.move["active"]) + int(fl.move["recovery"]))
			var pr := clampf(float(fl.move_frame) / maxf(tot, 1.0), 0.0, 1.0)
			var st := float(fl.move["startup"]) / maxf(tot, 1.0)
			var ac := float(fl.move["active"]) / maxf(tot, 1.0)
			var wind := clampf(pr / maxf(st, 0.05), 0.0, 1.0)
			var strike := clampf((pr - st) / maxf(ac, 0.05), 0.0, 1.0)
			if pr < st:
				fwd = -0.12 * wind
				pitch = -0.15 * wind       # recua e levanta antes do golpe
				sy = 1.0 - 0.1 * wind
			elif pr < st + ac:
				fwd = 0.45 * (1.0 - absf(strike * 2.0 - 1.0) * 0.4)
				pitch = 0.45 * sin(strike * PI)
			else:
				var rec := clampf((pr - st - ac) / maxf(1.0 - st - ac, 0.05), 0.0, 1.0)
				fwd = 0.3 * (1.0 - rec)
				pitch = 0.2 * (1.0 - rec)
			if str(fl.move_name).begins_with("sp_"):
				fwd *= 1.4
			if str(fl.move_name).begins_with("air") or fl.move.get("air_move", false):
				pitch += 0.25
		FighterLogic.S.BLOCK, FighterLogic.S.BLOCKSTUN:
			sy = 0.9
			fwd = -0.05
			pitch = -0.1
		FighterLogic.S.HITSTUN:
			var sh := sin(form_phase * 60.0) * 0.015
			fwd = -0.18 + sh
			pitch = -0.3
			roll = -0.15
		FighterLogic.S.KO, FighterLogic.S.DOWN:
			if fl.state == FighterLogic.S.KO and not paused:
				ko_frames += 1
			var kp := clampf(float(ko_frames) / 45.0, 0.0, 1.0) if fl.state == FighterLogic.S.KO else 1.0
			roll = 1.45 * kp
			bob = -0.1 * kp
		FighterLogic.S.GETUP:
			roll = 1.45 * (1.0 - clampf(float(fl.state_frame) / 14.0, 0.0, 1.0))
	if fl.state != FighterLogic.S.KO:
		ko_frames = 0
	if form_rigs.has(fl.form):
		pitch *= 0.4   # os ossos fazem o resto do movimento
		_form_bones(fl, ctx)
	var vic := Vector3.ZERO
	if react > 0.0:
		vic.x = -float(react_dir) * react * react_amp * 0.5
	h.position = Vector3(fwd * dirf + vic.x, bob, 0.0)
	# inclinação em torno do eixo da câmera (z do mundo), depois a orientação (yaw); escala vertical depois
	var rz := -pitch * dirf - roll * dirf
	h.basis = Basis(Vector3.BACK, rz) * Basis(Vector3.UP, yaw if dirf > 0.0 else yaw + PI) * Basis.from_scale(Vector3(1.0 + squash * 0.5, sy * (1.0 - squash), 1.0 + squash * 0.5))
	shadow.scale = Vector3(1.0 + minf(fl.y, 2.0) * -0.15, 1.0, 0.7)


## Esqueleto da Pantera/Ave: traduz o estado do lutador em ações (andar, golpear, voar, apanhar...).
func _form_bones(fl, ctx: Dictionary) -> void:
	var k := {"t": form_phase, "kind": "idle"}
	match fl.state:
		FighterLogic.S.WALK:
			k["kind"] = "walk"
		FighterLogic.S.DASH:
			k["kind"] = "dash"
		FighterLogic.S.JUMP:
			k["kind"] = "jump"
			k["vy"] = float(fl.vy)
		FighterLogic.S.BLOCK, FighterLogic.S.BLOCKSTUN:
			k["kind"] = "block"
		FighterLogic.S.HITSTUN:
			k["kind"] = "hurt"
		FighterLogic.S.KO, FighterLogic.S.DOWN:
			k["kind"] = "ko"
			k["ko"] = clampf(float(ko_frames) / 45.0, 0.0, 1.0) if fl.state == FighterLogic.S.KO else 1.0
		FighterLogic.S.GETUP:
			k["kind"] = "getup"
		FighterLogic.S.ATTACK:
			k["kind"] = "attack"
			var tot := float(int(fl.move["startup"]) + int(fl.move["active"]) + int(fl.move["recovery"]))
			var pr := clampf(float(fl.move_frame) / maxf(tot, 1.0), 0.0, 1.0)
			var st := float(fl.move["startup"]) / maxf(tot, 1.0)
			var ac := float(fl.move["active"]) / maxf(tot, 1.0)
			if pr < st:
				k["wind"] = clampf(pr / maxf(st, 0.05), 0.05, 1.0)
			elif pr < st + ac:
				k["strike"] = clampf((pr - st) / maxf(ac, 0.05), 0.02, 1.0)
			else:
				k["rec"] = clampf((pr - st - ac) / maxf(1.0 - st - ac, 0.05), 0.0, 0.99)
			k["big"] = str(fl.move_name).begins_with("sp_") or str(fl.move_name).find("heavy") >= 0
	if fl.form == 2 and fl.y > 0.15 and k["kind"] in ["idle", "walk", "dash"]:
		k["kind"] = "jump"   # a Ave no ar bate as asas
	(form_rigs[fl.form] as FormRig).apply(FormRig.rots(fl.form, k))


func _update_cine(fl, ctx: Dictionary) -> void:
	var c: Dictionary = ctx["cine"]
	var mf := 0
	if not form_nodes.is_empty():
		# Caesar vira Pantera/Ave DENTRO da cena das ultimates e finalizações e volta ao humano (janelas em Cinematics5.MORPH)
		if String(fl.cine_role) == "attacker":
			mf = Cinematics.morph(String(c["id"]), float(c["frame"]))
		if mf != 0 and not form_nodes.has(mf):
			mf = 0
		_form_show(mf)
	if not ctx.get("paused", false):
		t += 1.0 / 60.0
	var r: Dictionary = Cinematics.fighter(String(c["id"]), String(fl.cine_role), float(c["frame"]), t, style, int(c["dir"]))
	var o: Vector3 = r["off"]
	position = Vector3(fl.x + o.x, fl.y + o.y, 0.0)
	var face: int = int(r.get("face", 0))
	cm.face(face if face != 0 else fl.facing)
	if mf != 0:
		_form_cine(mf, String(c["id"]), float(c["frame"]), float(face if face != 0 else fl.facing))
	if _react_dirty:
		_react_step(ctx.get("paused", false))
		var rc: float = react * react
		position.x += react_dir * react_amp * sin(PI * sqrt(1.0 - react))   # recua rápido e volta ao lugar
		position.x += sin(t * 70.0) * 0.035 * rc
		position.y += absf(sin(react * 5.0)) * 0.05 * react_amp * react
		cm.rotation.z = -react_dir * 0.32 * rc * minf(react_amp * 2.0, 1.0)
	elif cm.rotation.z != 0.0:
		cm.rotation.z = 0.0
	cm.rotation.y += deg_to_rad(float(r.get("yaw", 0.0)))
	# suavização: o procedural das ultimates troca de pose em degraus; um filtro passa-baixa dá antecipação/continuidade
	var pose_t: Dictionary = r["pose"]
	if clip == "cine" and not cine_pose.is_empty():
		for k in pose_t:
			if cine_pose.has(k) and pose_t[k] is Vector3 and cine_pose[k] is Vector3:
				pose_t[k] = (cine_pose[k] as Vector3).lerp(pose_t[k], 0.30)
	cine_pose = pose_t.duplicate()
	clip = "cine"
	last_pose = pose_t
	var ap := AnimLibrary.to_apply(pose_t, t, 0.0, cm.bone_names)
	var dl: Dictionary = ap["deltas"]
	var of: Dictionary = ap["offsets"]
	# captura de movimento (KinemIQ) por cima da pose procedural: golpes do atacante e reações da vítima
	var fr: float = float(c["frame"])
	var sk := {}
	if String(fl.cine_role) == "attacker":
		sk = KinemIQ.cine_strike(cid, String(c["id"]), fr)
		# corpo inteiro acompanha o golpe: recuo na antecipação, investida no impacto, torção de quadril
		if not sk.is_empty():
			var dt: float = sk["dt"]
			var lunge := 0.0
			if dt < 0.0:
				lunge = -0.16 * sin(clampf(-dt / KinemIQ.STRIKE_PRE, 0.0, 1.0) * PI)   # puxa o corpo para trás
			else:
				lunge = 0.42 * exp(-dt * 0.11) * clampf(dt / 3.0 + 0.4, 0.0, 1.0)
			position.x += float(c["dir"]) * lunge * float(sk["w"])
			position.y += 0.05 * sin(clampf((dt + 6.0) / 14.0, 0.0, 1.0) * PI) * float(sk["w"])
	elif String(fl.cine_role) == "victim":
		sk = KinemIQ.cine_hurt(cid, c.get("hits", []), fr)
	if not sk.is_empty():
		var w: float = sk["w"]
		var kd: Dictionary = sk["deltas"]
		for b in kd:
			if dl.has(b):
				dl[b] = (dl[b] as Basis).slerp(kd[b], w)
		if of.has("Hips") and sk["offsets"].has("Hips"):
			of["Hips"] = (of["Hips"] as Vector3).lerp(sk["offsets"]["Hips"], w)
	cm.pose(dl, of)
	if ctx.has("intro_look"):
		_head_look(ctx["intro_look"], 0.85, 42.0)
	shadow.scale = Vector3(maxf(0.1, 1.0 - o.y * 0.12), 1.0, 0.7)
	shadow.position.y = 0.012 - o.y


## Cabeça em mundo (osso Head); usada pelos closes de cutscene. Sem osso: estimativa pela altura do modelo.
func head_pos() -> Vector3:
	var sk: Skeleton3D = cm.skeleton
	if sk != null:
		var h := sk.find_bone("Head")
		if h >= 0:
			return sk.global_transform * sk.get_bone_global_pose(h).origin
	return global_position + Vector3(0, 1.6, 0)


## Pontos para o rastro de arma: {base, tip} em mundo (mão e ponta estimada ao longo do antebraço).
func hand_points(reach: float) -> Dictionary:
	if cm.weapon != null and cm.weapon.is_inside_tree():
		# rastro segue a lâmina real da Lumina (guarda → ponta)
		var gt: Transform3D = cm.weapon.global_transform
		return {"base": gt * Vector3(0, 0.30, 0), "tip": gt * Vector3(0, 1.0, 0)}
	var sk: Skeleton3D = cm.skeleton
	var h := sk.find_bone("RightHand")
	var l := sk.find_bone("RightLowerArm")
	if h < 0 or l < 0:
		return {}
	var hp: Vector3 = sk.global_transform * sk.get_bone_global_pose(h).origin
	var lp: Vector3 = sk.global_transform * sk.get_bone_global_pose(l).origin
	var d := (hp - lp).normalized()
	return {"base": hp, "tip": hp + d * reach}
