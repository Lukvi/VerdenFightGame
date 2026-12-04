extends RefCounted
## Animação por ossos das formas animais do Caesar (Pantera e Ave Dourada). Só apresentação.
## O esqueleto vem de Tools/Forms/rig_forms.py (cabeça para +X, lateral = Z, altura = Y).
## Cada osso recebe uma rotação em ESPAÇO DO ESQUELETO (em torno da própria articulação); aqui convertemos para a pose local.

var sk: Skeleton3D
var ok := false
var _n := 0
var _par: Array = []
var _rest_g: Array = []   # Basis global de repouso
var _rest_l: Array = []   # Transform3D local de repouso
var _name_i: Dictionary = {}
var _order: Array = []    # índices em ordem pai -> filho


static func find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := find_skeleton(c)
		if r != null:
			return r
	return null


func _init(root: Node) -> void:
	sk = find_skeleton(root)
	if sk == null or sk.get_bone_count() == 0:
		return
	_n = sk.get_bone_count()
	_par.resize(_n)
	_rest_g.resize(_n)
	_rest_l.resize(_n)
	var done := {}
	for i in _n:
		_par[i] = sk.get_bone_parent(i)
		_rest_l[i] = sk.get_bone_rest(i)
		_name_i[String(sk.get_bone_name(i))] = i
	var guard := 0
	while _order.size() < _n and guard < 64:
		guard += 1
		for i in _n:
			if done.has(i):
				continue
			var p: int = _par[i]
			if p < 0 or done.has(p):
				_rest_g[i] = (_rest_l[i].basis if p < 0 else (_rest_g[p] as Basis) * (_rest_l[i] as Transform3D).basis)
				done[i] = true
				_order.append(i)
	ok = _order.size() == _n


## rots: nome do osso -> Basis (rotação no espaço do esqueleto). root_off: deslocamento do osso raiz (espaço do esqueleto).
func apply(rots: Dictionary, root_off := Vector3.ZERO) -> void:
	if not ok:
		return
	var acc: Array = []      # A_i acumulado
	acc.resize(_n)
	var gp: Array = []       # Basis global da pose
	gp.resize(_n)
	for i in _order:
		var nm := String(sk.get_bone_name(i))
		var r: Basis = rots.get(nm, Basis.IDENTITY)
		var p: int = _par[i]
		var a: Basis = r if p < 0 else r * (acc[p] as Basis)
		acc[i] = a
		var g: Basis = a * (_rest_g[i] as Basis)
		gp[i] = g
		var local: Basis = g if p < 0 else (gp[p] as Basis).inverse() * g
		sk.set_bone_pose_rotation(i, local.get_rotation_quaternion())
		var org: Vector3 = (_rest_l[i] as Transform3D).origin
		if p < 0:
			org += root_off
		sk.set_bone_pose_position(i, org)


# ---------------------------------------------------------------- poses

static func _z(a: float) -> Basis:
	return Basis(Vector3.BACK, a)


static func _x(a: float) -> Basis:
	return Basis(Vector3.RIGHT, a)


static func _y(a: float) -> Basis:
	return Basis(Vector3.UP, a)


## k: kind (idle/walk/dash/jump/attack/block/hurt/ko/getup), t (s), spd, wind/strike/rec (0..1), vy, big, move
static func rots(form: int, k: Dictionary) -> Dictionary:
	return _pantera(k) if form == 1 else _ave(k)


static func _pantera(k: Dictionary) -> Dictionary:
	var kind: String = k.get("kind", "idle")
	var t: float = k.get("t", 0.0)
	var R := {}
	var wind: float = k.get("wind", 0.0)
	var strike: float = k.get("strike", 0.0)
	var rec: float = k.get("rec", 0.0)
	var big: bool = k.get("big", false)
	var sway := 0.12 * sin(t * 2.4)
	# perna: [cima, baixo]
	var fa := [0.0, 0.0]
	var fb := [0.0, 0.0]
	var ha := [0.0, 0.0]
	var hb := [0.0, 0.0]
	var spine := 0.0
	var head := 0.0
	var tail := 0.0
	var tail_up := 0.0
	var chest := 0.0
	match kind:
		"idle", "getup":
			spine = 0.015 * sin(t * 2.6)
			chest = 0.02 * sin(t * 2.6)
			head = -0.03 * sin(t * 2.6 + 0.6)
			fa = [0.03 * sin(t * 1.3), 0.0]
			fb = [-0.03 * sin(t * 1.3), 0.0]
		"walk", "dash":
			var rate := 11.0 if kind == "walk" else 17.0
			var amp := 0.5 if kind == "walk" else 0.65
			var ph: float = t * rate
			var s := sin(ph)
			var s2 := sin(ph + PI)
			fa = [amp * s, -0.9 * amp * maxf(0.0, cos(ph))]
			hb = [amp * s * 0.9, -0.7 * amp * maxf(0.0, cos(ph))]
			fb = [amp * s2, -0.9 * amp * maxf(0.0, cos(ph + PI))]
			ha = [amp * s2 * 0.9, -0.7 * amp * maxf(0.0, cos(ph + PI))]
			spine = 0.05 * sin(ph * 2.0)
			chest = -0.05 * sin(ph * 2.0 + 0.5)
			head = -0.06 * sin(ph * 2.0 + 1.0)
			tail_up = 0.2 if kind == "dash" else 0.0
			if kind == "dash":
				spine += 0.1
				chest += 0.1
		"jump":
			var vy: float = k.get("vy", 0.0)
			var up := clampf(vy * 3.0, -1.0, 1.0)   # + subindo
			fa = [0.5 * up + 0.25, -0.4]
			fb = [0.5 * up + 0.25, -0.4]
			ha = [-0.5 * up - 0.35, -0.3]
			hb = [-0.5 * up - 0.35, -0.3]
			spine = -0.12 * up
			head = 0.1 * up
			tail_up = 0.3 * up
		"attack":
			var sw := 0.0
			if wind > 0.0 and strike <= 0.0 and rec <= 0.0:
				var w: float = wind
				fa = [-0.45 * w, 0.3 * w]; fb = [-0.35 * w, 0.3 * w]
				ha = [0.35 * w, -0.2 * w]; hb = [0.35 * w, -0.2 * w]
				spine = -0.12 * w; chest = 0.1 * w; head = 0.25 * w
				tail_up = 0.3 * w
			elif strike > 0.0 and rec <= 0.0:
				sw = sin(clampf(strike, 0.0, 1.0) * PI)
				var e := 0.95 if big else 0.8
				fa = [e * sw - 0.1, 0.1]
				fb = [(e * 0.5 if not big else e) * sw - 0.1, 0.1]
				ha = [-0.45 * sw, 0.3 * sw]; hb = [-0.45 * sw, 0.3 * sw]
				spine = 0.18 * sw; chest = 0.16 * sw; head = -0.25 * sw
				tail_up = -0.2 * sw
			else:
				var r: float = 1.0 - clampf(rec, 0.0, 1.0)
				fa = [0.6 * r, 0.0]; fb = [0.4 * r, 0.0]
				spine = 0.06 * r; head = -0.1 * r
		"block":
			fa = [-0.4, 0.8]; fb = [-0.4, 0.8]
			ha = [0.3, -0.5]; hb = [0.3, -0.5]
			spine = -0.1; head = 0.2
		"hurt":
			var sh := sin(t * 60.0) * 0.04
			fa = [0.5, -0.4]; fb = [0.3, -0.4]
			ha = [-0.4, 0.3]; hb = [-0.3, 0.3]
			spine = -0.25 + sh; chest = -0.2; head = 0.45
			tail_up = 0.6
		"ko":
			var kp: float = clampf(k.get("ko", 1.0), 0.0, 1.0)
			fa = [0.4 * kp, -0.2]; fb = [0.6 * kp, -0.2]
			ha = [-0.4 * kp, 0.2]; hb = [-0.5 * kp, 0.2]
			head = 0.4 * kp
			tail_up = -0.4
	# aplica
	R["fore_a_up"] = _z(fa[0]); R["fore_a_lo"] = _z(fa[1])
	R["fore_b_up"] = _z(fb[0]); R["fore_b_lo"] = _z(fb[1])
	R["hind_a_up"] = _z(ha[0]); R["hind_a_lo"] = _z(ha[1])
	R["hind_b_up"] = _z(hb[0]); R["hind_b_lo"] = _z(hb[1])
	R["pelvis"] = _z(spine * 0.6)
	R["spine"] = _z(spine * 0.5 + chest * 0.3)
	R["chest"] = _z(chest)
	R["neck"] = _z(head * 0.5)
	R["head"] = _z(head * 0.7)
	var ts := 0.16 if kind in ["walk", "dash"] else 0.12
	for i in 4:
		R["tail%d" % (i + 1)] = _y(ts * sin(t * (6.0 if kind in ["walk", "dash"] else 2.4) - i * 0.8) * (1.0 + 0.4 * i)) * _z(tail_up * 0.4)
	return R


static func _ave(k: Dictionary) -> Dictionary:
	var kind: String = k.get("kind", "idle")
	var t: float = k.get("t", 0.0)
	var wind: float = k.get("wind", 0.0)
	var strike: float = k.get("strike", 0.0)
	var rec: float = k.get("rec", 0.0)
	var R := {}
	var w1 := 0.0   # abertura da asa (rad, em torno de X; lado a +, lado b -)
	var w2 := 0.0
	var w3 := 0.0
	var wf := 0.0   # varredura para frente/trás (em torno de Y)
	var head := 0.0
	var neck := 0.0
	var foot := 0.0
	var spine := 0.0
	var tail := 0.0
	match kind:
		"idle", "getup":
			w1 = 0.05 + 0.03 * sin(t * 2.2)
			w2 = 0.02 * sin(t * 2.2 + 1.0)
			head = 0.06 * sin(t * 1.7)
			neck = 0.03 * sin(t * 1.7 + 0.5)
			spine = 0.015 * sin(t * 2.2)
			tail = 0.05 * sin(t * 1.5)
		"walk":
			var ph: float = t * 7.0
			w1 = 0.25 + 0.2 * maxf(0.0, sin(ph))
			w2 = 0.15 * sin(ph - 0.6)
			w3 = 0.12 * sin(ph - 1.2)
			head = -0.12 * sin(ph * 2.0)
			spine = 0.05 * sin(ph * 2.0)
			foot = 0.3 * sin(ph)
			tail = 0.12 * sin(ph)
		"dash":
			w1 = 0.15; w2 = 0.1; w3 = 0.05
			wf = 0.5
			spine = 0.15; head = -0.15
		"jump":
			var ph2: float = t * 15.0
			var vy: float = k.get("vy", 0.0)
			w1 = 0.4 + 0.35 * sin(ph2)
			w2 = 0.3 * sin(ph2 - 0.9)
			w3 = 0.25 * sin(ph2 - 1.8)
			spine = -0.1 * clampf(vy * 3.0, -1.0, 1.0)
			foot = 0.5
			head = 0.05 * sin(ph2)
			tail = 0.2 * sin(ph2 - 1.0)
		"attack":
			if wind > 0.0 and strike <= 0.0 and rec <= 0.0:
				var w: float = wind
				w1 = 0.7 * w; w2 = 0.3 * w; w3 = 0.2 * w
				head = 0.3 * w; spine = -0.2 * w
				foot = -0.2 * w
			elif strike > 0.0 and rec <= 0.0:
				var s := clampf(strike, 0.0, 1.0)
				var d := sin(s * PI)
				w1 = 0.7 - 0.8 * s; w2 = 0.3 - 0.3 * s; w3 = 0.2 - 0.25 * s
				wf = 0.5 * d
				head = -0.45 * d; spine = 0.35 * d
				foot = 0.9 * d
				tail = -0.15 * d
			else:
				var r: float = 1.0 - clampf(rec, 0.0, 1.0)
				w1 = 0.3 * r + 0.05; w2 = 0.1 * r
				head = -0.1 * r; foot = 0.3 * r
		"block":
			w1 = 0.15; w2 = 1.0; w3 = 1.0   # asas fechadas à frente
			wf = 0.8
			head = 0.2; spine = -0.1
		"hurt":
			var sh := sin(t * 60.0) * 0.05
			w1 = 0.6 + sh; w2 = 0.3; w3 = 0.25
			head = 0.5; spine = -0.3; tail = 0.3; foot = 0.3
		"ko":
			var kp: float = clampf(k.get("ko", 1.0), 0.0, 1.0)
			w1 = 0.8 * kp; w2 = 0.15 * kp; w3 = 0.1 * kp
			head = 0.5 * kp; spine = -0.2 * kp
	for s in [["a", 1.0], ["b", -1.0]]:
		var sg: float = s[1]
		var side: String = s[0]
		R["wing_%s_1" % side] = _x(sg * w1) * _y(sg * wf * 0.4)
		R["wing_%s_2" % side] = _x(sg * w2)
		R["wing_%s_3" % side] = _x(sg * w3)
		R["foot_%s_up" % side] = _z(foot)
		R["foot_%s_lo" % side] = _z(-foot * 0.5)
	R["pelvis"] = _z(spine * 0.5)
	R["spine"] = _z(spine * 0.5)
	R["chest"] = _z(spine * 0.2)
	R["neck"] = _z(neck + head * 0.5)
	R["head"] = _z(head * 0.7)
	R["tail1"] = _y(tail) * _z(tail * 0.5)
	R["tail2"] = _y(tail * 1.3)
	return R
