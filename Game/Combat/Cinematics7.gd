extends RefCounted
## Ultimates com mecânica PRÓPRIA (escritas à mão, fora das tabelas geradas). Mesma interface de Cinematics5/6.
## r2_cataclismo — "Ji… Kan" (Razor). Cena do livro (linhas 6043-6051): o selo "Ji" suga tudo — mansão, árvores, rochas e os
## inimigos — para uma esfera do tamanho de uma bola de tênis; silêncio; Razor caminha no vazio; segundo selo, "Kan", e a esfera explode.
## Aqui: o PALCO INTEIRO encolhe até um ponto (escala real do cenário 3D), a vítima é sugada junto, vem o vazio, e a
## explosão devolve o palco com uma cratera e escombros que ficam até o fim do round. [C] cena; [O] montagem.
const AnimLibrary = preload("res://Game/Characters/AnimLibrary.gd")
const IDS := ["r2_cataclismo", "c1_queda", "p1_fio", "d1_invisivel", "m1_figuras", "h1_runa", "l2_chi", "t2_sangue", "h3_dever", "c2_golpes", "m2_racha", "p2_vinculo", "d2_vento", "r1_intocavel", "r3_estalo", "c3_escudo", "t3_resposta", "l1_coroas", "l3_adaga", "t1_correntes", "m3_esfera", "h2_executa", "d3_asas", "p3_manto"]

## escolha do jogador na cena do Caesar (0 = ainda não escolheu, 1 = Pantera, 2 = Águia); a cena de apresentação copia da simulação
static var cur_choice := 0
static var cur_read := 0    ## repetições lidas por Heth (marcas no corpo do alvo)
static var cur_mash := 0.0  ## progresso da fuga do alvo (0-1) na esfera negra de Marie
static var cur_truth := 0   ## ponto certo da rede de Lena (1 ou 2); 0 = sem verdade
const VOID := Color(0.45, 0.25, 0.75, 0.9)
const CORE := Color(0.95, 0.85, 1.0, 1.0)
const HOT := Color(0.95, 0.25, 0.55, 0.95)

const N := 420
const HITS := [160, 215, 270, 365]
const F_PULL0 := 120.0    # começa a sucção
const F_PULL1 := 290.0    # cenário reduzido a um ponto
const F_KAN := 335.0      # segundo selo
const F_BOOM := 365.0     # explosão


static func _ss(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


static func _r(f: float, a: float, b: float) -> float:
	return clampf((f - a) / maxf(0.001, b - a), 0.0, 1.0)


## 0 = cenário normal, 1 = tudo sugado (ponto). Depois da explosão o palco volta com um "ricochete" elástico.
static func pull(f: float) -> float:
	if f < F_BOOM:
		return _ss(_r(f, F_PULL0, F_PULL1))
	var k := _r(f, F_BOOM, F_BOOM + 34.0)
	return maxf(0.0, 1.0 - _ss(minf(k * 1.6, 1.0)))


static func arena_scale(f: float) -> float:
	if f < F_BOOM:
		return lerpf(1.0, 0.02, pow(pull(f), 1.4))
	var k := _r(f, F_BOOM, F_BOOM + 34.0)
	var s := 0.02 + 0.98 * _ss(minf(k * 1.6, 1.0))
	return s + 0.12 * sin(k * PI) * (1.0 - k)   # ultrapassa e assenta


static func fighter(id: String, role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	if id == "c1_queda":
		return _c1_fighter(role, f, t, style, dir)
	if id == "p1_fio":
		return _p1_fighter(role, f * KP, t, style, dir)
	if id == "d1_invisivel":
		return _d1_fighter(role, f, t, style, dir)
	if id == "m1_figuras":
		return _m1_fighter(role, f, t, style, dir)
	if id == "h1_runa":
		return _h1_fighter(role, f, t, style, dir)
	if id == "l2_chi":
		return _l2_fighter(role, f, t, style, dir)
	if id == "t2_sangue":
		return _t2_fighter(role, f, t, style, dir)
	if id == "h3_dever":
		return _h3_fighter(role, f, t, style, dir)
	if id == "c2_golpes":
		return _c2_fighter(role, f, t, style, dir)
	if id == "m2_racha":
		return _m2_fighter(role, f, t, style, dir)
	if id == "p2_vinculo":
		return _p2_fighter(role, f, t, style, dir)
	if id == "d2_vento":
		return _dv_fighter(role, f, t, style, dir)
	if id == "r1_intocavel":
		return _ri_fighter(role, f, t, style, dir)
	if id == "r3_estalo":
		return _re_fighter(role, f, t, style, dir)
	if id == "c3_escudo":
		return _cs_fighter(role, f, t, style, dir)
	if id == "t3_resposta":
		return _tr_fighter(role, f, t, style, dir)
	if id == "l1_coroas":
		return _lc_fighter(role, f, t, style, dir)
	if id == "l3_adaga":
		return _la_fighter(role, f, t, style, dir)
	if id == "t1_correntes":
		return _tc_fighter(role, f, t, style, dir)
	if id == "m3_esfera":
		return _me_fighter(role, f, t, style, dir)
	if id == "h2_executa":
		return _he_fighter(role, f, t, style, dir)
	if id == "d3_asas":
		return _da_fighter(role, f, t, style, dir)
	if id == "p3_manto":
		return _pm_fighter(role, f, t, style, dir)
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var off := Vector3.ZERO
	var face := 0
	var pose: Dictionary
	if role == "attacker":
		if f < 40.0:
			pose = A.sample("idle", 0.0, t, style, inf)
		elif f < 130.0:
			pose = A.sample("sp_aura_read", lerpf(0.2, 0.7, _r(f, 40, 130)), t, style, inf)   # selo "Ji"
		elif f < F_KAN - 20.0:
			pose = A.sample("sp_aura_read", lerpf(0.7, 1.0, _r(f, 130, F_KAN - 20.0)), t, style, inf)
		elif f < F_BOOM:
			pose = A.sample("sp_aura_read", lerpf(0.3, 1.0, _r(f, F_KAN - 20.0, F_BOOM)), t, style, inf)   # selo "Kan"
		else:
			pose = A.sample("idle", 0.0, t, style, inf)
		# caminha no vazio (livro: "passos sobre o chão que parecia congelado no tempo")
		off.x = dir * 0.5 * _ss(_r(f, 292, 340))
		off.y = 0.0
		face = 0
	else:
		if f < 120.0:
			pose = A.sample("block_stand", 0.5, 0.0, style, inf)
		elif f < F_BOOM:
			# preso na sucção: braços para cima, gira
			pose = A.sample("hit_heavy", 0.4 + 0.05 * sin(f * 0.2), 0.0, style, inf)
			var p := pull(f)
			off.x = dir * (-0.55) * p
			off.y = 1.1 * p
		else:
			var k := _r(f, F_BOOM, N - 24.0)
			pose = A.sample("hit_heavy", lerpf(0.3, 1.0, k), 0.0, style, inf)
			off.x = dir * 2.2 * _ss(minf(k * 1.4, 1.0))
			off.y = 0.9 * sin(minf(k * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": face, "yaw": 0.0}


const CAM := [
	[0, [0.8, 1.3, 3.4], [0.5, 1.3, 0], 26, 0, 0],
	[40, [0.0, 1.5, 4.8], [0.5, 1.3, 0], 30, 0, 0],
	[60, [1.0, 1.5, 2.4], [0.5, 1.5, 0], 20, 0, 1],       # corte: mão de Razor no selo
	[124, [0.0, 1.6, 7.2], [0.5, 1.5, 0], 30, 0, 1],      # corte: aberto, o palco começa a ser puxado
	[240, [0.0, 1.4, 5.2], [0.5, 1.4, 0], 22, 0, 0],
	[300, [0.0, 1.2, 4.2], [0.5, 1.2, 0], 18, 0, 0],      # vazio: câmera avança para a esfera
	[340, [0.5, 1.1, 2.6], [0.5, 1.1, 0], 15, 1, 0],
	[362, [0.3, 1.1, 2.0], [0.5, 1.1, 0], 12, 2, 0],
	[366, [0.0, 1.7, 9.0], [0.5, 1.2, 0], 36, 0, 1],      # corte seco: a explosão vista de longe
	[404, [-1.0, 1.3, 7.2], [0.5, 1.0, 0], 30, 0, 0],
]


static func camera(id: String, f: float, a_x: float, d_x: float, dir: int) -> Dictionary:
	var tbl: Array = CAM_C1 if id == "c1_queda" else (CAM_P1 if id == "p1_fio" else (CAM_D1 if id == "d1_invisivel" else (CAM_M1 if id == "m1_figuras" else (CAM_H1 if id == "h1_runa" else (CAM_L2 if id == "l2_chi" else (CAM_T2 if id == "t2_sangue" else (CAM_H3 if id == "h3_dever" else (CAM_C2 if id == "c2_golpes" else (CAM_M2 if id == "m2_racha" else (CAM_P2 if id == "p2_vinculo" else (CAM_D2 if id == "d2_vento" else (CAM_D3 if id == "d3_asas" else (CAM_PM if id == "p3_manto" else (CAM_M3 if id == "m3_esfera" else (CAM_H2 if id == "h2_executa" else (CAM_L3 if id == "l3_adaga" else (CAM_T1 if id == "t1_correntes" else (CAM_L1 if id == "l1_coroas" else (CAM_T3 if id == "t3_resposta" else (CAM_C3 if id == "c3_escudo" else (CAM_R3 if id == "r3_estalo" else (CAM_R1 if id == "r1_intocavel" else CAM))))))))))))))))))))))
	if id == "p1_fio":
		f *= KP
	if id == "d1_invisivel" and cur_choice == 2 and f >= float(D1_WIN[0]) and f < 246.0:
		f = 246.0   # agarrado: corta direto para o plano aberto
	var mid := (a_x + d_x) * 0.5
	var d := float(dir)
	var i := 0
	for j in tbl.size():
		if f >= float(tbl[j][0]):
			i = j
	var k0: Array = tbl[i]
	var k1: Array = tbl[mini(i + 1, tbl.size() - 1)]
	var u := 0.0
	if k1 != k0 and int(k1[5]) == 0:
		u = _ss(_r(f, float(k0[0]), float(k1[0])))
	var pa: Array = k0[1]
	var pb: Array = k1[1]
	var la: Array = k0[2]
	var lb: Array = k1[2]
	var pos := Vector3(mid + d * 0.6 * lerpf(float(pa[0]), float(pb[0]), u), lerpf(float(pa[1]), float(pb[1]), u), lerpf(float(pa[2]), float(pb[2]), u))
	var look := Vector3(mid + d * 0.35 * lerpf(float(la[0]), float(lb[0]), u), lerpf(float(la[1]), float(lb[1]), u), 0.0)
	return {"pos": pos, "look": look, "fov": lerpf(float(k0[3]), float(k1[3]), u), "roll": d * lerpf(float(k0[4]), float(k1[4]), u)}


static func world(id: String, f: float) -> Dictionary:
	if id == "c1_queda":
		return _c1_world(f)
	if id == "p1_fio":
		return _p1_world(f * KP)
	if id == "d1_invisivel":
		return _d1_world(f)
	if id == "m1_figuras":
		return _m1_world(f)
	if id == "h1_runa":
		return _h1_world(f)
	if id == "l2_chi":
		return _l2_world(f)
	if id == "t2_sangue":
		return _t2_world(f)
	if id == "h3_dever":
		return _h3_world(f)
	if id == "c2_golpes":
		return _c2_world(f)
	if id == "m2_racha":
		return _m2_world(f)
	if id == "p2_vinculo":
		return _p2_world(f)
	if id == "d2_vento":
		return _dv_world(f)
	if id == "r1_intocavel":
		return _ri_world(f)
	if id == "r3_estalo":
		return _re_world(f)
	if id == "c3_escudo":
		return _cs_world(f)
	if id == "t3_resposta":
		return _tr_world(f)
	if id == "l1_coroas":
		return _lc_world(f)
	if id == "l3_adaga":
		return _la_world(f)
	if id == "t1_correntes":
		return _tc_world(f)
	if id == "m3_esfera":
		return _me_world(f)
	if id == "h2_executa":
		return _he_world(f)
	if id == "d3_asas":
		return _da_world(f)
	if id == "p3_manto":
		return _pm_world(f)
	var on := _ss(_r(f, 0, 40))
	var dark := 0.5 * on
	dark = lerpf(dark, 0.93, _ss(_r(f, F_PULL0, 260.0)))
	dark = lerpf(dark, 0.82, _ss(_r(f, 270.0, F_PULL1)))   # no vazio fica um resto de luz para ver Razor
	if f >= F_BOOM:
		dark = lerpf(0.82, 0.0, _ss(_r(f, F_BOOM + 4.0, N - 6.0)))
	var tint := Color(0.3, 0.12, 0.5, 0.22 * on * (1.0 - _ss(_r(f, F_BOOM, F_BOOM + 20.0))))
	var w := {"dark": dark, "flash": 0.0, "gold": 0.0, "sky": 0.0, "tint": tint}
	if f >= F_BOOM and f < F_BOOM + 14.0:
		w["flash"] = 0.95 * (1.0 - _r(f, F_BOOM, F_BOOM + 14.0))
	# controle do palco (FightScene3D aplica): escala do cenário em torno do ponto médio e encolhimento da vítima
	w["arena_scale"] = arena_scale(f)
	var vs := 1.0
	var hide := false
	if f >= F_PULL0 and f < F_BOOM:
		vs = lerpf(1.0, 0.12, pow(pull(f), 1.2))
		hide = pull(f) > 0.97
	w["vic_scale"] = vs
	w["vic_hide"] = hide
	# luz violeta da esfera ilumina Razor no vazio
	w["void_light"] = _ss(_r(f, 230.0, F_PULL1)) * (1.0 - _ss(_r(f, F_BOOM - 4.0, F_BOOM + 6.0)))
	return w


static func run_fx(id: String, f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	if id == "c1_queda":
		_c1_fx(f, vfx, a_x, d_x, dir)
		return
	if id == "d1_invisivel":
		_d1_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "m1_figuras":
		_m1_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "h1_runa":
		_h1_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "l2_chi":
		_l2_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "t2_sangue":
		_t2_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "h3_dever":
		_h3_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "c2_golpes":
		_c2_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "m2_racha":
		_m2_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "p2_vinculo":
		_p2_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "d2_vento":
		_dv_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "r1_intocavel":
		_ri_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "r3_estalo":
		_re_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "c3_escudo":
		_cs_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "t3_resposta":
		_tr_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "l1_coroas":
		_lc_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "l3_adaga":
		_la_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "t1_correntes":
		_tc_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "m3_esfera":
		_me_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "h2_executa":
		_he_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "d3_asas":
		_da_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "p3_manto":
		_pm_fx(f, vfx, a_x, d_x, dir, vic_off)
		return
	if id == "p1_fio":
		for g in range(int(floor(float(f - 1) * KP)) + 1, int(floor(float(f) * KP)) + 1):   # cada quadro virtual roda uma vez
			_p1_fx(g, vfx, a_x, d_x, dir, vic_off)
		return
	var mid := (a_x + d_x) * 0.5
	var c := Vector3(mid + float(dir) * 0.0, 1.15, 0.3)
	var ff := float(f)
	# selo "Ji": anéis roxos na mão de Razor
	if f >= 50 and f < 135 and f % 7 == 0:
		vfx.ring(Vector3(a_x + dir * 0.55, 1.35, 0.3), VOID, 0.15, 1.1, 18, true)
	# sucção: estrelas convergindo para o centro
	if f >= int(F_PULL0) and f < int(F_PULL1) and f % 2 == 0:
		for k in 6:
			var ph := fposmod(ff / 38.0 + float(k) / 6.0, 1.0)
			var ang := float(k) * 1.047 + ff * 0.04
			var rad := 3.4 * (1.0 - ph)
			vfx.glow_fx(c + Vector3(cos(ang) * rad, sin(ang) * rad * 0.55, 0.0), "star_04", VOID, 0.22 + 0.2 * ph, 9, 1.2)
	# a esfera: nasce na sucção e pulsa no silêncio
	if f >= 150 and f < int(F_BOOM):
		var sz := lerpf(0.12, 0.4, _ss(_r(ff, 150.0, F_KAN)))
		sz *= 1.0 + 0.12 * sin(ff * 0.35)
		vfx.glow_fx(c, "flare_01", CORE, sz * 2.0, 3, 1.4)
		vfx.glow_fx(c, "flare_01", VOID, sz * 3.4, 3, 1.1)
	# selo "Kan": anel rosa e a esfera se contrai antes de estourar
	if f >= int(F_KAN) and f < int(F_BOOM) and f % 5 == 0:
		vfx.ring(Vector3(a_x + dir * 0.55, 1.35, 0.3), HOT, 0.15, 1.3, 14, true)
		vfx.ring(c, HOT, 0.6 - 0.012 * float(f - int(F_KAN)), 0.05, 6, true)
	# explosão
	if f == int(F_BOOM):
		vfx.flare(c, Color(1, 1, 1, 1), 9.0, 18)
		vfx.ring(c, Color(1, 0.9, 1, 1), 0.3, 14.0, 34, true)
		vfx.ring(Vector3(mid, 0.1, 0.0), HOT, 0.5, 18.0, 40)
		vfx.burst(c, HOT, 40, 0.5, 34, 0.1)
		vfx.burst(c, CORE, 24, 0.7, 28, 0.08)
	if f > int(F_BOOM) and f < int(F_BOOM) + 40 and f % 4 == 0:
		vfx.puff(Vector3(mid + randf_range(-3.0, 3.0), 0.2, 0.2), Color(0.12, 0.05, 0.18, 0.5), 0.5, 1.6, 40, 0.02)


static func on_hit(id: String, fx: String, f: int, vfx, v_x: float, a_x: float, dir: int, vic_y: float) -> void:
	if id == "c1_queda":
		_c1_hit(fx, vfx, v_x, dir, vic_y)
		return
	if id == "p1_fio":
		_p1_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "d1_invisivel":
		_d1_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "m1_figuras":
		_m1_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "h1_runa":
		_h1_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "l2_chi":
		_l2_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "t2_sangue":
		_t2_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "h3_dever":
		_h3_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "c2_golpes":
		_c2_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "m2_racha":
		_m2_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "p2_vinculo":
		_p2_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "d2_vento":
		_dv_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "r1_intocavel":
		_ri_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "r3_estalo":
		_re_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "c3_escudo":
		_cs_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "t3_resposta":
		_tr_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "l1_coroas":
		_lc_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "l3_adaga":
		_la_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "t1_correntes":
		_tc_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "m3_esfera":
		_me_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "h2_executa":
		_he_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	if id == "d3_asas":
		_da_hit(fx, f, vfx, v_x, dir, vic_y)
		return
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "razor")
		return
	vfx.burst(p, VOID, 8, 0.1, 14, 0.05)   # compressão
	vfx.ring(p, VOID, 0.3, 1.6, 16, true)
	vfx.impact(p, "hit", dir, false, "razor")


# ============================================================================ c1_queda: "Queda da Muralha" (Caesar)
## Cena do livro (linhas ~10342-10347): Caesar cai da muralha em pânico; no meio da queda o medo vira coragem e o brilho
## dourado o transforma em águia; depois ele vira pantera. Aqui a ultimate COMEÇA com ele caindo, vira águia no ar, e no
## meio da cena o JOGADOR ESCOLHE (forma A = Pantera, forma B = Águia): cada ramo tem a sua sequência de golpes.
const GOLD_C := Color(1.0, 0.82, 0.32, 0.95)
const SKY_C := Color(1.0, 0.7, 0.35, 0.9)
const N1 := 400
const C1_WIN := [140.0, 200.0]
const C1_AVE := [215, 250, 285, 345]
const C1_PAN := [220, 238, 256, 274, 292, 345]
const CAM_C1 := [
	[0, [0.2, 3.0, 4.4], [0.4, 6.8, 0], 36, 0, 0],
	[30, [0.2, 3.2, 4.6], [0.4, 5.2, 0], 34, 0, 0],
	[60, [0.2, 2.6, 4.8], [0.4, 3.2, 0], 32, 0, 0],
	[76, [0.3, 1.9, 2.9], [0.4, 1.4, 0], 22, 0, 1],        # corte: o medo vira coragem, ele se transforma
	[104, [-0.3, 1.8, 6.2], [0.5, 1.9, 0], 30, 0, 1],      # aberto: plana como águia
	[140, [0.0, 1.7, 5.6], [0.5, 1.9, 0], 28, 0, 0],       # janela da escolha: empurra devagar
	[200, [0.0, 1.6, 4.8], [0.5, 1.8, 0], 25, 0, 0],
	[204, [0.0, 1.5, 6.0], [0.5, 1.4, 0], 30, 0, 1],       # corte: ação
	[336, [0.0, 1.5, 5.6], [0.5, 1.4, 0], 28, 0, 0],
	[340, [0.9, 1.1, 3.0], [0.5, 1.1, 0], 20, 0, 1],       # corte: golpe final
	[366, [-1.0, 1.3, 6.6], [0.5, 1.0, 0], 32, 0, 0],
	[400, [-1.2, 1.3, 6.8], [0.5, 1.0, 0], 32, 0, 0],
]


## janelas de forma do atacante nesta cena (para Cinematics.morph / FighterView3D): [início, fim, forma 1 pantera | 2 ave]
static func windows(id: String) -> Array:
	if id != "c1_queda":
		return []
	return [[78, 350, 2]] if cur_choice != 1 else [[78, 200, 2], [200, 350, 1]]


static func morph(id: String, f: float) -> int:
	for w in windows(id):
		if f >= float(w[0]) and f < float(w[1]):
			return int(w[2])
	return 0


static func strike_pulse(id: String, f: float) -> float:
	if id != "c1_queda":
		return 0.0
	var best := 0.0
	var hs: Array = C1_PAN if cur_choice == 1 else C1_AVE
	for h in hs:
		best = maxf(best, clampf(0.55 + (f - float(h)) * 0.012, 0.0, 1.0) if f >= float(h) - 2.0 and f < float(h) + 16.0 else 0.0)
	return best


static func _bump(f: float, hs: Array, pre: float, post: float) -> float:
	var b := 0.0
	for h in hs:
		var hf := float(h)
		if f >= hf - pre and f <= hf:
			b = maxf(b, _ss((f - (hf - pre)) / pre))
		elif f > hf and f <= hf + post:
			b = maxf(b, 1.0 - _ss((f - hf) / post))
	return b


static func _c1_att_off(f: float, dir: int) -> Vector3:
	var d := float(dir)
	var gap := 1.4
	var y := 0.0
	var x := 0.0
	if f < 78.0:
		var u := _r(f, 0.0, 78.0)
		y = 1.2 + 5.8 * (1.0 - u * u)            # queda acelerada
		x = d * 0.25 * sin(f * 0.17)             # se debatendo
	elif f < 140.0:
		y = lerpf(1.2, 2.3, _ss(_r(f, 78.0, 140.0)))
	elif f < 204.0:
		y = 2.3 + 0.1 * sin(f * 0.25)             # paira esperando a escolha
	elif f < 350.0:
		if cur_choice == 1:
			var k := _ss(_r(f, 204.0, 218.0))
			y = lerpf(2.3, 0.0, k)                 # salta e pousa como pantera
			x = d * gap * 0.75 * k
		else:
			var b := _bump(f, C1_AVE, 24.0, 16.0)
			y = 2.3 - 1.2 * b
			x = d * gap * 0.9 * b
	else:
		var k2 := _ss(_r(f, 350.0, 372.0))
		y = lerpf(1.1 if cur_choice != 1 else 0.0, 0.0, k2)
		x = d * gap * 0.8 * (1.0 - k2)
	return Vector3(x, y, 0.0)


static func _c1_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var off := Vector3.ZERO
	var pose: Dictionary
	if role == "attacker":
		off = _c1_att_off(f, dir)
		if f < 78.0:
			pose = A.sample("hit_heavy", 0.35 + 0.12 * sin(f * 0.4), 0.0, style, inf)   # pânico
		elif f < 204.0:
			pose = A.sample("air", 0.5, t, style, inf)
		elif f < 350.0:
			var hs: Array = C1_PAN if cur_choice == 1 else C1_AVE
			var ph := 0.0
			for h in hs:
				if f >= float(h) - 4.0:
					ph = clampf((f - (float(h) - 4.0)) / 18.0, 0.0, 1.0)
			pose = A.sample("light" if cur_choice == 1 else "air", ph, t, style, inf)
		else:
			pose = A.sample("idle", 0.0, t, style, inf)
		return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}
	# vítima: olha para cima, congela na escolha e reage a cada golpe
	var hs2: Array = C1_PAN if cur_choice == 1 else C1_AVE
	var last := -999.0
	var n := 0
	for h in hs2:
		if f >= float(h):
			last = float(h)
			n += 1
	if f < 204.0:
		pose = A.sample("block_stand", 0.5, 0.0, style, inf)
	elif f < 345.0 and last > 0.0 and f - last < 20.0:
		pose = A.sample("hit_light", clampf((f - last) / 20.0, 0.0, 1.0), 0.0, style, inf)
	elif f < 345.0:
		pose = A.sample("block_stand", 0.5, 0.0, style, inf)
	else:
		var k := _r(f, 345.0, N1 - 20.0)
		pose = A.sample("hit_heavy", lerpf(0.3, 1.0, k), 0.0, style, inf)
		off.x = dir * 2.0 * _ss(minf(k * 1.4, 1.0))
		off.y = 0.8 * sin(minf(k * 1.4, 1.0) * PI)
	if f < 345.0:
		off.x = dir * 0.07 * float(n)   # empurrado a cada golpe
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _c1_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 0.0, 30.0))
	var sky := 0.45 * on
	sky = lerpf(sky, 0.85, _ss(_r(f, 60.0, 140.0)))
	if f >= 350.0:
		sky = lerpf(0.85, 0.0, _ss(_r(f, 350.0, N1 - 4.0)))
	var dark := 0.18 * on
	if f >= 120.0 and f < 204.0:
		dark = lerpf(0.18, 0.42, _ss(_r(f, 120.0, 150.0)))   # a escolha: o mundo escurece em volta
	elif f >= 204.0 and f < 340.0:
		dark = lerpf(0.42, 0.12, _ss(_r(f, 204.0, 230.0)))
	elif f >= 340.0:
		dark = lerpf(0.12, 0.0, _ss(_r(f, 345.0, N1 - 4.0)))
	var flash := 0.0
	if f >= 76.0 and f < 90.0:
		flash = 0.55 * (1.0 - _r(f, 76.0, 90.0))
	if f >= 345.0 and f < 358.0:
		flash = 0.7 * (1.0 - _r(f, 345.0, 358.0))
	if f >= 200.0 and f < 210.0:
		flash = maxf(flash, 0.4 * (1.0 - _r(f, 200.0, 210.0)))
	return {"dark": dark, "flash": flash, "gold": 0.0, "sky": sky, "tint": Color(1.0, 0.8, 0.3, 0.12 * on)}


static func _c1_fx(f: int, vfx, a_x: float, d_x: float, dir: int) -> void:
	var ff := float(f)
	var ao := _c1_att_off(ff, dir)
	var ap := Vector3(a_x + ao.x, 1.2 + ao.y, 0.4)
	if f < 78 and f % 2 == 0:
		vfx.glow_fx(ap + Vector3(randf_range(-0.2, 0.2), 0.5, 0.0), "star_04", GOLD_C, 0.22, 12, 1.2)    # queda: faíscas e vento
		vfx.puff(ap + Vector3(0, 0.6, 0.0), Color(1, 0.95, 0.85, 0.25), 0.2, 0.7, 14, 0.04)
	if f == 78:                                                           # o medo vira coragem
		vfx.flare(ap, Color(1, 0.9, 0.55, 1), 3.0, 16)
		vfx.ring(ap, GOLD_C, 0.3, 4.0, 22, true)
		vfx.burst(ap, GOLD_C, 34, 0.3, 28, 0.08)
	if f >= 140 and f < 200 and f % 10 == 0:                              # janela de escolha: dois anéis (Pantera e Águia)
		vfx.ring(ap, Color(0.85, 0.55, 1.0, 0.9), 0.5, 1.4, 22, true)
		vfx.ring(ap, GOLD_C, 0.5, 2.0, 22, true)
	if f == 200:
		vfx.flare(ap, Color(1, 0.9, 0.6, 1), 3.4, 14)
		vfx.ring(ap, Color(1, 0.95, 0.8, 1), 0.4, 5.0, 20, true)
	if f >= 204 and f < 350 and f % 3 == 0:                               # rastro da fera
		vfx.glow_fx(ap, "flare_01", GOLD_C if cur_choice != 1 else Color(0.8, 0.5, 1.0, 0.9), 0.5, 8, 1.1)
	if f == 345:
		vfx.ring(Vector3(d_x, 1.2, 0.5), GOLD_C, 0.3, 7.0, 26, true)
		vfx.burst(Vector3(d_x, 1.2, 0.5), GOLD_C, 40, 0.4, 28, 0.1)


static func _c1_hit(fx: String, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "caesar")
		return
	if fx == "claw":
		vfx.slash_arc(p, Color(0.85, 0.55, 1.0, 0.95), float([-40, 30, -70, 55, -20][randi() % 5]), 1.6, 40, dir)
		vfx.impact(p, "hit", dir, false, "caesar")
		return
	vfx.burst(p, GOLD_C, 12, 0.14, 16, 0.06)                              # mergulho da águia
	vfx.ring(p, GOLD_C, 0.3, 2.2, 16, true)
	vfx.impact(p, "hit", dir, false, "caesar")


# ============================================================================ p1_fio: "Desconexão Astral: O Fio de Prata" (Penélope)
## Cena do livro (linhas ~10921, 10620, 10882): Penélope projeta a alma, o CORPO fica parado enquanto o fio de prata
## se estica e oscila; correntes viram tentáculos; a energia escura "rasteja" pelo fio tentando alcançá-la; o que ela
## sofre lá é agonia. Aqui: o corpo fica imóvel e vazio, uma alma luminosa sai do peito e leva o alvo para o plano astral
## ("tempo duplo": ~5 s no jogo, 1 minuto lá — contador na tela), o fio é desenhado de verdade (oscila), correntes
## golpeiam em grupo e a escuridão sobe pelo fio até quase pegar o corpo dela; ela puxa — o fio estala — golpe final. [C] cena; [O] montagem.
const SILV := Color(0.82, 0.9, 1.0, 0.95)
const STEEL := Color(0.62, 0.66, 0.78, 0.95)
const DARKV := Color(0.32, 0.1, 0.5, 0.9)
## A cena foi pensada em 380 quadros; o jogo a roda comprimida (KP) para durar ~5 s (+abertura e pausas de impacto = uns 7 s).
const KP := 380.0 / 300.0
const N_P1 := 380
const P1_HITS := [130, 170, 210, 250]
const P1_FINAL := 340
const CAM_P1 := [
	[0, [0.9, 1.4, 3.4], [-0.6, 1.4, 0], 24, 0, 0],          # ela fecha os olhos
	[42, [0.0, 1.5, 6.2], [0.5, 1.5, 0], 30, 0, 1],          # corte: plano astral, a alma sai
	[100, [0.3, 1.9, 5.2], [0.7, 1.6, 0], 28, 0, 0],
	[126, [-0.6, 1.3, 3.6], [0.8, 1.2, 0], 22, 0, 0],
	[166, [0.7, 1.7, 3.8], [0.8, 1.3, 0], 22, 0, 0],
	[206, [-0.5, 1.2, 3.4], [0.8, 1.2, 0], 22, 0, 0],
	[246, [0.5, 1.6, 4.4], [0.6, 1.4, 0], 24, 0, 0],
	[290, [0.0, 1.5, 7.0], [0.0, 1.4, 0], 32, 0, 1],         # corte: o fio inteiro, a escuridão subindo
	[318, [-0.3, 1.45, 2.8], [-1.9, 1.4, 0], 18, 0, 1],      # corte: o corpo dela, quase alcançado
	[338, [1.0, 1.2, 2.8], [0.8, 1.2, 0], 18, 0, 1],         # corte: puxão final
	[366, [-0.6, 1.3, 6.4], [0.3, 1.1, 0], 32, 0, 1],
	[380, [-0.6, 1.3, 6.6], [0.3, 1.1, 0], 32, 0, 0],
]


static func _p1_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var off := Vector3.ZERO
	var d := float(dir)
	var pose: Dictionary
	if role == "attacker":
		if f < 40.0:
			pose = A.sample("sp_aura_read", lerpf(0.0, 0.6, _r(f, 0.0, 40.0)), t, style, inf)    # concentra-se
		elif f < float(P1_FINAL) - 22.0:
			pose = A.sample("idle", 0.0, t, style, inf)                                         # corpo vazio, parado
			off.y = -0.02 * _ss(_r(f, 40.0, 60.0))
		elif f < float(P1_FINAL) + 6.0:
			pose = A.sample("sp_aura_read", lerpf(0.6, 1.0, _r(f, float(P1_FINAL) - 22.0, float(P1_FINAL))), t, style, inf)   # puxa o fio
			off.x = -d * 0.12 * _ss(_r(f, float(P1_FINAL) - 22.0, float(P1_FINAL)))
		else:
			pose = A.sample("hit_light", lerpf(0.2, 0.9, _r(f, float(P1_FINAL) + 6.0, float(P1_FINAL) + 40.0)), t, style, inf)   # a alma volta: exausta
			off.x = -d * 0.12 * (1.0 - _ss(_r(f, float(P1_FINAL) + 6.0, float(P1_FINAL) + 30.0)))
	else:
		if f < 40.0:
			pose = A.sample("block_stand", 0.5, 0.0, style, inf)
		elif f < float(P1_FINAL):
			# arrastado ao plano astral: flutua, preso pelas correntes, e se contorce a cada golpe
			var lift := _ss(_r(f, 40.0, 110.0))
			var fl := _bump(f, P1_HITS, 12.0, 14.0)
			pose = A.sample("hit_heavy", 0.35 + 0.25 * fl, 0.0, style, inf)
			off.y = 0.75 * lift + 0.06 * sin(f * 0.07)
			off.x = -d * 0.35 * fl
		else:
			var k := _r(f, float(P1_FINAL), float(N_P1) - 20.0)
			pose = A.sample("hit_heavy", lerpf(0.3, 1.0, k), 0.0, style, inf)
			off.x = d * 2.0 * _ss(minf(k * 1.4, 1.0))
			off.y = 0.75 * (1.0 - _ss(_r(f, float(P1_FINAL), float(P1_FINAL) + 14.0))) + 0.5 * sin(minf(k * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _p1_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 34.0, 52.0)) * (1.0 - _ss(_r(f, float(P1_FINAL) + 2.0, float(P1_FINAL) + 30.0)))
	var dark := 0.1 * _ss(_r(f, 0.0, 30.0)) + 0.45 * on
	dark = lerpf(dark, 0.7, _ss(_r(f, 290.0, 330.0)) * on)   # a escuridão sobe
	var w := {"dark": dark, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(0.5, 0.65, 1.0, 0.3 * on)
	if f >= float(P1_FINAL) and f < float(P1_FINAL) + 14.0:
		w["flash"] = 0.9 * (1.0 - _r(f, float(P1_FINAL), float(P1_FINAL) + 14.0))
	if f >= 60.0 and f < float(P1_FINAL) - 14.0:
		var secs := int(_r(f, 60.0, float(P1_FINAL) - 14.0) * 60.0)
		w["caption"] = "PLANO ASTRAL    0:%02d" % secs
	return w


## posição da alma: sai do peito, voa até o alvo e fica orbitando
static func _p1_soul(f: float, a_x: float, d_x: float, dir: int, vic_y: float) -> Vector3:
	var d := float(dir)
	var chest := Vector3(a_x, 1.35, 0.3)
	var far := Vector3(d_x + d * (0.9 + 0.3 * sin(f * 0.05)), 2.0 + 0.3 * vic_y + 0.2 * sin(f * 0.09), 0.6 + 0.3 * sin(f * 0.04))
	var e := _ss(_r(f, 40.0, 100.0))
	if f >= float(P1_FINAL) - 22.0:
		e = 1.0 - _ss(_r(f, float(P1_FINAL) - 22.0, float(P1_FINAL)))   # puxão: a alma volta ao corpo
	return chest.lerp(far, e)


static func _p1_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var ff := float(f)
	var d := float(dir)
	var vy := vic_off.y
	var chest := Vector3(a_x, 1.35, 0.3)
	var tgt := Vector3(d_x, 1.15 + vy, 0.4)
	if f < 40:
		if f % 6 == 0:
			vfx.ring(chest, SILV, 0.1, 0.9, 16, true)
		return
	if f >= P1_FINAL + 14:
		return
	var soul := _p1_soul(ff, a_x, d_x, dir, vy)
	# a alma: núcleo e halo; no começo ainda "sai" do peito
	vfx.glow_fx(soul, "flare_01", Color(1, 1, 1, 1), 0.9, 3, 1.6)
	vfx.glow_fx(soul, "flare_01", SILV, 1.9, 3, 1.2)
	if f % 3 == 0:
		vfx.glow_fx(soul + Vector3(0, -0.45, 0), "star_04", SILV, 0.3, 12, 1.0)    # restos de luz do corpo astral
		vfx.glow_fx(soul + Vector3(0, 0.3, 0), "star_04", SILV, 0.22, 12, 1.0)
	# o fio de prata: oscila; mais tenso (menos folga) conforme a cena avança
	var pts := 18
	var tension := _ss(_r(ff, 250.0, 330.0))
	for i in pts + 1:
		var u := float(i) / float(pts)
		var p := chest.lerp(soul, u)
		var sag := (1.0 - tension) * 0.3 + 0.08
		p.y += sin(u * PI) * (-sag + 0.14 * sin(ff * 0.17 - u * 9.0))
		p.z += 0.12 * sin(ff * 0.13 + u * 7.0) * sin(u * PI)
		vfx.glow_fx(p, "flare_01", SILV if f < 290 else SILV.lerp(Color(1, 0.7, 0.8, 0.95), tension), 0.24, 2, 1.5)
	# a energia escura rasteja pelo fio, do alvo até o corpo dela (cada vez mais rápida)
	if f >= 100 and f < P1_FINAL - 6:
		var speed := lerpf(0.011, 0.03, _ss(_r(ff, 100.0, 330.0)))
		for k in 3:
			var u2 := 1.0 - fposmod(ff * speed + float(k) / 3.0, 1.0)
			if f >= 290:
				u2 = lerpf(u2, 0.06, _ss(_r(ff, 290.0, 332.0)) * 0.9)   # quase alcança o corpo
			var q := chest.lerp(soul, u2)
			vfx.glow_fx(q, "flare_01", DARKV, 0.7, 3, 1.6)
			if f % 4 == 0:
				vfx.puff(q, Color(0.12, 0.04, 0.2, 0.55), 0.14, 0.5, 18, 0.01)
	# correntes-tentáculos: três por golpe, saem da alma e se enrolam no alvo
	for h in P1_HITS:
		var st: int = int(h) - 24
		if f >= st and f <= int(h) + 10:
			var prog := _ss(_r(ff, float(st), float(h)))
			for k in 3:
				var ang := float(k) * 2.094 + float(h) * 0.7
				var base := soul
				var steps := 14
				for j in steps:
					var u3 := float(j) / float(steps - 1)
					if u3 > prog:
						break
					var q2 := base.lerp(tgt, u3)
					var bulge := 0.9 * sin(u3 * PI) * (1.0 - 0.7 * prog)
					q2 += Vector3(cos(ang) * 0.35, sin(ang) * bulge, sin(ang * 1.3) * 0.5 * sin(u3 * PI))
					q2 += Vector3(0, 0.12 * sin(ff * 0.4 + float(j)), 0)
					vfx.glow_fx(q2, "flare_01", STEEL, 0.28, 2, 1.4)
	# correntes que "reaparecem": entre golpes, argolas que se dissipam em volta do alvo
	if f >= 110 and f < P1_FINAL - 22 and f % 9 == 0:
		var a2 := ff * 0.35
		vfx.ring(Vector3(d_x, 0.6 + vy + 0.4 * sin(a2), 0.3), STEEL, 0.5, 1.0, 12, true)
	if f == P1_FINAL - 1:
		vfx.flare(chest, Color(1, 1, 1, 1), 3.5, 12)     # a alma volta ao corpo
		vfx.ring(chest, SILV, 0.2, 3.0, 24, true)
	if f == P1_FINAL:
		vfx.burst(soul, SILV, 30, 0.45, 26, 0.09)         # o fio estala


static func _p1_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "penelope")
		vfx.ring(p, Color(1, 1, 1, 0.95), 0.3, 6.0, 22, true)
		vfx.ring(Vector3(v_x, 0.1, 0.1), SILV, 0.4, 8.0, 30)
		vfx.flare(p, Color(1.0, 0.97, 0.95, 1.0), 4.0, 14)
		vfx.burst(p, SILV, 24, 0.4, 24, 0.08)
		return
	vfx.slash_arc(p, STEEL, float(((f / 7) * 53) % 140) - 70.0, 1.0, 16, dir)
	vfx.burst(p, STEEL, 12, 0.16, 18, 0.07)
	vfx.ring(p, SILV, 0.2, 2.0, 16, true)
	vfx.impact(p, "heavy", dir, true, "penelope")


# ============================================================================ d1_invisivel: "Invisível" (Dan)
## Cena do livro (~16282): Dan bebe a poção de invisibilidade e soca "com a velocidade da invisibilidade" até o efeito
## acabar; o inimigo tenta ler o padrão e o agarra pelos pulsos quando a poção passa. Aqui: Dan bebe, SOME da tela (só
## poeira dos passos, distorção no ar e os impactos, vindos de lados e alturas diferentes); quando o efeito falha ele
## pisca e o ALVO tem uma janela (f205-245) para apertar um ataque e agarrá-lo pelos pulsos. Se agarrar, o golpe final
## vira só um aperto de pulso (12); se não, Dan reaparece com o golpe final (55). [C] cena; [A] janela de agarrão; [O] montagem.
const D1_HITS := [70, 90, 110, 130, 150, 170]
const D1_SIDES := [1.0, -1.0, 1.0, -1.0, 1.0, -1.0]
const D1_HEIGHTS := [1.2, 1.0, 2.0, 0.5, 1.9, 1.2]
const D1_VANISH := 44
const D1_WIN := [205, 245]
const D1_FINAL := 262
const PUFF := Color(0.75, 0.78, 0.85, 0.55)
const CAM_D1 := [
	[0, [0.5, 1.5, 2.8], [-1.4, 1.5, 0], 22, 0, 0],
	[34, [0.3, 1.55, 2.4], [-1.5, 1.6, 0], 18, 0, 1],       # o frasco
	[46, [0.0, 1.7, 6.0], [0.3, 1.3, 0], 30, 0, 1],         # ele some
	[62, [-1.3, 1.4, 3.6], [1.2, 1.2, 0], 24, 0, 1],
	[84, [1.4, 1.5, 3.4], [1.2, 1.2, 0], 24, 0, 1],
	[104, [-0.8, 1.2, 3.2], [1.2, 1.2, 0], 22, 6, 1],
	[124, [1.0, 1.8, 3.8], [1.0, 1.2, 0], 24, -6, 1],
	[144, [-1.4, 1.3, 3.4], [1.2, 1.2, 0], 22, 0, 1],
	[164, [0.0, 2.2, 4.6], [1.2, 1.0, 0], 26, 0, 1],
	[198, [0.8, 1.5, 2.6], [2.0, 1.5, 0], 18, 0, 1],        # o rosto do alvo: ele lê o padrão
	[246, [0.0, 1.5, 5.0], [0.5, 1.2, 0], 26, 0, 1],
	[262, [-0.4, 1.3, 3.0], [1.2, 1.2, 0], 20, 0, 1],
	[290, [-0.4, 1.5, 6.0], [0.4, 1.2, 0], 30, 0, 0],
	[300, [-0.4, 1.5, 6.0], [0.4, 1.2, 0], 30, 0, 0],
]


static func _d1_side(i: int) -> float:
	return D1_SIDES[clampi(i, 0, D1_SIDES.size() - 1)]


static func _d1_idx(f: float) -> int:
	return clampi(int(floor((f - 70.0 + 10.0) / 20.0)), 0, 5)   # qual golpe está "ativo" (alterna os lados)


static func _d1_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	var face := 0
	var caught: bool = cur_choice == 2
	if role == "attacker":
		if f < float(D1_VANISH):
			pose = A.sample("sp_aura_read", lerpf(0.0, 0.7, _r(f, 0.0, 40.0)), t, style, inf)      # bebe a poção
		elif f < float(D1_WIN[1]) and not (caught and f >= float(D1_WIN[0])):
			pose = A.sample("medium", fposmod(f * 0.07, 1.0), t, style, inf)
			var i := _d1_idx(f)
			var near := _bump(f, D1_HITS, 8.0, 6.0)
			off.x = d * (1.1 + _d1_side(i) * d * 1.5 * (1.0 - near * 0.6))   # ao redor do alvo (invisível, só a posição importa para os pés)
		elif not caught:
			var k := _r(f, float(D1_WIN[1]), float(D1_FINAL))
			pose = A.sample("heavy", clampf(k, 0.0, 1.0), t, style, inf)
			off.x = d * (0.5 + 0.5 * _ss(k))
			if f > float(D1_FINAL) + 6.0:
				pose = A.sample("heavy", 1.0, t, style, inf)
		else:
			# agarrado pelos pulsos: pendurado diante do alvo, depois é jogado de volta
			var kk := _r(f, float(D1_WIN[1]), float(D1_FINAL) + 6.0)
			pose = A.sample("hit_light", 0.5 + 0.3 * kk, t, style, inf)
			off.x = d * 0.7
			off.y = 0.25
			var thr := _ss(_r(f, float(D1_FINAL) + 6.0, 292.0))
			off.x = d * (0.7 - 2.2 * thr)
			off.y = 0.25 * (1.0 - thr)
	else:
		if f < float(D1_VANISH):
			pose = A.sample("block_stand", 0.5, 0.0, style, inf)
		elif f < float(D1_WIN[0]):
			var i2 := _d1_idx(f)
			var fl := _bump(f, D1_HITS, 6.0, 8.0)
			pose = A.sample("hit_light" if fl > 0.2 else "block_stand", 0.4 + 0.3 * fl, 0.0, style, inf)
			off.x = -d * 0.28 * fl * _d1_side(i2) * d
			off.y = 0.15 * fl * (1.0 if D1_HEIGHTS[i2] < 1.4 else 0.0)
			face = int(-d * (1.0 if i2 % 2 == 0 else -1.0))   # vira a cabeça para onde sentiu o golpe
		elif f < float(D1_WIN[1]) and not caught:
			pose = A.sample("block_stand", 0.85, 0.0, style, inf)                  # lendo o padrão
			face = int(d)
		elif caught:
			var kc := _r(f, float(D1_WIN[1]), float(D1_FINAL) + 6.0)
			pose = A.sample("sp_aura_read" if f < float(D1_FINAL) + 6.0 else "block_stand", 0.9, 0.0, style, inf)
			off.x = 0.0
			face = int(d)
		else:
			var kf := _r(f, float(D1_FINAL), 296.0)
			if f < float(D1_FINAL):
				pose = A.sample("block_stand", 0.6, 0.0, style, inf)
			else:
				pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
				off.x = d * 1.8 * _ss(minf(kf * 1.4, 1.0))
				off.y = 0.9 * sin(minf(kf * 1.5, 1.0) * PI)
	return {"pose": pose, "off": off, "face": face, "yaw": 0.0}


static func _d1_world(f: float) -> Dictionary:
	var invisible := f >= float(D1_VANISH) and f < float(D1_WIN[0]) + 1.0
	var w := {"dark": 0.12, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	if invisible:
		w["dark"] = 0.3
		w["tint"] = Color(0.6, 0.75, 1.0, 0.12)
	if f >= float(D1_VANISH) and f < float(D1_VANISH) + 8.0:
		w["flash"] = 0.6 * (1.0 - _r(f, float(D1_VANISH), float(D1_VANISH) + 8.0))
	# Dan some; no fim da poção ele pisca e depois reaparece
	var hide := f >= float(D1_VANISH) + 2.0 and f < float(D1_WIN[1]) and not (cur_choice == 2 and f >= float(D1_WIN[0]))
	if f >= float(D1_WIN[0]) and f < float(D1_WIN[1]) and cur_choice != 2:
		hide = (int(f) % 7) > 2                      # pisca: o efeito está falhando
	w["att_hide"] = hide
	if f >= float(D1_FINAL) and f < float(D1_FINAL) + 10.0:
		w["flash"] = maxf(float(w["flash"]), 0.5 * (1.0 - _r(f, float(D1_FINAL), float(D1_FINAL) + 10.0)))
	# janela de agarrão
	if f >= float(D1_WIN[0]) - 6.0 and f < float(D1_WIN[1]) and cur_choice == 0:
		var left := int(float(D1_WIN[1]) - f)
		w["caption"] = "AGARRE-O!   [qualquer ataque]\n%s" % "▮".repeat(clampi(left / 3, 0, 14))
	elif f >= float(D1_WIN[0]) and f < float(D1_FINAL) + 26.0 and cur_choice != 0:
		w["caption"] = "AGARROU O PRÍNCIPE!" if cur_choice == 2 else "NÃO VIU VINDO!"
	return w


static func _d1_src(i: int, d_x: float, dir: int) -> Vector3:
	var d := float(dir)
	return Vector3(d_x + _d1_side(i) * d * 1.5 * -1.0, D1_HEIGHTS[clampi(i, 0, 5)], 0.3)


static func _d1_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var ff := float(f)
	var d := float(dir)
	if f >= 26 and f <= 40 and f % 3 == 0:
		vfx.glow_fx(Vector3(a_x + d * 0.25, 1.5, 0.3), "flare_01", Color(0.6, 0.95, 1.0, 1), 0.5, 6, 1.2)   # o frasco brilha
	if f == D1_VANISH:
		vfx.ring(Vector3(a_x, 1.1, 0.2), Color(0.75, 0.9, 1.0, 0.9), 0.2, 3.0, 20, true)
		vfx.burst(Vector3(a_x, 1.2, 0.2), Color(0.75, 0.9, 1.0, 1), 30, 0.35, 28, 0.08)
		vfx.flare(Vector3(a_x, 1.2, 0.2), Color(1, 1, 1, 1), 3.0, 8)
	# corrida invisível: poeira e distorção no caminho até cada golpe
	for i in 6:
		var hf: int = int(D1_HITS[i])
		if f >= hf - 9 and f < hf:
			var u := _ss(float(f - (hf - 9)) / 9.0)
			var s := _d1_side(i)
			var x := d_x - s * d * lerpf(3.2, 1.5, u)
			vfx.puff(Vector3(x, 0.08, 0.3), PUFF, 0.12, 0.3, 14, 0.01)
			vfx.ring(Vector3(x, 1.2, 0.3), Color(0.85, 0.92, 1.0, 0.25), 0.3, 0.7, 6, true)    # o ar distorce onde ele passa
		if f > hf and f <= hf + 6:
			var src := _d1_src(i, d_x, dir)
			vfx.ring(Vector3(src.x, src.y, 0.3), Color(0.85, 0.92, 1.0, 0.2), 0.3, 0.9, 8, true)
	# a poção falha: faíscas aleatórias e os 6 pontos de onde ele atacou aparecem como "padrão" que o alvo lê
	if f >= D1_WIN[0] and f < D1_WIN[1]:
		if f % 4 == 0:
			for i in 6:
				var sp := _d1_src(i, d_x, dir)
				vfx.glow_fx(Vector3(sp.x, sp.y, 0.3), "flare_01", Color(0.75, 0.9, 1.0, 0.8), 0.28, 6, 1.1)
		if f % 5 == 0:
			vfx.burst(Vector3(a_x + d * (1.1 + sin(ff) * 0.5), 1.1, 0.3), Color(0.8, 0.95, 1.0, 1), 8, 0.2, 10, 0.05)
	if f == D1_WIN[1]:
		vfx.ring(Vector3(d_x - d * 0.9, 1.1, 0.3), Color(0.9, 0.98, 1.0, 0.95), 0.2, 3.5, 16, true)     # reaparece


static func _d1_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var d := float(dir)
	if fx == "punch":
		var i := clampi((f - 70) / 20, 0, 5)
		var src := _d1_src(i, v_x, dir)
		var p := Vector3(v_x, 0.9 + vic_y + 0.4 * (D1_HEIGHTS[i] - 0.9), 0.5)
		vfx.impact(p, "heavy" if i % 2 == 1 else "light", int(-_d1_side(i) * d * -1.0), true, "dan")
		vfx.burst(p, Color(0.85, 0.93, 1.0, 1), 10, 0.28, 12, 0.06)
		vfx.slash_arc(p, Color(0.85, 0.93, 1.0, 0.9), float(i * 47 % 120) - 60.0, 0.9, 12, int(-_d1_side(i) * d))
		vfx.ring(p, Color(0.85, 0.93, 1.0, 0.5), 0.2, 1.2, 10, true)
		return
	var q := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "catch":
		vfx.ring(q, Color(1.0, 0.85, 0.4, 0.95), 0.2, 2.5, 16, true)
		vfx.burst(q, Color(1.0, 0.9, 0.5, 1), 18, 0.25, 18, 0.07)
		vfx.impact(q, "light", dir, false, "dan")
		return
	vfx.impact(q, "heavy", dir, true, "dan")
	vfx.ring(q, Color(1, 1, 1, 0.95), 0.3, 5.0, 20, true)
	vfx.flare(q, Color(1.0, 0.97, 0.95, 1.0), 3.5, 12)
	vfx.burst(q, Color(0.85, 0.93, 1.0, 1), 24, 0.4, 22, 0.08)


# ============================================================================ m1_figuras: "Figuras de Névoa" (Marie)
## Cena do livro (~1321-1344, 10882): Marie faz FIGURAS DE NÉVOA (cópias dela e do alvo); o oponente gasta golpes nelas;
## ela surge ao lado e corta com Dagnus; no fim ESTALA OS DEDOS e a névoa pendura o alvo no cenário. [C] cena; [O] montagem.
const M1_SWINGS := [76, 104, 128]
const M1_SLASHES := [158, 172, 186, 200]
const M1_BIND := 236
const M1_FINAL := 270
const MIST := Color(0.85, 0.12, 0.25, 0.22)
const MIST2 := Color(0.4, 0.04, 0.2, 0.3)
const CAM_M1 := [
	[0, [0.6, 1.5, 3.2], [-1.2, 1.5, 0], 24, 0, 0],
	[34, [0.0, 1.6, 5.4], [0.4, 1.2, 0], 30, 0, 1],        # a névoa vira figuras
	[64, [-1.0, 1.4, 3.8], [0.8, 1.3, 0], 24, 0, 1],
	[100, [1.0, 1.5, 3.8], [0.8, 1.2, 0], 24, 0, 1],
	[126, [0.0, 1.9, 4.8], [0.8, 1.2, 0], 26, 0, 1],
	[146, [-0.6, 1.3, 3.0], [1.0, 1.2, 0], 20, 0, 1],      # Marie surge
	[168, [0.9, 1.4, 3.2], [1.0, 1.2, 0], 22, 0, 1],
	[194, [-0.8, 1.2, 3.0], [1.0, 1.2, 0], 20, 0, 1],
	[212, [0.0, 1.5, 4.4], [0.0, 1.3, 0], 24, 0, 1],       # a mão se ergue
	[232, [0.0, 2.0, 5.8], [0.8, 1.6, 0], 28, 0, 1],       # estalo: pendurado na parede
	[266, [0.5, 1.3, 3.0], [1.0, 1.3, 0], 20, 0, 1],
	[284, [-0.4, 1.4, 6.0], [0.4, 1.2, 0], 30, 0, 0],
	[300, [-0.4, 1.4, 6.0], [0.4, 1.2, 0], 30, 0, 0],
]


## posições (relativas ao alvo) das figuras de névoa: lado e profundidade
static func _m1_fig_x(i: int, d_x: float, dir: int) -> float:
	var d := float(dir)
	return d_x + d * [-1.35, 1.4, -0.85][clampi(i, 0, 2)]


static func _m1_dissolved(i: int, f: float) -> float:
	return clampf((f - float(M1_SWINGS[clampi(i, 0, 2)])) / 14.0, 0.0, 1.0)


static func _m1_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	var face := 0
	if role == "attacker":
		if f < 34.0:
			pose = A.sample("sp_aura_read", lerpf(0.0, 0.8, _r(f, 0.0, 34.0)), t, style, inf)     # ergue a mão, a névoa sobe
		elif f < 148.0:
			pose = A.sample("sp_aura_read", 0.8, t, style, inf)                                  # (escondida na névoa)
		elif f < float(M1_BIND) - 18.0:
			# surge ao lado do alvo e corta de lados alternados
			var k := 0
			for i in M1_SLASHES.size():
				if f >= float(M1_SLASHES[i]) - 8.0:
					k = i
			var sl := _bump(f, M1_SLASHES, 8.0, 7.0)
			pose = A.sample("light" if k % 2 == 0 else "medium", clampf(1.0 - sl * 0.6, 0.0, 1.0), t, style, inf)
			var side := 1.0 if k % 2 == 0 else -1.0
			off.x = d * (1.2 - side * 0.75 * d * d)
			face = int(d * side * -1.0 * d) if false else int(-d) * (1 if k % 2 == 0 else -1) * -1
			face = int(d) if k % 2 == 0 else int(-d)
		elif f < float(M1_FINAL) - 10.0:
			pose = A.sample("sp_aura_read", lerpf(0.4, 1.0, _r(f, float(M1_BIND) - 18.0, float(M1_BIND))), t, style, inf)   # ergue a mão e estala
			off.x = d * 0.2
			face = int(d)
		else:
			pose = A.sample("heavy", _r(f, float(M1_FINAL) - 10.0, float(M1_FINAL) + 4.0), t, style, inf)
			off.x = d * 0.6
			face = int(d)
	else:
		if f < 40.0:
			pose = A.sample("block_stand", 0.5, 0.0, style, inf)
		elif f < 150.0:
			# ataca as figuras: cada golpe acerta o ar (a névoa se desfaz) e o desequilibra
			var which := 0
			for i in M1_SWINGS.size():
				if f >= float(M1_SWINGS[i]) - 14.0:
					which = i
			var sw := float(M1_SWINGS[which])
			var u := clampf((f - (sw - 14.0)) / 24.0, 0.0, 1.0)
			var fx := _m1_fig_x(which, 0.0, dir)
			var toward := 1 if fx > 0.0 else -1
			if f >= 64.0 and f < sw + 10.0:
				pose = A.sample("medium", u, 0.0, style, inf)
				face = toward
				off.x = float(toward) * 0.35 * sin(u * PI)
			else:
				pose = A.sample("block_stand", 0.4, 0.0, style, inf)
		elif f < float(M1_BIND):
			var fl := _bump(f, M1_SLASHES, 6.0, 8.0)
			pose = A.sample("hit_light", 0.4 + 0.4 * fl, 0.0, style, inf)
			off.x = -d * 0.3 * fl
			var kk := 0
			for i in M1_SLASHES.size():
				if f >= float(M1_SLASHES[i]) - 8.0:
					kk = i
			face = int(-d) if kk % 2 == 0 else int(d)
		elif f < float(M1_FINAL):
			# a névoa o prende e o PENDURA no cenário
			var up := _ss(_r(f, float(M1_BIND), float(M1_BIND) + 16.0))
			pose = A.sample("hit_heavy", 0.3, 0.0, style, inf)
			off.y = 1.0 * up + 0.04 * sin(f * 0.2)
			off.x = d * 0.4 * up
			face = int(-d)
		else:
			var kf := _r(f, float(M1_FINAL), 296.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
			off.x = d * (0.4 + 1.5 * _ss(minf(kf * 1.4, 1.0)))
			off.y = 1.0 * (1.0 - _ss(minf(kf * 3.0, 1.0)))
	return {"pose": pose, "off": off, "face": face, "yaw": 0.0}


static func _m1_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 8.0, 30.0)) * (1.0 - _ss(_r(f, 284.0, 300.0)))
	var w := {"dark": 0.1 + 0.3 * on, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(1.0, 0.15, 0.25, 0.2 * on)
	w["att_hide"] = f >= 62.0 and f < 148.0
	if f >= 148.0 and f < 158.0:
		w["flash"] = 0.55 * (1.0 - _r(f, 148.0, 158.0))
	if f >= float(M1_BIND) and f < float(M1_BIND) + 10.0:
		w["flash"] = maxf(float(w["flash"]), 0.4 * (1.0 - _r(f, float(M1_BIND), float(M1_BIND) + 10.0)))
	if f >= float(M1_FINAL) and f < float(M1_FINAL) + 12.0:
		w["flash"] = maxf(float(w["flash"]), 0.7 * (1.0 - _r(f, float(M1_FINAL), float(M1_FINAL) + 12.0)))
	return w


## uma figura de névoa em forma humana feita de baforadas; k = 0 Marie, 1 alvo; dis = 0..1 desfazendo-se
static func _m1_figure(vfx, x: float, z: float, f: int, k: int, form: float, dis: float) -> void:
	var col := MIST if k == 0 else MIST2
	var sc := form * (1.0 - dis)
	if sc <= 0.02:
		return
	var sway := 0.05 * sin(float(f) * 0.12 + x)
	var parts := [Vector3(-0.12, 0.3, 0), Vector3(0.12, 0.3, 0), Vector3(-0.1, 0.7, 0), Vector3(0.1, 0.7, 0), Vector3(0, 1.05, 0), Vector3(0, 1.35, 0),
		Vector3(-0.3, 1.25, 0), Vector3(0.3, 1.25, 0), Vector3(0, 1.72, 0)]
	var sizes := [0.28, 0.28, 0.32, 0.32, 0.5, 0.46, 0.24, 0.24, 0.3]
	for i in parts.size():
		var p: Vector3 = parts[i]
		var spread := dis * 1.2
		var rr := float(sizes[i]) * 0.30 * (0.5 + 0.5 * form)
		for j in 3:   # cada parte é um tufo de baforadas pequenas que se mexem: parece névoa, não bolha
			var ja := float(f) * 0.09 + float(i * 7 + j * 13)
			var jit := Vector3(0.09 * sin(ja), 0.09 * cos(ja * 1.3), 0.05 * sin(ja * 0.7)) * (1.0 + 2.0 * dis)
			var pos := Vector3(x + p.x * (1.0 + spread) + sway * p.y, p.y * form + dis * 0.5, z + p.z) + jit
			vfx.puff(pos, col, rr * (0.7 + 0.15 * float(j)), rr * 0.7, 3, 0.0)
	vfx.glow_fx(Vector3(x, 1.72 * form, z), "flare_01", Color(1.0, 0.3, 0.4, 0.8), 0.3 * sc, 3, 1.0)     # olhos/cabeça brilhando


static func _m1_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var ff := float(f)
	var d := float(dir)
	var vy := vic_off.y
	# névoa sobe do chão em volta dela
	if f < 40 and f % 2 == 0:
		for k in 3:
			vfx.puff(Vector3(a_x + d * (float(k) - 1.0) * 0.5, 0.1, 0.3), MIST, 0.4, 0.6, 16, 0.02)
	# figuras: formam-se entre 34 e 64, uma cai a cada golpe
	if f >= 34 and f < 150:
		var form := _ss(_r(ff, 34.0, 64.0))
		for i in 3:
			_m1_figure(vfx, _m1_fig_x(i, d_x, dir), 0.3 + 0.35 * float(i % 2), f, i % 2, form, _m1_dissolved(i, ff))
		# uma quarta figura (a verdadeira Marie) fica oculta: só um brilho a denuncia pouco antes de surgir
		if f >= 132 and f < 148 and f % 3 == 0:
			vfx.glow_fx(Vector3(d_x + d * 0.7, 1.2, 0.3), "flare_01", Color(1, 0.3, 0.4, 1), 0.6, 4, 1.4)
	for i in 3:
		if f == int(M1_SWINGS[i]):
			var x := _m1_fig_x(i, d_x, dir)
			vfx.burst(Vector3(x, 1.1, 0.3), MIST, 36, 0.35, 26, 0.12)
			vfx.ring(Vector3(x, 1.0, 0.3), Color(1.0, 0.2, 0.35, 0.8), 0.2, 2.0, 14, true)
	if f == 148:
		vfx.burst(Vector3(d_x + d * 0.7, 1.1, 0.3), MIST, 40, 0.4, 24, 0.12)
		vfx.flare(Vector3(d_x + d * 0.7, 1.2, 0.3), Color(1.0, 0.5, 0.6, 1), 3.0, 8)
	# lâmina de névoa e o estalo
	if f >= int(M1_BIND) - 18 and f < int(M1_BIND):
		var hand := Vector3(a_x + d * 0.4, 1.6, 0.3)
		vfx.glow_fx(hand, "flare_01", Color(1, 0.8, 0.85, 1), 0.4 + 0.5 * _r(ff, float(M1_BIND) - 18.0, float(M1_BIND)), 3, 1.4)
	if f == M1_BIND:
		vfx.ring(Vector3(a_x + d * 0.4, 1.6, 0.3), Color(1, 0.9, 0.95, 0.95), 0.1, 3.0, 14, true)
		vfx.flare(Vector3(a_x + d * 0.4, 1.6, 0.3), Color(1, 1, 1, 1), 2.5, 6)
	# pendurado: cordas de névoa do teto e do chão até pulsos, tornozelos e cabeça
	if f >= M1_BIND and f < M1_FINAL:
		var grow := _ss(_r(ff, float(M1_BIND), float(M1_BIND) + 12.0))
		var hang := 1.0 * _ss(_r(ff, float(M1_BIND), float(M1_BIND) + 16.0))
		var c := Vector3(d_x + d * 0.4 * hang, 1.2 + vy, 0.3)
		var ends := [Vector3(d_x - 1.8, 3.6, 0.2), Vector3(d_x + 1.8, 3.6, 0.2), Vector3(d_x - 1.4, -0.1, 0.4), Vector3(d_x + 1.6, -0.1, 0.4), Vector3(d_x, 3.8, 0.2)]
		var tips := [c + Vector3(-0.45, 0.35, 0), c + Vector3(0.45, 0.35, 0), c + Vector3(-0.2, -0.9, 0), c + Vector3(0.2, -0.9, 0), c + Vector3(0, 0.7, 0)]
		for r in ends.size():
			var e: Vector3 = ends[r]
			var tp: Vector3 = tips[r]
			for j in 12:
				var u := float(j) / 11.0
				if u > grow:
					break
				var p := e.lerp(tp, u)
				p.x += 0.12 * sin(ff * 0.2 + u * 8.0 + float(r))
				vfx.puff(p, MIST, 0.16, 0.05, 3, 0.0)
				vfx.glow_fx(p, "flare_01", Color(1.0, 0.25, 0.4, 0.8), 0.14, 2, 1.0)
	if f == M1_FINAL:
		vfx.burst(Vector3(d_x + d * 0.4, 1.4, 0.3), MIST, 50, 0.5, 26, 0.14)


static func _m1_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var d := float(dir)
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "slash":
		var i := clampi((f - 158) / 14, 0, 3)
		var side := 1 if i % 2 == 0 else -1
		vfx.slash_arc(p, Color(1.0, 0.3, 0.45, 1), float(i * 53 % 100) - 50.0, 1.3, 14, int(d) * side)
		vfx.impact(p, "heavy" if i == 3 else "light", int(d) * side, true, "marie")
		vfx.burst(p, MIST, 14, 0.25, 16, 0.08)
		return
	if fx == "bind":
		vfx.ring(p, Color(1, 0.3, 0.45, 0.9), 0.3, 3.5, 18, true)
		vfx.burst(p, MIST, 30, 0.35, 22, 0.1)
		vfx.impact(p, "heavy", dir, true, "marie")
		return
	vfx.impact(p, "heavy", dir, true, "marie")
	vfx.slash_arc(p, Color(1.0, 0.35, 0.5, 1), 20.0, 2.0, 18, dir)
	vfx.ring(p, Color(1, 0.9, 0.95, 0.95), 0.3, 6.0, 22, true)
	vfx.flare(p, Color(1.0, 0.6, 0.7, 1.0), 4.0, 12)
	vfx.burst(p, MIST, 36, 0.45, 24, 0.12)


# ============================================================================ h1_runa: "Runa da Fúria" (Hethephéres, contra-ataque)
## Cena do livro (~6030, 7601-7640): a Runa da Fúria faz a lâmina vibrar e o corte atravessa terra, escudo e armadura
## "como papel"; o último golpe fica no ar e só então chega. Aqui (contra-ataque): o golpe do oponente é cortado ao meio,
## o escudo dele se parte, uma coluna de terra é fatiada, a armadura racha, e Heth o atravessa numa investida; o corte
## chega depois que ele já passou. Ao final a GUARDA DO ALVO ESTÁ QUEBRADA (não defende por ~7 s). [C] cena; [A] guarda; [O] montagem.
const H1_HITS := [36, 84, 132, 176]
const H1_FINAL := 230
const H1_DASH := [200, 228]
const RUNE := Color(1.0, 0.55, 0.15, 0.95)
const RUNE2 := Color(1.0, 0.85, 0.5, 0.95)
const SHIELD := Color(0.55, 0.78, 1.0, 0.8)
const EARTH := Color(0.5, 0.36, 0.22, 0.85)
const CAM_H1 := [
	[0, [0.5, 1.4, 3.2], [0.2, 1.3, 0], 26, 0, 0],
	[22, [0.2, 1.3, 2.4], [-1.1, 1.3, 0], 18, 0, 1],        # a runa acende na lâmina
	[36, [-0.8, 1.3, 3.0], [1.0, 1.3, 0], 24, 3, 1],        # o golpe é cortado
	[60, [0.0, 1.2, 3.6], [1.0, 1.3, 0], 24, 0, 1],
	[84, [1.0, 1.5, 3.0], [1.0, 1.3, 0], 22, -3, 1],        # escudo
	[110, [0.0, 0.9, 5.0], [0.9, 1.1, 0], 28, 0, 1],        # coluna de terra
	[132, [-1.0, 1.4, 3.4], [1.0, 1.2, 0], 22, 3, 1],
	[158, [0.5, 1.6, 2.6], [1.2, 1.4, 0], 18, 0, 1],        # armadura
	[190, [0.0, 1.4, 5.8], [0.5, 1.2, 0], 30, 0, 1],
	[204, [-1.8, 1.2, 4.0], [1.2, 1.2, 0], 24, 0, 1],       # investida
	[232, [0.6, 1.3, 3.2], [1.0, 1.3, 0], 22, 0, 1],
	[256, [-0.4, 1.4, 6.4], [0.5, 1.2, 0], 30, 0, 0],
	[300, [-0.4, 1.4, 6.4], [0.5, 1.2, 0], 30, 0, 0],
]


static func _h1_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	var face := 0
	if role == "attacker":
		if f < 20.0:
			pose = A.sample("sp_riposte", lerpf(0.2, 0.6, _r(f, 0.0, 20.0)), t, style, inf)
		elif f < 80.0:
			var u := _bump(f, [36], 14.0, 10.0)
			pose = A.sample("medium", 0.3 + 0.7 * u, t, style, inf) if (f > 24.0 and f < 52.0) else A.sample("sp_riposte", 0.9, t, style, inf)
		elif f < 130.0:
			var u2 := _bump(f, [84], 12.0, 10.0)
			pose = A.sample("light", 0.3 + 0.7 * u2, t, style, inf) if (f > 72.0 and f < 98.0) else A.sample("sp_riposte", 0.9, t, style, inf)
		elif f < 176.0 + 14.0:
			var u3 := _bump(f, [132, 176], 12.0, 10.0)
			pose = A.sample("medium" if f < 150.0 else "light", 0.3 + 0.7 * u3, t, style, inf)
		elif f < float(H1_DASH[0]):
			pose = A.sample("sp_riposte", 0.9, t, style, inf)
		elif f < float(H1_DASH[1]) + 8.0:
			var k := _r(f, float(H1_DASH[0]), float(H1_DASH[1]))
			pose = A.sample("heavy", 0.3 + 0.7 * k, t, style, inf)
			off.x = d * 1.8 * _ss(k)                          # atravessa o alvo e para do outro lado
		else:
			pose = A.sample("sp_riposte", 0.9, t, style, inf)
			off.x = d * 1.8
	else:
		if f < 26.0:
			pose = A.sample("heavy", lerpf(0.0, 0.7, _r(f, 0.0, 26.0)), 0.0, style, inf)        # ataca Heth (é o golpe cortado)
			off.x = -d * 0.0
		elif f < float(H1_HITS[0]) + 14.0:
			pose = A.sample("hit_light", lerpf(0.2, 0.6, _r(f, 36.0, 50.0)), 0.0, style, inf)
			off.x = d * 0.25 * _bump(f, [36], 2.0, 12.0)
		elif f < 130.0:
			var fl := _bump(f, [84], 4.0, 10.0)
			pose = A.sample("hit_light" if fl > 0.3 else "block_stand", 0.5 + 0.3 * fl, 0.0, style, inf)   # ergue a guarda... que se parte
			off.x = d * 0.3 * fl
		elif f < float(H1_DASH[0]):
			var fl2 := _bump(f, [132, 176], 4.0, 10.0)
			pose = A.sample("hit_light", 0.35 + 0.4 * fl2, 0.0, style, inf)
			off.x = d * 0.3 * fl2
			face = int(-d)
		elif f < float(H1_FINAL):
			pose = A.sample("hit_light", 0.5, 0.0, style, inf)                                # o corte ainda no ar: ele nem percebeu
			face = int(-d)
		else:
			var kf := _r(f, float(H1_FINAL), 296.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
			off.x = d * 1.6 * _ss(minf(kf * 1.4, 1.0))
			off.y = 0.8 * sin(minf(kf * 1.5, 1.0) * PI)
	return {"pose": pose, "off": off, "face": face, "yaw": 0.0}


static func _h1_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 4.0, 20.0)) * (1.0 - _ss(_r(f, 262.0, 292.0)))
	var w := {"dark": 0.12 + 0.28 * on, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(1.0, 0.6, 0.2, 0.12 * on)
	if f >= 22.0 and f < 36.0:
		w["dark"] = 0.62                                    # o tempo "prende" quando a runa acende
	for h in H1_HITS:
		if f >= float(h) and f < float(h) + 5.0:
			w["flash"] = maxf(float(w["flash"]), 0.45 * (1.0 - _r(f, float(h), float(h) + 5.0)))
	if f >= float(H1_FINAL) and f < float(H1_FINAL) + 14.0:
		w["flash"] = maxf(float(w["flash"]), 0.95 * (1.0 - _r(f, float(H1_FINAL), float(H1_FINAL) + 14.0)))
	return w


static func _h1_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var ff := float(f)
	var d := float(dir)
	var blade := Vector3(a_x + d * 0.7, 1.25, 0.3)
	var mid := Vector3(lerpf(a_x, d_x, 0.55), 0.0, 0.4)
	# a runa acende e a lâmina vibra
	if f >= 8 and f < 214:
		var k := _ss(_r(ff, 8.0, 26.0))
		vfx.glow_fx(blade, "flare_01", RUNE, 0.5 * k, 3, 1.4)
		if f % 3 == 0:
			vfx.ring(blade, RUNE2, 0.1, 0.45 + 0.1 * sin(ff), 8, true)               # vibração
		if f % 6 == 0 and f < 30:
			vfx.ring(Vector3(a_x, 0.05, 0.3), RUNE, 0.3, 1.8, 16)
	# escudo do alvo (f50-84): disco azul diante dele; vira estilhaços no corte
	if f >= 50 and f < 84:
		var sx := d_x - d * 0.55
		var sa := _ss(_r(ff, 50.0, 62.0))
		vfx.glow_fx(Vector3(sx, 1.2, 0.5), "flare_01", SHIELD, 1.5 * sa, 3, 0.9)
		vfx.ring(Vector3(sx, 1.2, 0.5), SHIELD, 0.7 * sa, 0.75 * sa, 3, true)
	# coluna de terra entre eles (f98-132): sobe, é fatiada, as metades escorregam
	if f >= 98 and f < 132:
		var h := 2.3 * _ss(_r(ff, 98.0, 114.0))
		var cx := mid.x
		for i in 6:
			var yy := h * float(i) / 5.0
			vfx.puff(Vector3(cx + 0.06 * sin(ff * 0.5 + float(i)), yy, 0.4), EARTH, 0.34, 0.32, 3, 0.0)
		if f % 4 == 0:
			vfx.burst(Vector3(cx, 0.1, 0.4), EARTH, 6, 0.15, 12, 0.06)
	if f >= 132 and f < 150:
		var sl := _r(ff, 132.0, 150.0)
		for i in 6:
			var yy2 := 2.3 * float(i) / 5.0
			vfx.puff(Vector3(mid.x + d * (0.1 + 0.7 * sl) * (1.0 if yy2 > 1.0 else -1.0), yy2 - 0.5 * sl * (1.0 if yy2 > 1.0 else 0.0), 0.4), EARTH, 0.32, 0.3, 3, 0.0)
	# armadura rachando (f150-176): linha de luz no peito do alvo
	if f >= 150 and f < 176:
		var g := _ss(_r(ff, 150.0, 172.0))
		for i in 8:
			var u := float(i) / 7.0
			if u > g:
				break
			vfx.glow_fx(Vector3(d_x + d * (0.45 - 0.9 * u), 1.7 - 0.9 * u + vic_off.y, 0.6), "flare_01", RUNE2, 0.2, 2, 1.4)
	# investida: rastro dourado
	if f >= H1_DASH[0] and f <= H1_DASH[1] + 6:
		vfx.glow_fx(Vector3(a_x, 1.1, 0.3), "flare_01", RUNE2, 0.9, 5, 1.5)
		vfx.puff(Vector3(a_x - d * 0.2, 0.15, 0.3), Color(0.9, 0.8, 0.6, 0.4), 0.2, 0.5, 14, 0.01)
	# o corte final fica "pendurado" no ar até chegar
	if f >= H1_DASH[1] and f < H1_FINAL:
		for i in 10:
			var u2 := float(i) / 9.0
			vfx.glow_fx(Vector3(d_x + d * (0.9 - 1.8 * u2), 2.0 - 1.7 * u2 + vic_off.y, 0.6), "flare_01", RUNE2, 0.28, 2, 1.6)


static func _h1_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var d := float(dir)
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	match fx:
		"tear":      # o golpe do alvo é cortado "como papel"
			vfx.slash_arc(p, RUNE2, 35.0, 1.6, 14, dir)
			vfx.burst(p, Color(1, 0.97, 0.9, 1), 26, 0.3, 20, 0.06)     # lascas claras, feito papel rasgado
			vfx.impact(p, "light", dir, true, "hethepheres")
		"shield":
			vfx.slash_arc(Vector3(v_x - d * 0.55, 1.2, 0.5), RUNE2, -30.0, 1.7, 14, dir)
			vfx.burst(Vector3(v_x - d * 0.55, 1.2, 0.5), SHIELD, 40, 0.45, 26, 0.08)    # estilhaços do escudo
			vfx.ring(Vector3(v_x - d * 0.55, 1.2, 0.5), SHIELD, 0.2, 2.4, 14, true)
			vfx.impact(p, "heavy", dir, true, "hethepheres")
		"earth":
			vfx.slash_arc(p, RUNE2, 0.0, 2.0, 14, dir)
			vfx.burst(Vector3(lerpf(v_x, v_x - d * 1.2, 0.5), 1.0, 0.4), EARTH, 36, 0.4, 26, 0.12)   # pedras
			vfx.ring(Vector3(v_x, 0.1, 0.4), EARTH, 0.4, 3.0, 16)
			vfx.impact(p, "heavy", dir, true, "hethepheres")
		"armor":
			vfx.burst(p, Color(0.75, 0.78, 0.85, 1), 34, 0.4, 24, 0.09)  # lascas de metal
			vfx.slash_arc(p, RUNE2, 55.0, 1.8, 14, dir)
			vfx.ring(p, RUNE, 0.2, 2.4, 14, true)
			vfx.impact(p, "heavy", dir, true, "hethepheres")
		_:
			vfx.impact(p, "heavy", dir, true, "hethepheres")
			vfx.ring(p, Color(1, 0.95, 0.8, 0.95), 0.3, 6.0, 22, true)
			vfx.slash_arc(p, RUNE2, 50.0, 3.0, 20, dir)
			vfx.flare(p, Color(1.0, 0.85, 0.6, 1), 4.0, 12)
			vfx.burst(p, RUNE, 40, 0.5, 26, 0.12)


# ============================================================================ l2_chi: "Chi Desacelerado" (Lena)
## Cena do livro (~10678-10683): pelo chi, Lena percebe o golpe antes dele e o mundo parece mais lento; ela só se move
## com precisão. Aqui: o alvo ataca em câmera lenta (rastro dele se arrasta), Lena desvia, e acerta 7 golpes certeiros,
## 3 pulsos de chi e um golpe final; a técnica a esgota: cai de joelhos e leva UM golpe de volta (exaustão: 30 de dano,
## ~1,2 s caída). [C] percepção desacelerada; [A] exaustão/golpe de volta; [O] montagem.
const L2_STRIKES := [100, 114, 128, 142, 156, 170, 184]
const L2_CHI := [215, 240, 265]
const L2_FINAL := 330
const JADE := Color(0.5, 1.0, 0.85, 0.95)
const JADE2 := Color(0.85, 1.0, 0.95, 0.95)
const CAM_L2 := [
	[0, [0.4, 1.4, 3.4], [0.0, 1.3, 0], 26, 0, 0],
	[40, [-0.3, 1.5, 2.2], [-0.5, 1.5, 0], 16, 0, 0],        # o olhar dela: percebe o golpe
	[70, [0.5, 1.3, 4.2], [0.5, 1.3, 0], 26, 2, 0],          # câmera lenta do golpe dele
	[98, [-0.6, 1.3, 3.2], [1.0, 1.3, 0], 22, -2, 1],
	[130, [0.8, 1.4, 3.0], [1.0, 1.3, 0], 20, 2, 0],
	[168, [0.0, 1.2, 4.2], [1.0, 1.3, 0], 26, 0, 0],
	[204, [0.3, 1.5, 3.2], [1.0, 1.4, 0], 22, 3, 1],
	[250, [0.0, 1.3, 4.4], [1.0, 1.3, 0], 28, 0, 0],
	[300, [-0.4, 1.4, 3.0], [0.8, 1.4, 0], 20, 0, 0],
	[326, [-0.2, 1.4, 2.8], [1.0, 1.4, 0], 18, 0, 1],
	[340, [0.5, 1.2, 4.4], [0.6, 1.0, 0], 26, 0, 1],
	[360, [0.5, 1.2, 4.4], [0.6, 1.0, 0], 26, 0, 0],
]


static func _l2_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	var face := 0
	if role == "attacker":
		if f < 60.0:
			pose = A.sample("sp_aura_read", lerpf(0.2, 0.9, _r(f, 0.0, 60.0)), t, style, inf)     # chi: ela "vê" o golpe
		elif f < 98.0:
			var k := _r(f, 60.0, 98.0)
			pose = A.sample("sp_aura_read", 0.9, t, style, inf)
			off.x = d * 0.9 * _ss(k)                                                              # desvia e entra
		elif f < 200.0:
			var u := _bump(f, L2_STRIKES, 10.0, 8.0)
			var idx := 0
			for i in L2_STRIKES.size():
				if f >= float(L2_STRIKES[i]) - 10.0:
					idx = i
			pose = A.sample("light" if idx % 2 == 0 else "medium", 0.3 + 0.7 * u, t, style, inf)
			off.x = d * (0.9 + 0.08 * float(idx % 3))
		elif f < 300.0:
			var u2 := _bump(f, L2_CHI, 14.0, 12.0)
			pose = A.sample("heavy", 0.3 + 0.7 * u2, t, style, inf)
			off.x = d * 1.0
		elif f < float(L2_FINAL) + 8.0:
			var k2 := _r(f, 300.0, float(L2_FINAL))
			pose = A.sample("heavy", 0.2 + 0.8 * k2, t, style, inf)
			off.x = d * (1.0 + 0.4 * _ss(k2))
		else:
			var kk := _r(f, float(L2_FINAL) + 8.0, 352.0)
			pose = A.sample("block_crouch", lerpf(0.3, 1.0, kk), t, style, inf)                  # exaustão: de joelhos
			off.x = d * (1.4 - 0.5 * _ss(kk))
	else:
		if f < 98.0:
			var k3 := _r(f, 0.0, 90.0)                                                             # o golpe dele, MUITO lento
			pose = A.sample("heavy", lerpf(0.0, 0.75, k3 * k3), 0.0, style, inf)
		elif f < 300.0:
			var fl := _bump(f, L2_STRIKES + L2_CHI, 3.0, 24.0)                                      # reage devagar (tempo desacelerado)
			pose = A.sample("hit_light", 0.3 + 0.5 * fl, 0.0, style, inf)
			off.x = d * 0.18 * fl
			var lift := 0.0
			for c in L2_CHI:
				lift = maxf(lift, _bump(f, [c], 6.0, 30.0))
			off.y = 0.25 * lift
		elif f < float(L2_FINAL):
			pose = A.sample("hit_light", 0.6, 0.0, style, inf)
		else:
			var kf := _r(f, float(L2_FINAL), 352.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
			off.x = d * 1.5 * _ss(minf(kf * 1.4, 1.0))
			off.y = 0.7 * sin(minf(kf * 1.5, 1.0) * PI)
	return {"pose": pose, "off": off, "face": face, "yaw": 0.0}


static func _l2_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 6.0, 30.0)) * (1.0 - _ss(_r(f, 336.0, 356.0)))
	var w := {"dark": 0.1 + 0.3 * on, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(0.55, 0.85, 0.9, 0.14 * on)        # mundo frio, dessaturado
	for h in L2_CHI:
		if f >= float(h) and f < float(h) + 6.0:
			w["flash"] = maxf(float(w["flash"]), 0.35 * (1.0 - _r(f, float(h), float(h) + 6.0)))
	if f >= float(L2_FINAL) and f < float(L2_FINAL) + 14.0:
		w["flash"] = maxf(float(w["flash"]), 0.8 * (1.0 - _r(f, float(L2_FINAL), float(L2_FINAL) + 14.0)))
	return w


static func _l2_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var ff := float(f)
	var d := float(dir)
	# batimento: anéis de chi saindo do peito dela (mais lentos que tudo)
	if f < 300 and f % 24 == 0:
		vfx.ring(Vector3(a_x, 1.25, 0.3), JADE, 0.15, 1.6, 30, true)
	if f < 98 and f % 3 == 0:
		vfx.glow_fx(Vector3(a_x, 1.3, 0.3), "flare_01", JADE, 0.5 + 0.1 * sin(ff * 0.2), 3, 0.9)
	# o golpe lento do alvo deixa um rastro que se arrasta
	if f >= 8 and f < 98 and f % 2 == 0:
		var k := _r(ff, 0.0, 90.0)
		var fx := d_x - d * lerpf(0.0, 0.9, k * k)
		vfx.glow_fx(Vector3(fx, 1.4, 0.4), "flare_01", Color(1, 0.4, 0.4, 0.7), 0.35, 14, 0.9)
	# desvio: imagens-resíduo dela
	if f >= 62 and f < 98 and f % 6 == 0:
		vfx.puff(Vector3(a_x - d * 0.3, 1.0, 0.3), Color(0.8, 1.0, 0.95, 0.35), 0.25, 0.4, 18, 0.0)
		vfx.glow_fx(Vector3(a_x - d * 0.2, 1.3, 0.3), "flare_01", JADE2, 0.7, 10, 1.0)
	# trilha de chi na mão durante os golpes
	if f >= 96 and f < 330 and f % 2 == 0:
		vfx.glow_fx(Vector3(a_x + d * 0.7, 1.25, 0.35), "flare_01", JADE, 0.4, 5, 1.2)
	# exaustão: o chi se apaga
	if f >= 336 and f < 356 and f % 4 == 0:
		vfx.puff(Vector3(a_x, 1.5, 0.3), Color(0.8, 1.0, 0.95, 0.4), 0.2, 0.6, 24, 0.03)


static func _l2_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	match fx:
		"strike":    # golpe certeiro: linha fina de chi e impacto limpo
			vfx.slash_arc(p, JADE2, float((f % 5) * 22 - 40), 1.0, 9, dir)
			vfx.burst(p, JADE, 8, 0.2, 14, 0.04)
			vfx.impact(p, "light", dir, true, "lena")
		"chi":       # pulso de chi: onda esférica
			vfx.ring(p, JADE, 0.2, 2.6, 20, true)
			vfx.flare(p, JADE2, 1.8, 10)
			vfx.burst(p, JADE, 22, 0.4, 22, 0.07)
			vfx.impact(p, "heavy", dir, true, "lena")
		_:
			vfx.impact(p, "heavy", dir, true, "lena")
			vfx.ring(p, JADE2, 0.3, 5.5, 22, true)
			vfx.slash_arc(p, JADE2, 40.0, 2.6, 18, dir)
			vfx.flare(p, Color(0.9, 1.0, 0.97, 1), 3.6, 12)
			vfx.burst(p, JADE, 36, 0.5, 26, 0.1)


# ============================================================================ t2_sangue: "Sangue e Água" (Trinity)
## Cena do livro (~8849): ferida, Trinity concentra o PRÓPRIO sangue como água: um jato que queima o licantropo e uma linha
## que prende os pés dele. [C] sangue vira água, jato, linha nos pés; [A] "material do corpo": a ultimate custa HP dela (60,
## nunca letal) e cada golpe fica mais forte quanto menos vida ela tem (até +100%); [O] montagem.
const T2_JETS := [150, 170, 190, 210, 230, 250]
const T2_FINAL := 330
const BLOOD := Color(0.85, 0.08, 0.14, 0.95)
const AQUA := Color(0.45, 0.85, 1.0, 0.95)
const CAM_T2 := [
	[0, [0.4, 1.4, 3.6], [-0.2, 1.3, 0], 26, 0, 0],
	[30, [-0.6, 1.3, 2.0], [-0.6, 1.3, 0], 14, 0, 0],        # a mão ferida
	[70, [0.0, 1.3, 3.2], [0.0, 1.2, 0], 22, 0, 0],
	[100, [0.6, 0.9, 3.4], [1.0, 0.4, 0], 22, 3, 1],         # a linha que prende os pés
	[140, [0.0, 1.3, 4.4], [0.8, 1.3, 0], 28, 0, 1],
	[200, [0.2, 1.2, 3.6], [1.0, 1.3, 0], 24, -2, 0],
	[262, [-0.4, 1.4, 3.0], [0.5, 1.4, 0], 20, 0, 1],
	[300, [-0.3, 1.4, 2.6], [0.2, 1.5, 0], 16, 0, 0],
	[326, [0.8, 1.2, 3.8], [1.0, 1.2, 0], 22, 0, 1],
	[350, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
	[380, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
]


static func _t2_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	if role == "attacker":
		if f < 70.0:
			pose = A.sample("sp_aura_read", lerpf(0.2, 0.95, _r(f, 0.0, 60.0)), t, style, inf)    # concentra o sangue
		elif f < 300.0:
			pose = A.sample("sp_water_air", lerpf(0.2, 0.85, _ss(_r(f, 70.0, 110.0))), t, style, inf)   # jato com a mão estendida
			var pulse := _bump(f, T2_JETS, 6.0, 10.0)
			off.x = d * 0.05 * pulse
		elif f < float(T2_FINAL) + 6.0:
			pose = A.sample("heavy", lerpf(0.1, 1.0, _r(f, 300.0, float(T2_FINAL))), t, style, inf)
			off.x = d * 0.5 * _ss(_r(f, 300.0, float(T2_FINAL)))
		else:
			pose = A.sample("block_crouch", lerpf(0.2, 0.7, _r(f, float(T2_FINAL) + 6.0, 360.0)), t, style, inf)   # pálida, esgotada
			off.x = d * 0.5
	else:
		if f < 100.0:
			pose = A.sample("idle", 0.0, t, style, inf)
		elif f < float(T2_FINAL):
			var h := _bump(f, T2_JETS, 3.0, 12.0)     # preso pelos pés: só o tronco treme com o jato
			pose = A.sample("hit_light", 0.35 + 0.35 * h, 0.0, style, inf)
			off.x = d * 0.06 * h
		else:
			var kf := _r(f, float(T2_FINAL), 372.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
			off.x = d * 2.0 * _ss(minf(kf * 1.3, 1.0))
			off.y = 0.8 * sin(minf(kf * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _t2_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 8.0, 40.0)) * (1.0 - _ss(_r(f, 340.0, 370.0)))
	var w := {"dark": 0.1 + 0.25 * on, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	# o mundo escurece em vermelho enquanto o sangue sobe e esfria em azul quando vira água
	var k := _ss(_r(f, 40.0, 110.0))
	w["tint"] = Color(lerpf(0.55, 0.15, k), lerpf(0.05, 0.45, k), lerpf(0.08, 0.7, k), 0.2 * on)
	if f >= float(T2_FINAL) and f < float(T2_FINAL) + 14.0:
		w["flash"] = 0.7 * (1.0 - _r(f, float(T2_FINAL), float(T2_FINAL) + 14.0))
	return w


static func _t2_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var ff := float(f)
	var d := float(dir)
	var hand := Vector3(a_x + d * 0.65, 1.3, 0.35)
	# 0-70: o sangue sobe da ferida em gotas e se torna água (vermelho -> azul)
	if f >= 6 and f < 110 and f % 2 == 0:
		var k := _ss(_r(ff, 30.0, 100.0))
		var col := BLOOD.lerp(AQUA, k)
		var ang := ff * 0.5
		vfx.glow_fx(hand + Vector3(cos(ang) * 0.25, sin(ang) * 0.25 + 0.1, 0.0), "flare_01", col, 0.28 + 0.2 * k, 14, 1.1)
		vfx.burst(hand, col, 2, 0.05, 16, 0.03)
	# 100-150: a linha de água que prende os pés do alvo
	if f >= 100 and f < 150 and f % 3 == 0:
		var u := _ss(_r(ff, 100.0, 140.0))
		var px := lerpf(a_x + d * 0.5, d_x, u)
		vfx.glow_fx(Vector3(px, 0.06, 0.4), "flare_01", AQUA, 0.35, 12, 1.2)
	if f == 140:
		vfx.ring(Vector3(d_x, 0.05, 0.4), AQUA, 0.2, 1.2, 40)
		vfx.ring(Vector3(d_x, 0.05, 0.4), AQUA, 0.1, 0.8, 50)
	# 110-300: o jato de água que queima (vapor ao chegar)
	if f >= 110 and f < 300 and f % 2 == 0:
		var n := 9
		for i in n:
			var u2 := float(i) / float(n - 1)
			var px2 := lerpf(hand.x, d_x - d * 0.2, u2)
			var py := lerpf(hand.y, 1.25, u2) + 0.05 * sin(ff * 0.4 + float(i))
			vfx.glow_fx(Vector3(px2, py, 0.4), "flare_01", AQUA, 0.3, 3, 1.2)
		if f % 8 == 0:
			vfx.puff(Vector3(d_x - d * 0.2, 1.25, 0.45), Color(0.9, 0.95, 1.0, 0.25), 0.08, 0.28, 16, 0.02)
	# 300-330: tudo se junta numa onda
	if f >= 296 and f < 330 and f % 3 == 0:
		var r := 1.6 * (1.0 - _r(ff, 296.0, 330.0)) + 0.1
		vfx.ring(hand, AQUA, r, 0.05, 6, true)
		vfx.glow_fx(hand, "flare_01", AQUA, 0.5 + 1.2 * _r(ff, 296.0, 330.0), 4, 1.3)
	# esgotada: gotas vermelhas caem
	if f >= 336 and f < 360 and f % 5 == 0:
		vfx.puff(Vector3(a_x, 1.5, 0.3), BLOOD, 0.08, 0.2, 20, -0.01)


static func _t2_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "trinity")
		vfx.ring(p, AQUA, 0.3, 6.0, 24, true)
		vfx.ring(Vector3(v_x, 0.1, 0.0), AQUA, 0.4, 7.0, 30)
		vfx.flare(p, Color(0.85, 0.97, 1.0, 1), 3.4, 12)
		vfx.burst(p, AQUA, 40, 0.5, 28, 0.1)
		vfx.burst(p, BLOOD, 16, 0.4, 24, 0.07)
		return
	vfx.puff(p, Color(0.95, 0.97, 1.0, 0.3), 0.1, 0.35, 20, 0.02)      # queimadura: vapor
	vfx.burst(p, AQUA, 10, 0.2, 14, 0.04)
	vfx.impact(p, "light", dir, false, "trinity")


# ============================================================================ h3_dever: "Último Dever" (Hethephéres)
## Cena do livro (~16241): o último golpe de Hethephéres, queimado e AINDA DE PÉ. [C] ferido e queimado, ele continua;
## [A] mecânica "dever": quanto menos vida ele tem, mais forte cada golpe (até +100%, sem custo de HP); [O] montagem.
## Ele começa de joelhos em brasas, levanta tremendo, avança em 3 cortes pesados e acumula a runa para o golpe final.
const H3_CUTS := [130, 170, 210]
const H3_FINAL := 340
const EMBER := Color(1.0, 0.5, 0.15, 0.95)
const EMBER2 := Color(1.0, 0.85, 0.5, 0.95)
const CAM_H3 := [
	[0, [0.0, 1.0, 3.8], [0.0, 0.9, 0], 24, 0, 0],
	[60, [-0.5, 0.9, 2.6], [-0.4, 0.9, 0], 18, 0, 0],        # de joelhos, em brasas
	[100, [0.2, 1.1, 3.2], [0.0, 1.3, 0], 22, -2, 0],        # levanta
	[128, [-0.6, 1.3, 3.0], [0.8, 1.3, 0], 22, 2, 1],
	[170, [0.4, 1.4, 3.2], [1.0, 1.3, 0], 22, -2, 1],
	[214, [0.0, 1.3, 4.0], [1.0, 1.3, 0], 26, 0, 1],
	[260, [-0.3, 1.5, 3.0], [0.5, 1.5, 0], 18, 0, 0],        # a runa acumulando
	[320, [-0.5, 1.4, 2.4], [0.4, 1.6, 0], 15, 0, 0],
	[338, [0.5, 1.3, 3.6], [1.0, 1.3, 0], 24, 0, 1],
	[362, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
	[400, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
]


static func _h3_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	if role == "attacker":
		if f < 100.0:
			pose = A.sample("block_crouch", 0.7 + 0.05 * sin(f * 0.15), t, style, inf)          # de joelhos
		elif f < 126.0:
			pose = A.sample("block_crouch", lerpf(0.75, 0.0, _ss(_r(f, 100.0, 126.0))), t, style, inf)   # levanta
			off.x = d * 0.4 * _ss(_r(f, 100.0, 126.0))
		elif f < 230.0:
			var u := _bump(f, H3_CUTS, 14.0, 12.0)
			pose = A.sample("heavy", 0.25 + 0.75 * u, t, style, inf)
			off.x = d * (0.7 + 0.12 * float(int((f - 120.0) / 40.0)))
		elif f < float(H3_FINAL) + 8.0:
			var k := _r(f, 230.0, float(H3_FINAL))
			pose = A.sample("heavy", lerpf(0.0, 0.2, k) if k < 0.85 else lerpf(0.2, 1.0, _r(k, 0.85, 1.0)), t, style, inf)
			off.x = d * (1.1 + 0.4 * _ss(_r(f, 300.0, float(H3_FINAL))))
		else:
			pose = A.sample("idle", 0.0, t, style, inf)                                           # ainda de pé
			off.x = d * 1.5
	else:
		if f < 126.0:
			pose = A.sample("idle", 0.0, t, style, inf)
		elif f < float(H3_FINAL):
			var h := _bump(f, H3_CUTS, 3.0, 14.0)
			pose = A.sample("hit_light", 0.3 + 0.5 * h, 0.0, style, inf)
			off.x = d * 0.12 * h
		else:
			var kf := _r(f, float(H3_FINAL), 392.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
			off.x = d * 2.4 * _ss(minf(kf * 1.3, 1.0))
			off.y = 0.7 * sin(minf(kf * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _h3_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 6.0, 40.0)) * (1.0 - _ss(_r(f, 350.0, 385.0)))
	var w := {"dark": 0.1 + 0.3 * on, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(0.8, 0.3, 0.1, 0.16 * on)            # brasa
	if f >= float(H3_FINAL) and f < float(H3_FINAL) + 14.0:
		w["flash"] = 0.8 * (1.0 - _r(f, float(H3_FINAL), float(H3_FINAL) + 14.0))
	return w


static func _h3_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var ff := float(f)
	var d := float(dir)
	# brasas sobem do corpo queimado o tempo todo (somem só no fim)
	if f % 4 == 0 and f < 380:
		vfx.glow_fx(Vector3(a_x + randf_range(-0.3, 0.3), 0.6 + randf_range(0.0, 1.0), 0.3), "flare_01", EMBER, 0.14, 24, 1.0)
	if f % 12 == 0 and f < 126:
		vfx.puff(Vector3(a_x, 1.1, 0.3), Color(0.12, 0.08, 0.06, 0.35), 0.15, 0.5, 30, 0.02)   # fumaça
	# o esforço de levantar: anel de brasa no chão
	if f == 104 or f == 118:
		vfx.ring(Vector3(a_x, 0.05, 0.3), EMBER, 0.2, 1.4, 22)
	# a runa acumulando na lâmina (230-338): brilho que cresce
	if f >= 230 and f < int(H3_FINAL) and f % 3 == 0:
		var k := _r(ff, 230.0, float(H3_FINAL))
		var tip := Vector3(a_x + d * 0.9, 1.5, 0.35)
		vfx.glow_fx(tip, "flare_01", EMBER2, 0.3 + 1.6 * k, 4, 1.3)
		vfx.ring(tip, EMBER, 0.9 * (1.0 - k) + 0.1, 0.05, 6, true)


static func _h3_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "hethepheres")
		vfx.slash_arc(p, EMBER2, 35.0, 3.4, 22, dir)
		vfx.ring(p, EMBER, 0.3, 6.5, 26, true)
		vfx.ring(Vector3(v_x, 0.1, 0.0), EMBER, 0.4, 7.0, 30)
		vfx.flare(p, Color(1.0, 0.93, 0.8, 1), 3.4, 12)
		vfx.burst(p, EMBER, 44, 0.55, 28, 0.1)
		return
	vfx.slash_arc(p, EMBER2, float((f % 3) * 25 - 25), 2.0, 14, dir)
	vfx.burst(p, EMBER, 18, 0.3, 20, 0.06)
	vfx.impact(p, "hit", dir, false, "hethepheres")


# ============================================================================ c2_golpes: "Golpes Aleatórios" (Caesar)
## Cena do livro (~3161-3215): na primeira luta Caesar golpeia ao acaso, desarma o soldado e hesita em matar. [C] ele começa
## DESAJEITADO DE PROPÓSITO (espada girando sem controle, tropeços); [A] os erros encadeados crescem (4, 10, 18, 30); com a
## hesitação ele "quebra a barreira do medo" e acerta UM golpe limpo (220); [O] legendas cômicas. A ultimate cômica do jogo.
const C2_STUMBLES := [110, 140, 170, 200]
const C2_FINAL := 340
const CAM_C2 := [
	[0, [0.4, 1.4, 4.4], [0.3, 1.2, 0], 28, 0, 0],
	[90, [0.0, 1.3, 4.0], [0.5, 1.2, 0], 26, 0, 0],
	[106, [0.4, 1.3, 3.4], [0.8, 1.2, 0], 22, 6, 1],
	[170, [-0.2, 1.3, 3.6], [0.8, 1.2, 0], 24, -6, 0],
	[210, [0.3, 1.2, 4.6], [0.5, 1.1, 0], 28, 0, 0],
	[236, [-0.3, 1.2, 3.0], [-0.5, 1.15, 0], 22, 0, 1],        # a hesitação: ele inteiro, tremendo
	[300, [-0.1, 1.2, 2.6], [-0.3, 1.15, 0], 18, 0, 0],
	[324, [0.0, 1.3, 3.2], [0.8, 1.3, 0], 20, 0, 1],
	[342, [0.6, 1.3, 3.4], [1.0, 1.2, 0], 20, 0, 1],
	[364, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
	[400, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
]


static func _c2_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	var yaw := 0.0
	if role == "attacker":
		if f < 100.0:
			pose = A.sample("idle", 0.0, t, style, inf)
			off.x = d * 0.5 * _ss(_r(f, 40.0, 100.0))                     # entra confiante demais
		elif f < 215.0:
			var u := _bump(f, C2_STUMBLES, 12.0, 14.0)
			pose = A.sample("light" if int((f - 100.0) / 30.0) % 2 == 0 else "medium", 0.2 + 0.8 * u, t, style, inf)
			yaw = d * 360.0 * _ss(_r(fposmod(f - 100.0, 30.0), 0.0, 26.0)) * 0.5     # gira sem controle
			off.x = d * (0.5 + 0.15 * sin(f * 0.25))
			if int((f - 100.0) / 30.0) >= 3 and f > 205.0:
				pose = A.sample("block_crouch", 0.6, t, style, inf)   # tropeça no último
		elif f < 300.0:
			pose = A.sample("idle", 0.0, t, style, inf)                  # hesita: parado, tremendo
			off.x = d * (0.7 + 0.02 * sin(f * 1.1))
		elif f < float(C2_FINAL) + 8.0:
			var k := _r(f, 300.0, float(C2_FINAL))
			pose = A.sample("heavy", lerpf(0.0, 0.2, k) if k < 0.85 else lerpf(0.2, 1.0, _r(k, 0.85, 1.0)), t, style, inf)
			off.x = d * (0.7 + 0.7 * _ss(_r(f, 318.0, float(C2_FINAL))))
		else:
			pose = A.sample("idle", 0.0, t, style, inf)
			off.x = d * 1.4
	else:
		if f < 100.0:
			pose = A.sample("idle", 0.0, t, style, inf)
		elif f < 300.0:
			var h := _bump(f, C2_STUMBLES, 2.0, 16.0)       # desvia, quase sem esforço (sidestep)
			pose = A.sample("hit_light", 0.25 * h, 0.0, style, inf) if h > 0.0 else A.sample("idle", 0.0, t, style, inf)
			off.x = -d * 0.15 * h
		elif f < float(C2_FINAL):
			pose = A.sample("idle", 0.0, t, style, inf)
		else:
			var kf := _r(f, float(C2_FINAL), 392.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
			off.x = d * 2.2 * _ss(minf(kf * 1.3, 1.0))
			off.y = 0.8 * sin(minf(kf * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": 0, "yaw": yaw}


static func _c2_world(f: float) -> Dictionary:
	var w := {"dark": 0.0, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	if f >= 215.0 and f < 336.0:
		w["gold"] = 0.35 * _ss(_r(f, 236.0, 320.0))               # a barreira do medo cedendo
		w["dark"] = 0.3 * _ss(_r(f, 215.0, 250.0)) * (1.0 - _ss(_r(f, 318.0, 336.0)))
	if f >= float(C2_FINAL) and f < float(C2_FINAL) + 14.0:
		w["flash"] = 0.8 * (1.0 - _r(f, float(C2_FINAL), float(C2_FINAL) + 14.0))
	if f >= 108 and f < 130:
		w["caption"] = "Eita!"
	elif f >= 138 and f < 160:
		w["caption"] = "Ops... calma..."
	elif f >= 168 and f < 190:
		w["caption"] = "Eu... sei lutar!"
	elif f >= 198 and f < 220:
		w["caption"] = "Ai!"
	elif f >= 236 and f < 300:
		w["caption"] = "..."
	elif f >= 340 and f < 372:
		w["caption"] = "ACERTEI?!"
	return w


static func _c2_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var ff := float(f)
	var d := float(dir)
	# a espada girando sem controle: rastro curvo bobo
	if f >= 100 and f < 215 and f % 3 == 0:
		var ang := ff * 0.6
		vfx.glow_fx(Vector3(a_x + d * (0.6 + cos(ang) * 0.5), 1.3 + sin(ang) * 0.5, 0.35), "flare_01", Color(0.85, 0.9, 1.0, 0.6), 0.25, 8, 0.9)
	# suor/estrelinhas de confusão acima do alvo
	if f >= 110 and f < 215 and f % 20 == 0:
		vfx.burst(Vector3(d_x, 1.95, 0.4), Color(1.0, 0.95, 0.5, 0.9), 4, 0.04, 20, 0.05)
	# hesitação: brilho dourado sobe do peito dele, cada vez maior
	if f >= 236 and f < int(C2_FINAL) and f % 4 == 0:
		var k := _r(ff, 236.0, float(C2_FINAL))
		vfx.glow_fx(Vector3(a_x, 1.3 + 0.4 * k, 0.3), "flare_01", Color(1.0, 0.8, 0.3, 0.9), 0.3 + 1.0 * k, 10, 1.1)
		if f % 12 == 0:
			vfx.ring(Vector3(a_x, 1.3, 0.3), Color(1.0, 0.85, 0.4, 0.9), 0.15, 0.9 + 0.6 * k, 18, true)


static func _c2_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "caesar")
		vfx.slash_arc(p, Color(1.0, 0.9, 0.5, 1), 30.0, 3.4, 22, dir)
		vfx.ring(p, Color(1.0, 0.85, 0.4, 1), 0.3, 6.5, 26, true)
		vfx.flare(p, Color(1.0, 0.97, 0.85, 1), 3.4, 12)
		vfx.burst(p, Color(1.0, 0.8, 0.3, 1), 40, 0.5, 26, 0.1)
		return
	vfx.puff(p, Color(0.9, 0.9, 0.9, 0.4), 0.1, 0.3, 14, 0.01)       # golpe sem jeito: só um tapa de poeira
	vfx.impact(p, "light", dir, false, "caesar")


# ============================================================================ m2_racha: "A Lâmina que Racha" (Marie)
## Cena do livro (~1321-1337): a névoa de Marie aperta a mão de Trinity e esquenta; a lâmina de Lumina racha como teia de
## aranha. [C] anel de névoa que aperta e esquenta a mão do alvo, rachaduras em teia crescendo, estilhaço; [A] "Quebra de
## verdade": depois da cena o alvo fica 25 s (1500 quadros) SEM golpes especiais (a arma está rachada; ultimates e golpes
## normais continuam). [O] montagem.
const M2_SLASHES := [110, 134, 158]
const M2_STAB := 205
const M2_FINAL := 320
const M2RED := Color(0.9, 0.15, 0.25, 0.9)
const CAM_M2 := [
	[0, [0.4, 1.4, 4.0], [0.4, 1.3, 0], 26, 0, 0],
	[40, [0.7, 1.3, 3.0], [1.0, 1.25, 0], 20, 0, 1],          # a mão do alvo: a névoa aperta
	[104, [0.2, 1.4, 3.0], [0.9, 1.3, 0], 20, 2, 1],
	[160, [0.8, 1.3, 3.0], [1.0, 1.25, 0], 20, -2, 0],        # as rachaduras se espalham
	[200, [0.7, 1.3, 2.8], [1.0, 1.25, 0], 18, 0, 1],
	[214, [0.4, 1.3, 4.0], [0.6, 1.2, 0], 26, 0, 1],         # estilhaço
	[270, [0.3, 1.3, 4.0], [0.6, 1.2, 0], 26, 0, 0],
	[314, [-0.2, 1.4, 2.8], [0.6, 1.4, 0], 18, 0, 0],
	[324, [0.6, 1.3, 3.4], [1.0, 1.2, 0], 20, 0, 1],
	[346, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
	[350, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
]


static func _m2_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	if role == "attacker":
		if f < 100.0:
			pose = A.sample("sp_aura_read", lerpf(0.2, 0.9, _r(f, 0.0, 60.0)), t, style, inf)         # mantém a névoa apertando
		elif f < 200.0:
			var u := _bump(f, M2_SLASHES, 10.0, 8.0)
			pose = A.sample("light" if int((f - 100.0) / 24.0) % 2 == 0 else "medium", 0.3 + 0.7 * u, t, style, inf)
			off.x = d * 0.6 * _ss(_r(f, 96.0, 120.0))
		elif f < 280.0:
			var us := _bump(f, [M2_STAB], 10.0, 30.0)
			pose = A.sample("heavy", 0.2 + 0.8 * us, t, style, inf)
			off.x = d * 0.7
		elif f < float(M2_FINAL) + 8.0:
			var k := _r(f, 280.0, float(M2_FINAL))
			pose = A.sample("heavy", lerpf(0.0, 0.2, k) if k < 0.85 else lerpf(0.2, 1.0, _r(k, 0.85, 1.0)), t, style, inf)
			off.x = d * (0.7 + 0.5 * _ss(_r(f, 296.0, float(M2_FINAL))))
		else:
			pose = A.sample("idle", 0.0, t, style, inf)
			off.x = d * 1.2
	else:
		if f < 205.0:
			var sq := 0.6 + 0.4 * _ss(_r(f, 20.0, 190.0))
			pose = A.sample("heavy", 0.0, 0.0, style, inf)                                             # arma erguida, mão apertada
			off.x = d * 0.03 * sin(f * 0.9) * sq
		elif f < float(M2_FINAL):
			var h := _bump(f, [M2_STAB], 3.0, 30.0)
			pose = A.sample("hit_heavy", 0.3 + 0.4 * h, 0.0, style, inf)
			off.x = d * 0.2 * h
		else:
			var kf := _r(f, float(M2_FINAL), 345.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
			off.x = d * 2.0 * _ss(minf(kf * 1.3, 1.0))
			off.y = 0.7 * sin(minf(kf * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _m2_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 6.0, 40.0)) * (1.0 - _ss(_r(f, 325.0, 346.0)))
	var w := {"dark": 0.1 + 0.25 * on, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(0.7, 0.08, 0.15, 0.18 * on)
	if f >= M2_STAB and f < M2_STAB + 10:
		w["flash"] = 0.7 * (1.0 - _r(float(f), float(M2_STAB), float(M2_STAB) + 10.0))
	if f >= M2_FINAL and f < M2_FINAL + 14:
		w["flash"] = maxf(float(w["flash"]), 0.8 * (1.0 - _r(float(f), float(M2_FINAL), float(M2_FINAL) + 14.0)))
	return w


static func _m2_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var ff := float(f)
	var d := float(dir)
	var hand := Vector3(d_x - d * 0.38, 1.2, 0.45)      # lâmina do alvo (mão apertada logo abaixo) (de frente para Marie)
	# névoa em volta da mão: o anel aperta e esquenta (vermelho cada vez mais brilhante)
	if f >= 8 and f < 205 and f % 3 == 0:
		var k := _r(ff, 8.0, 200.0)
		var rad := lerpf(0.55, 0.12, _ss(k))
		for i in 6:
			var ang := ff * 0.12 + float(i) * 1.047
			vfx.glow_fx(hand + Vector3(cos(ang) * rad, sin(ang) * rad, 0.0), "flare_01", M2RED, 0.16 + 0.12 * k, 8, 1.0)
		vfx.glow_fx(hand, "flare_01", Color(1.0, 0.45, 0.3, 0.8), 0.25 + 0.7 * k, 4, 0.9 + k)      # o calor
		if f % 15 == 0:
			vfx.puff(hand, Color(0.95, 0.9, 0.9, 0.3), 0.05, 0.25, 22, 0.02)                           # vapor
	# rachaduras em teia: cada vez mais linhas saindo da lâmina
	if f >= 60 and f < 205 and f % 6 == 0:
		var n := 3 + int(_r(ff, 60.0, 200.0) * 7.0)     # teia: raios finos de brilho saindo do ponto de ruptura
		var len_k := 0.15 + 0.5 * _r(ff, 60.0, 200.0)
		for i in n:
			var ang := float(i) * TAU / float(n) + 0.3
			for j in 4:
				var rr := len_k * float(j + 1) / 4.0
				vfx.glow_fx(hand + Vector3(cos(ang) * rr, sin(ang) * rr, 0.1), "flare_01", Color(1.0, 0.92, 0.96, 0.95), 0.1, 7, 1.4)
	if f >= 60 and f < 205 and f % 20 == 0:
		vfx.ring(hand, Color(1.0, 0.9, 0.95, 0.9), 0.05, 0.4 + 0.5 * _r(ff, 60.0, 200.0), 14, true)     # "estalo" do vidro
	# o estilhaço (golpe da ponta de Dagnus)
	if f == M2_STAB:
		vfx.burst(hand, Color(1.0, 0.95, 1.0, 1), 50, 0.6, 30, 0.06)
		vfx.burst(hand, M2RED, 24, 0.4, 28, 0.08)
		vfx.ring(hand, Color(1.0, 0.9, 0.95, 1), 0.1, 3.0, 20, true)
	if f > M2_STAB and f < M2_STAB + 60 and f % 5 == 0:
		vfx.glow_fx(hand + Vector3(randf_range(-0.4, 0.4), randf_range(-0.4, 0.2), 0.0), "star_04", Color(1.0, 0.95, 1.0, 0.9), 0.1, 16, 1.0)   # cacos caindo


static func _m2_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "marie")
		vfx.slash_arc(p, M2RED, 40.0, 3.4, 22, dir)
		vfx.ring(p, M2RED, 0.3, 6.5, 26, true)
		vfx.flare(p, Color(1.0, 0.85, 0.88, 1), 3.4, 12)
		vfx.burst(p, M2RED, 40, 0.5, 26, 0.1)
		return
	if fx == "stab":
		vfx.impact(p, "heavy", dir, true, "marie")
		vfx.slash_arc(p, Color(1.0, 0.95, 1.0, 1), 0.0, 1.8, 14, dir)
		return
	vfx.slash_arc(p, M2RED, float((f % 3) * 30 - 30), 1.6, 12, dir)
	vfx.burst(p, M2RED, 10, 0.2, 16, 0.05)
	vfx.impact(p, "hit", dir, false, "marie")


# ============================================================================ p2_vinculo: "Correntes que Reaparecem" (Penélope)
## Cena do livro (~11160): as correntes de Penélope não se rompem de verdade: quanto mais o alvo corta, mais voltam, mais
## apertadas. [C] 3 ciclos (correntes enrolam, ele corta, voltam mais apertadas e numerosas); [A] ao fim, "VÍNCULO": por
## 15 s (900 quadros) tudo o que o alvo causa a Penélope ele sofre 60% de volta (nunca letal) — pune a pressão; [O] montagem.
const P2_CUTS := [140, 200, 260]
const P2_FINAL := 360
const CAM_P2 := [
	[0, [0.4, 1.4, 4.2], [0.4, 1.2, 0], 26, 0, 0],
	[50, [0.2, 1.3, 3.4], [0.9, 1.2, 0], 22, 0, 0],
	[100, [0.8, 1.4, 3.0], [1.0, 1.3, 0], 20, 2, 0],
	[136, [0.5, 1.3, 3.2], [1.0, 1.3, 0], 20, 0, 1],
	[196, [-0.2, 1.4, 3.0], [1.0, 1.3, 0], 18, -2, 1],
	[256, [0.6, 1.3, 2.6], [1.0, 1.3, 0], 16, 2, 1],
	[300, [0.2, 1.4, 4.2], [0.3, 1.3, 0], 26, 0, 0],
	[340, [0.0, 1.4, 3.4], [0.4, 1.3, 0], 20, 0, 0],
	[356, [0.6, 1.3, 3.6], [1.0, 1.2, 0], 20, 0, 1],
	[380, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
	[400, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
]


static func _p2_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	if role == "attacker":
		if f < float(P2_FINAL) - 6.0:
			pose = A.sample("sp_aura_read", lerpf(0.2, 0.9, _r(f, 0.0, 50.0)), t, style, inf)   # mantém as correntes
		elif f < float(P2_FINAL) + 8.0:
			pose = A.sample("heavy", lerpf(0.1, 1.0, _r(f, float(P2_FINAL) - 6.0, float(P2_FINAL))), t, style, inf)
			off.x = d * 0.4 * _ss(_r(f, float(P2_FINAL) - 6.0, float(P2_FINAL)))
		else:
			pose = A.sample("idle", 0.0, t, style, inf)
			off.x = d * 0.4
	else:
		if f < 50.0:
			pose = A.sample("idle", 0.0, t, style, inf)
		elif f < float(P2_FINAL):
			var cut := _bump(f, P2_CUTS, 14.0, 6.0)               # ele corta: golpe de espada no ar
			var bound := _bump(f, P2_CUTS, 3.0, 24.0)
			if cut > 0.1:
				pose = A.sample("heavy", 0.2 + 0.8 * cut, t, style, inf)
			else:
				pose = A.sample("hit_light", 0.35 + 0.3 * bound, 0.0, style, inf)
			off.x = -d * 0.08 * _ss(_r(f, 60.0, 340.0))        # cada vez mais puxado para trás
		else:
			var kf := _r(f, float(P2_FINAL), 392.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
			off.x = d * 2.0 * _ss(minf(kf * 1.3, 1.0))
			off.y = 0.7 * sin(minf(kf * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _p2_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 8.0, 40.0)) * (1.0 - _ss(_r(f, 372.0, 396.0)))
	var w := {"dark": 0.1 + 0.25 * on, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(0.5, 0.55, 0.85, 0.15 * on)
	for c in P2_CUTS:
		if f >= c and f < c + 8:
			w["flash"] = maxf(float(w["flash"]), 0.45 * (1.0 - _r(float(f), float(c), float(c) + 8.0)))
	if f >= P2_FINAL and f < P2_FINAL + 14:
		w["flash"] = maxf(float(w["flash"]), 0.8 * (1.0 - _r(float(f), float(P2_FINAL), float(P2_FINAL) + 14.0)))
	if f >= 300 and f < 356:
		w["caption"] = "VÍNCULO"
	return w


## raio do enrolamento e nº de voltas em cada ciclo (0, 1, 2): mais apertado e mais correntes a cada vez
static func _p2_cycle(f: int) -> Array:
	var c := 0
	for i in P2_CUTS.size():
		if f >= int(P2_CUTS[i]) + 6:
			c = i + 1
	return [c, lerpf(0.55, 0.22, float(c) / 3.0), 2 + c * 2]


static func _p2_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var ff := float(f)
	var d := float(dir)
	var hand := Vector3(a_x + d * 0.6, 1.2, 0.3)
	# correntes: hélice em volta do alvo, do chão até o ombro, rodando; cada ciclo mais apertado e com mais fios
	if f >= 20 and f < P2_FINAL - 4 and f % 2 == 0:
		var cy := _p2_cycle(f)
		var rad: float = cy[1]
		var strands: int = cy[2]
		var grow := _ss(_r(ff, 20.0, 90.0))
		if int(cy[0]) > 0:
			var since := ff - float(P2_CUTS[int(cy[0]) - 1]) - 6.0
			grow = _ss(_r(since, 0.0, 22.0))                 # reaparecem depressa
		for s in strands + 2:
			for j in 12:
				var u := float(j) / 11.0 * grow
				var ang := ff * 0.05 + u * 7.0 + float(s) * TAU / float(strands + 2)
				var p := Vector3(d_x + cos(ang) * rad, 0.15 + u * 1.5, 0.4 + sin(ang) * rad)
				vfx.glow_fx(p, "flare_01", Color(0.75, 0.8, 1.0, 1.0), 0.2, 4, 1.8)
		# cadeia que liga a mão dela ao alvo
		for j in 6:
			var u2 := float(j) / 5.0
			vfx.glow_fx(hand.lerp(Vector3(d_x, 1.3, 0.4), u2) + Vector3(0, 0.06 * sin(ff * 0.2 + u2 * 6.0), 0), "flare_01", Color(0.7, 0.75, 1.0, 0.8), 0.12, 3, 1.1)
	# o corte: as correntes se estilhaçam (elos caindo) e, logo depois, "reaparecem"
	for c in P2_CUTS:
		if f == c:
			vfx.burst(Vector3(d_x, 1.0, 0.4), Color(0.85, 0.9, 1.0, 1.0), 40, 0.5, 26, 0.07)
			vfx.ring(Vector3(d_x, 1.0, 0.4), Color(0.85, 0.9, 1.0, 1.0), 0.2, 2.2, 14, true)
		if f > c and f < c + 22 and f % 4 == 0:
			vfx.glow_fx(Vector3(d_x + randf_range(-0.4, 0.4), 1.4 - 0.03 * float(f - c), 0.4), "star_04", Color(0.85, 0.9, 1.0, 0.9), 0.1, 14, 1.0)
	# VÍNCULO: um fio de luz entre os peitos dos dois, pulsando
	if f >= 300 and f < P2_FINAL:
		var k := _ss(_r(ff, 300.0, 330.0))
		for j in 14:
			var u3 := float(j) / 13.0 * k
			var q := Vector3(a_x, 1.3, 0.35).lerp(Vector3(d_x, 1.3, 0.35), u3)
			q.y += 0.05 * sin(ff * 0.3 + u3 * 10.0)
			vfx.glow_fx(q, "flare_01", Color(0.85, 0.9, 1.0, 1.0), 0.2 + 0.08 * sin(ff * 0.4), 3, 1.5)
		if f % 12 == 0:
			vfx.ring(Vector3(a_x, 1.3, 0.35), Color(0.85, 0.9, 1.0, 0.9), 0.1, 0.8, 16, true)
			vfx.ring(Vector3(d_x, 1.3, 0.35), Color(0.85, 0.9, 1.0, 0.9), 0.1, 0.8, 16, true)


static func _p2_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "penelope")
		vfx.ring(p, Color(0.8, 0.85, 1.0, 1), 0.3, 6.5, 26, true)
		vfx.ring(Vector3(v_x, 0.1, 0.0), Color(0.8, 0.85, 1.0, 1), 0.4, 7.0, 30)
		vfx.flare(p, Color(0.92, 0.95, 1.0, 1), 3.4, 12)
		vfx.burst(p, Color(0.7, 0.75, 1.0, 1), 40, 0.5, 26, 0.1)
		return
	vfx.impact(p, "heavy", dir, true, "penelope")       # as correntes apertam (esmagam)
	vfx.ring(p, Color(0.8, 0.85, 1.0, 0.95), 0.15, 1.6, 16, true)


# ============================================================================ d2_vento: "Escudo de Vento" (Dan)
## Cena do livro (6041): as asas de Mubarak criam um ESCUDO DE VENTO que afasta Razor. [C] asas abrem num estalo e rebatem
## tudo à frente; [A] contra-ataque que também pega PROJÉTEIS e devolve a força do golpe recebido (reflexo: 2x o dano do
## ataque que disparou, somado ao golpe final); [O] depois ele corta o vento em 3 investidas e mergulha com a lâmina oculta.
const DV_HITS := [80, 118, 156]
const DV_FINAL := 215
const WIND := Color(0.80, 0.93, 1.0, 0.95)
const WIND2 := Color(0.55, 0.78, 1.0, 0.9)
const CAM_D2 := [
	[0, [0.0, 1.4, 3.0], [0.5, 1.3, 0], 20, 0, 0],
	[10, [-0.3, 1.5, 2.6], [0.2, 1.5, 0], 16, 2, 1],         # as asas abrem
	[40, [0.2, 1.3, 4.2], [0.8, 1.2, 0], 26, 0, 0],          # o rival é arremessado para trás
	[70, [-0.3, 1.3, 3.2], [0.8, 1.2, 0], 22, 3, 1],
	[120, [0.4, 1.3, 3.4], [0.9, 1.2, 0], 22, -3, 1],
	[160, [0.0, 1.5, 3.8], [0.9, 1.4, 0], 24, 0, 1],
	[196, [0.2, 2.2, 3.4], [0.9, 1.8, 0], 20, 0, 0],         # sobe para o mergulho
	[214, [0.6, 1.3, 3.0], [1.1, 1.2, 0], 18, 0, 1],
	[236, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
	[290, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
]


static func _dv_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	if role == "attacker":
		if f < 40.0:
			pose = A.sample("block_stand", 0.2 + 0.5 * _ss(_r(f, 0.0, 10.0)), t, style, inf)       # asas abertas: guarda
		elif f < 70.0:
			pose = A.sample("block_crouch", 0.6, t, style, inf)                                    # junta o vento
			off.x = d * 0.1
		elif f < 190.0:
			var u := _bump(f, DV_HITS, 12.0, 12.0)
			var nm := "light" if int((f - 70.0) / 40.0) % 2 == 0 else "medium"
			pose = A.sample(nm, 0.3 + 0.7 * u, t, style, inf)
			off.x = d * (0.25 + 0.2 * float(clampi(int((f - 70.0) / 40.0), 0, 2)) + 0.3 * u)
		elif f < float(DV_FINAL) + 8.0:
			var k := _r(f, 190.0, float(DV_FINAL))
			pose = A.sample("air", 0.1 + 0.9 * k, t, style, inf)                                   # mergulho
			off.x = d * lerpf(0.5, 1.3, _ss(k))
			off.y = 1.8 * sin(minf(k, 1.0) * PI) * (1.0 - 0.0 * k)
		else:
			pose = A.sample("idle", 0.0, t, style, inf)
			off.x = d * 1.3
	else:
		if f < 8.0:
			pose = A.sample("idle", 0.0, t, style, inf)
		elif f < 70.0:
			var k := _r(f, 8.0, 40.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 0.9, k), 0.0, style, inf)                      # rebatido pelo vento
			off.x = d * 0.35 * _ss(k)
			off.y = 0.25 * sin(minf(k, 1.0) * PI)
		elif f < float(DV_FINAL):
			var h := _bump(f, DV_HITS, 3.0, 14.0)
			pose = A.sample("hit_light", 0.3 + 0.5 * h, 0.0, style, inf)
			off.x = d * (0.35 + 0.1 * h)
		else:
			var kf := _r(f, float(DV_FINAL), 262.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
			off.x = d * (0.45 + 2.2 * _ss(minf(kf * 1.3, 1.0)))
			off.y = 0.7 * sin(minf(kf * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _dv_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 2.0, 20.0)) * (1.0 - _ss(_r(f, 225.0, 255.0)))
	var w := {"dark": 0.08 * on, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(0.6, 0.8, 1.0, 0.14 * on)
	if f >= 8.0 and f < 18.0:
		w["flash"] = 0.6 * (1.0 - _r(f, 8.0, 18.0))
	if f >= float(DV_FINAL) and f < float(DV_FINAL) + 14.0:
		w["flash"] = 0.8 * (1.0 - _r(f, float(DV_FINAL), float(DV_FINAL) + 14.0))
	return w


static func _dv_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var d := float(dir)
	# o estalo das asas: anel de vento e rajada que empurra o rival
	if f == 8:
		vfx.ring(Vector3(a_x, 1.3, 0.3), WIND, 0.2, 4.2, 18, true)
		vfx.ring(Vector3(a_x + d * 0.4, 1.3, 0.3), WIND2, 0.2, 3.0, 14, true)
		vfx.flare(Vector3(a_x, 1.4, 0.3), Color(1, 1, 1, 1), 3.2, 10)
		vfx.burst(Vector3(a_x + d * 0.5, 1.3, 0.3), WIND, 36, 0.5, 24, 0.09)
	if f >= 8 and f < 40 and f % 3 == 0:
		vfx.speed_lines(Vector3(a_x + d * (0.6 + 0.04 * float(f - 8)), 1.3, 0.3), Color(WIND, 0.7), 6, 1.2, 10, false)
	# vento que se acumula na lâmina oculta
	if f >= 40 and f < 70 and f % 3 == 0:
		vfx.glow_fx(Vector3(a_x + d * 0.5, 1.2, 0.3), "flare_01", WIND, 0.2 + 0.03 * float(f - 40), 6, 1.2)
	# trilha de vento durante as investidas
	for i in 3:
		var hf: int = int(DV_HITS[i])
		if f >= hf - 10 and f < hf and f % 2 == 0:
			vfx.puff(Vector3(a_x + d * 0.3, 0.1, 0.3), Color(0.9, 0.95, 1.0, 0.3), 0.15, 0.4, 14, 0.015)
			vfx.speed_lines(Vector3(a_x + d * 0.6, 1.1, 0.3), Color(WIND, 0.6), 4, 1.0, 8, false)
	# mergulho: coluna de vento
	if f >= 190 and f < DV_FINAL and f % 2 == 0:
		vfx.glow_fx(Vector3(a_x + d * 1.0, 1.0 + 0.05 * float(f - 190), 0.3), "flare_01", WIND2, 0.35, 8, 1.2)


static func _dv_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "dan")
		vfx.slash_arc(p, WIND, -50.0, 3.2, 22, dir)
		vfx.ring(p, WIND, 0.3, 6.0, 24, true)
		vfx.ring(Vector3(v_x, 0.1, 0.0), WIND2, 0.4, 7.0, 28)
		vfx.flare(p, Color(1, 1, 1, 1), 3.6, 12)
		vfx.burst(p, WIND, 40, 0.5, 26, 0.1)
		return
	vfx.slash_arc(p, WIND, float((f % 3) * 30 - 30), 1.8, 12, dir)
	vfx.burst(p, WIND, 14, 0.28, 14, 0.06)
	vfx.impact(p, "hit", dir, false, "dan")


# ============================================================================ r1_intocavel: "Não consegue me tocar" (Razor)
## Cena do livro (6030): "você nunca vai me vencer se não conseguir me tocar". [C] Razor some e reaparece atrás do alvo, mão na
## coluna (estalo de ossos), arremesso; [A] mecânica "intocável": durante a primeira parte o alvo ainda pode atacar, mas todo
## golpe PARA NO AR e volta como dano nele (35 cada, até 3); [O] montagem.
const RI_VANISH := 44
const RI_APPEAR := 120
const RI_SPINE := 130
const RI_THROW := 190
const RI_FINAL := 250
const SHADOW := Color(0.55, 0.35, 0.95, 0.95)
const SHADOW2 := Color(0.85, 0.7, 1.0, 0.95)
const CAM_R1 := [
	[0, [0.8, 1.4, 4.6], [0.8, 1.2, 0], 26, 0, 0],
	[40, [0.8, 1.3, 3.8], [0.8, 1.2, 0], 22, 0, 0],
	[60, [0.9, 1.4, 5.2], [0.9, 1.2, 0], 30, 0, 0],          # ele sumiu: o palco vazio
	[112, [1.2, 1.3, 3.6], [1.2, 1.2, 0], 22, 2, 1],
	[124, [1.6, 1.4, 4.0], [1.9, 1.3, 0], 24, -2, 1],        # reaparece atrás do alvo
	[150, [1.5, 1.3, 4.2], [1.9, 1.3, 0], 26, 0, 1],
	[188, [1.4, 1.4, 4.8], [1.5, 1.3, 0], 28, 0, 1],
	[252, [1.6, 1.4, 4.6], [1.6, 1.3, 0], 28, 0, 1],
	[280, [1.2, 1.4, 5.4], [1.2, 1.2, 0], 30, 0, 0],
	[340, [1.2, 1.4, 5.4], [1.2, 1.2, 0], 30, 0, 0],
]


static func _ri_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	var face := 0
	if role == "attacker":
		if f < float(RI_VANISH):
			pose = A.sample("idle", 0.0, t, style, inf)
		elif f < float(RI_APPEAR):
			pose = A.sample("idle", 0.0, t, style, inf)                      # invisível: some da tela
			off.x = d * 2.4 * _ss(_r(f, float(RI_VANISH), float(RI_APPEAR) - 4.0))
		elif f < float(RI_THROW):
			var u := _bump(f, [RI_SPINE], 10.0, 30.0)
			pose = A.sample("light", 0.2 + 0.8 * u, t, style, inf)           # mão na coluna
			off.x = d * 2.4
		elif f < float(RI_FINAL) + 6.0:
			var k := _r(f, float(RI_THROW), float(RI_FINAL))
			pose = A.sample("heavy", clampf(_r(k, 0.7, 1.0), 0.0, 1.0), t, style, inf)
			off.x = d * (2.4 - 0.5 * _ss(_r(f, 230.0, float(RI_FINAL))))
		else:
			pose = A.sample("idle", 0.0, t, style, inf)
			off.x = d * 1.9
	else:
		if f < float(RI_APPEAR) - 6.0:
			pose = A.sample("block_stand", 0.4 + 0.1 * sin(f * 0.3), 0.0, style, inf)   # procura: não consegue tocá-lo
			off.x = -d * 0.0
		elif f < float(RI_THROW):
			var h := _bump(f, [RI_SPINE], 3.0, 40.0)
			pose = A.sample("hit_light" if h > 0.0 else "block_stand", 0.5 + 0.4 * h, 0.0, style, inf)
			off.x = d * 0.05 * h
			face = int(d)
		elif f < float(RI_FINAL):
			var kt := _r(f, float(RI_THROW), 222.0)
			pose = A.sample("hit_heavy", lerpf(0.1, 0.7, kt), 0.0, style, inf)      # arremessado
			off.x = -d * 1.6 * _ss(kt)
			off.y = 0.5 * sin(minf(kt, 1.0) * PI)
		else:
			var kf := _r(f, float(RI_FINAL), 296.0)
			pose = A.sample("hit_heavy", lerpf(0.3, 1.0, kf), 0.0, style, inf)
			off.x = -d * (1.6 - 3.0 * _ss(minf(kf * 1.3, 1.0)))
			off.y = 0.8 * sin(minf(kf * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": face, "yaw": 0.0}


static func _ri_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 4.0, 30.0)) * (1.0 - _ss(_r(f, 260.0, 285.0)))
	var w := {"dark": 0.12 + 0.18 * on, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(0.45, 0.25, 0.75, 0.14 * on)
	w["att_hide"] = f >= float(RI_VANISH) + 2.0 and f < float(RI_APPEAR) - 2.0
	if f >= float(RI_VANISH) and f < float(RI_VANISH) + 8.0:
		w["flash"] = 0.5 * (1.0 - _r(f, float(RI_VANISH), float(RI_VANISH) + 8.0))
	if f >= float(RI_FINAL) and f < float(RI_FINAL) + 14.0:
		w["flash"] = 0.8 * (1.0 - _r(f, float(RI_FINAL), float(RI_FINAL) + 14.0))
	return w


static func _ri_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var d := float(dir)
	if f == RI_VANISH:
		vfx.ring(Vector3(a_x, 1.1, 0.3), SHADOW, 0.2, 3.2, 18, true)
		vfx.burst(Vector3(a_x, 1.2, 0.3), SHADOW, 30, 0.35, 26, 0.08)
		vfx.flare(Vector3(a_x, 1.2, 0.3), SHADOW2, 2.6, 8)
	# o palco "vazio": só um rastro de sombra cruza o campo até as costas do alvo
	if f > RI_VANISH and f < RI_APPEAR and f % 3 == 0:
		var k := _ss(_r(float(f), float(RI_VANISH), float(RI_APPEAR) - 4.0))
		vfx.puff(Vector3(a_x + d * 2.4 * k, 0.15, 0.3), Color(0.12, 0.06, 0.2, 0.4), 0.2, 0.6, 18, 0.02)
		vfx.glow_fx(Vector3(a_x + d * 2.4 * k, 1.1, 0.3), "flare_01", SHADOW, 0.18, 8, 1.1)
	if f == RI_APPEAR:
		var bx := d_x + d * 0.8
		vfx.ring(Vector3(bx, 1.1, 0.3), SHADOW, 0.2, 3.0, 16, true)
		vfx.flare(Vector3(bx, 1.2, 0.3), SHADOW2, 2.4, 8)
	# a mão nas costas: fios de sombra sobem pela coluna
	if f >= RI_APPEAR and f < RI_THROW and f % 4 == 0:
		vfx.glow_fx(Vector3(d_x + d * 0.1, 0.9 + 0.012 * float(f - RI_APPEAR), 0.4), "flare_01", SHADOW2, 0.16, 10, 1.1)


static func _ri_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var d := float(dir)
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "backlash":
		# o golpe do alvo para no ar diante de Razor e volta contra ele
		var wall := Vector3(v_x - d * 0.55, 1.3 + vic_y, 0.45)
		vfx.ring(wall, SHADOW, 0.2, 2.0, 12, true)
		vfx.burst(wall, SHADOW2, 16, 0.3, 14, 0.07)
		vfx.flare(wall, Color(1, 1, 1, 0.9), 1.4, 6)
		vfx.impact(p, "hit", int(-d), false, "razor")
		return
	if fx == "spine":
		vfx.impact(p, "heavy", dir, true, "razor")
		vfx.ring(p, SHADOW2, 0.2, 2.8, 16, true)
		vfx.burst(p, Color(0.95, 0.92, 0.85, 1), 22, 0.4, 18, 0.07)   # estalo de ossos
		return
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "razor")
		vfx.slash_arc(p, SHADOW2, 30.0, 3.2, 22, dir)
		vfx.ring(p, SHADOW, 0.3, 6.0, 24, true)
		vfx.ring(Vector3(v_x, 0.1, 0.0), SHADOW, 0.4, 6.5, 28)
		vfx.flare(p, Color(1, 1, 1, 1), 3.4, 12)
		vfx.burst(p, SHADOW, 40, 0.5, 26, 0.1)
		return
	vfx.slash_arc(p, SHADOW2, -20.0, 2.0, 14, dir)
	vfx.burst(p, SHADOW, 18, 0.3, 18, 0.06)
	vfx.impact(p, "hit", dir, false, "razor")


# ============================================================================ r3_estalo: "O Estalo" (Razor)
## Cena do livro (16322-16326): corpo rachado como porcelana, coração dourado pulsando; ele ESTALA OS DEDOS e o mundo astral
## desfaz; Trinity "acorda" com o buraco da mão de Razor no corpo. [C] estalo + buraco; [A] "dois quadros de realidade": a
## primeira parte é uma luta fantasma SEM dano (os golpes ficam registrados) e o estalo cobra tudo de uma vez; [O] montagem.
const RE_GHOST := [100, 130, 160, 190]
const RE_SNAP := 250
const RE_FINAL := 300
const PORC := Color(1.0, 0.82, 0.35, 0.95)
const GHOST := Color(0.75, 0.88, 1.0, 0.7)
const CAM_R3 := [
	[0, [0.6, 1.4, 3.4], [0.0, 1.3, 0], 22, 0, 0],
	[50, [0.2, 1.4, 2.4], [0.0, 1.3, 0], 15, 0, 0],          # corpo rachado, coração dourado
	[90, [0.8, 1.3, 4.6], [0.8, 1.2, 0], 26, 0, 0],
	[130, [0.8, 1.3, 4.2], [0.8, 1.2, 0], 24, 3, 1],
	[190, [0.8, 1.3, 4.4], [0.8, 1.2, 0], 26, -3, 1],
	[226, [0.0, 1.5, 3.0], [-0.1, 1.5, 0], 18, 0, 0],        # a mão se ergue
	[246, [0.3, 1.5, 2.4], [-0.2, 1.5, 0], 14, 0, 0],        # o estalo
	[262, [0.9, 1.3, 4.4], [0.9, 1.2, 0], 26, 0, 1],
	[298, [1.0, 1.3, 3.0], [1.1, 1.3, 0], 20, 0, 1],
	[322, [1.0, 1.3, 5.2], [0.8, 1.2, 0], 30, 0, 0],
	[380, [1.0, 1.3, 5.2], [0.8, 1.2, 0], 30, 0, 0],
]


static func _re_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	var face := 0
	if role == "attacker":
		if f < 70.0:
			pose = A.sample("idle", 0.0, t, style, inf)
		elif f < 215.0:
			var u := _bump(f, RE_GHOST, 10.0, 12.0)
			var nm := "light" if int((f - 70.0) / 30.0) % 2 == 0 else "medium"
			pose = A.sample(nm, 0.25 + 0.75 * u, t, style, inf)
			off.x = d * (0.6 + 0.5 * _ss(_r(f, 70.0, 100.0)) + 0.15 * sin(f * 0.2))
		elif f < float(RE_SNAP) + 4.0:
			pose = A.sample("light", lerpf(0.2, 0.6, _r(f, 215.0, float(RE_SNAP))), t, style, inf)   # mão erguida, pronta para o estalo
			off.x = d * 0.9
		elif f < float(RE_FINAL) - 14.0:
			pose = A.sample("idle", 0.0, t, style, inf)
			off.x = d * 0.9
		elif f < float(RE_FINAL) + 8.0:
			var k := _r(f, float(RE_FINAL) - 14.0, float(RE_FINAL))
			pose = A.sample("heavy", lerpf(0.2, 1.0, k), t, style, inf)                              # a mão atravessa
			off.x = d * (0.9 + 0.35 * _ss(k))
		else:
			pose = A.sample("heavy", 1.0, t, style, inf)
			off.x = d * 1.25
	else:
		if f < 70.0:
			pose = A.sample("idle", 0.0, t, style, inf)
		elif f < 215.0:
			var h := _bump(f, RE_GHOST, 3.0, 12.0)
			pose = A.sample("hit_light" if h > 0.2 else "block_stand", 0.2 + 0.4 * h, 0.0, style, inf)   # luta fantasma: reage ao nada
			off.x = d * 0.05 * h
		elif f < float(RE_SNAP):
			pose = A.sample("block_stand", 0.6, 0.0, style, inf)
		elif f < float(RE_FINAL):
			var k := _r(f, float(RE_SNAP), 290.0)
			pose = A.sample("hit_heavy", lerpf(0.1, 0.55, k), 0.0, style, inf)                      # "acorda" ferido, de joelhos
			off.x = d * 0.12 * k
		else:
			var kf := _r(f, float(RE_FINAL), 350.0)
			pose = A.sample("hit_heavy", lerpf(0.5, 1.0, kf), 0.0, style, inf)
			off.x = d * 2.4 * _ss(minf(kf * 1.3, 1.0))
			off.y = 0.7 * sin(minf(kf * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": face, "yaw": 0.0}


static func _re_world(f: float) -> Dictionary:
	var ghost := _ss(_r(f, 60.0, 90.0)) * (1.0 - _ss(_r(f, 236.0, float(RE_SNAP))))
	var w := {"dark": 0.1 + 0.2 * _ss(_r(f, 0.0, 40.0)), "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(0.7, 0.85, 1.0, 0.22 * ghost)              # o "primeiro quadro": mundo pálido de fantasma
	if f >= float(RE_SNAP) - 2.0 and f < float(RE_SNAP) + 16.0:
		w["flash"] = 1.0 * (1.0 - _r(f, float(RE_SNAP) - 2.0, float(RE_SNAP) + 16.0))    # o mundo implode
	if f >= float(RE_FINAL) and f < float(RE_FINAL) + 14.0:
		w["flash"] = 0.7 * (1.0 - _r(f, float(RE_FINAL), float(RE_FINAL) + 14.0))
	if f >= 20.0 and f < float(RE_SNAP):
		w["gold"] = 0.25 * _ss(_r(f, 20.0, 60.0))
	return w


static func _re_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var d := float(dir)
	# corpo rachado como porcelana: o coração dourado pulsa pelas frestas
	if f < 215 and f % 6 == 0:
		var pulse := 0.5 + 0.5 * sin(float(f) * 0.25)
		vfx.glow_fx(Vector3(a_x + d * 0.02, 1.3, 0.3), "flare_01", PORC, 0.25 + 0.35 * pulse, 8, 1.2)
	if f >= 8 and f < 60 and f % 9 == 0:
		vfx.burst(Vector3(a_x + randf_range(-0.2, 0.2), 0.9 + randf_range(0.0, 0.8), 0.3), Color(0.95, 0.9, 0.85, 0.9), 5, 0.12, 12, 0.03)   # estilhaços de porcelana
	# a mão ergue-se: brilho nos dedos
	if f >= 220 and f < RE_SNAP and f % 3 == 0:
		vfx.glow_fx(Vector3(a_x + d * 0.7, 1.5, 0.4), "flare_01", PORC, 0.1 + 0.02 * float(f - 220), 6, 1.2)
	if f == RE_SNAP:
		vfx.ring(Vector3(a_x + d * 0.7, 1.5, 0.4), Color(1, 1, 1, 1), 0.1, 9.0, 18, true)
		vfx.ring(Vector3(a_x + d * 0.7, 1.5, 0.4), PORC, 0.1, 6.0, 22, true)
		vfx.flare(Vector3(a_x + d * 0.7, 1.5, 0.4), Color(1, 1, 1, 1), 5.0, 12)
		vfx.shock_ring(Vector3(a_x, 0.0, 0.3), PORC, 6.0, 30)


static func _re_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var d := float(dir)
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "ghost":
		# golpe fantasma: anel pálido e fagulhas frias, sem impacto de verdade (o dano só vem no estalo)
		vfx.ring(p, GHOST, 0.2, 1.6, 12, true)
		vfx.burst(p, GHOST, 8, 0.2, 12, 0.04)
		vfx.slash_arc(p, GHOST, float((f % 3) * 40 - 40), 1.6, 10, dir)
		return
	if fx == "snap":
		# o estalo cobra tudo: todos os golpes fantasma acontecem de uma vez no corpo do alvo
		vfx.impact(p, "heavy", dir, true, "razor")
		for i in 4:
			vfx.slash_arc(p, PORC, float(i * 45 - 70), 2.6, 16, dir)
		vfx.ring(p, PORC, 0.3, 5.5, 22, true)
		vfx.burst(p, PORC, 44, 0.5, 26, 0.1)
		return
	vfx.impact(p, "heavy", dir, true, "razor")
	vfx.ring(p, PORC, 0.3, 4.0, 22, true)
	vfx.ring(Vector3(v_x, 0.1, 0.0), PORC, 0.4, 7.0, 28)
	vfx.flare(p, Color(1, 1, 1, 1), 3.6, 12)
	vfx.burst(p, Color(1.0, 0.6, 0.2, 1), 36, 0.45, 26, 0.1)     # o buraco da mão atravessando o ventre


# ============================================================================ c3_escudo: "Eu não vou fugir mais" (Caesar)
## Cena do livro (7542): Caesar, como pantera, se joga na frente de um golpe para salvar Penélope. [C] a pantera na frente do
## golpe; [A] contra-ataque (também contra projéteis): ele RECEBE metade do dano do golpe (nunca letal) e a pantera devolve em
## dobro, somado aos cortes; [O] montagem (claro dourado + garras).
const CS_HITS := [78, 108, 138]
const CS_FINAL := 200
const CGOLD := Color(1.0, 0.82, 0.38, 0.95)
const CGOLD2 := Color(1.0, 0.95, 0.75, 0.95)
const CAM_C3 := [
	[0, [0.2, 1.3, 3.4], [0.5, 1.2, 0], 22, 0, 0],
	[16, [-0.2, 1.3, 2.6], [0.2, 1.3, 0], 16, 2, 1],         # ele se joga na frente: toma o golpe
	[44, [0.2, 1.3, 3.6], [0.6, 1.2, 0], 22, 0, 0],
	[76, [0.4, 1.3, 3.4], [0.8, 1.2, 0], 22, 3, 1],
	[130, [0.5, 1.3, 3.4], [0.9, 1.2, 0], 22, -3, 1],
	[166, [0.2, 1.6, 4.0], [0.9, 1.4, 0], 24, 0, 0],
	[198, [0.6, 1.3, 3.0], [1.1, 1.2, 0], 18, 0, 1],
	[222, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
	[280, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
]


static func _cs_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	if role == "attacker":
		if f < 40.0:
			var k := _r(f, 0.0, 40.0)
			pose = A.sample("hit_light", lerpf(0.7, 0.2, k), 0.0, style, inf)                       # toma o golpe de frente
			off.x = d * 0.2 * _ss(_r(f, 0.0, 14.0)) * (1.0 - k)
		elif f < 70.0:
			pose = A.sample("block_crouch", 0.7, t, style, inf)                                    # vira pantera: agacha e salta
		elif f < 180.0:
			var u := _bump(f, CS_HITS, 12.0, 12.0)
			pose = A.sample("light" if int((f - 70.0) / 30.0) % 2 == 0 else "medium", 0.3 + 0.7 * u, t, style, inf)
			off.x = d * (0.2 + 0.2 * float(clampi(int((f - 70.0) / 30.0), 0, 2)) + 0.25 * u)
		elif f < float(CS_FINAL) + 8.0:
			var kk := _r(f, 168.0, float(CS_FINAL))
			pose = A.sample("air", 0.1 + 0.9 * kk, t, style, inf)
			off.x = d * lerpf(0.6, 1.2, _ss(kk))
			off.y = 1.0 * sin(minf(kk, 1.0) * PI)
		else:
			pose = A.sample("idle", 0.0, t, style, inf)
			off.x = d * 1.2
	else:
		if f < 14.0:
			pose = A.sample("idle", 0.0, 0.0, style, inf)
		elif f < 70.0:
			pose = A.sample("block_stand", 0.5, 0.0, style, inf)                                    # golpe barrado por Caesar
			off.x = 0.0
		elif f < float(CS_FINAL):
			var h := _bump(f, CS_HITS, 3.0, 14.0)
			pose = A.sample("hit_light", 0.3 + 0.5 * h, 0.0, style, inf)
			off.x = d * (0.2 + 0.1 * h)
		else:
			var kf := _r(f, float(CS_FINAL), 250.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
			off.x = d * (0.3 + 2.2 * _ss(minf(kf * 1.3, 1.0)))
			off.y = 0.7 * sin(minf(kf * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _cs_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 4.0, 24.0)) * (1.0 - _ss(_r(f, 205.0, 235.0)))
	var w := {"dark": 0.08 * on, "flash": 0.0, "gold": 0.3 * on, "sky": 0.0}
	if f >= 12.0 and f < 22.0:
		w["flash"] = 0.5 * (1.0 - _r(f, 12.0, 22.0))
	if f >= float(CS_FINAL) and f < float(CS_FINAL) + 14.0:
		w["flash"] = 0.8 * (1.0 - _r(f, float(CS_FINAL), float(CS_FINAL) + 14.0))
	return w


static func _cs_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var d := float(dir)
	if f == 12:
		# o golpe é detido no peito de Caesar: anel dourado e faíscas
		vfx.ring(Vector3(a_x + d * 0.3, 1.2, 0.4), CGOLD, 0.2, 3.0, 14, true)
		vfx.burst(Vector3(a_x + d * 0.3, 1.2, 0.4), CGOLD2, 24, 0.4, 20, 0.07)
		vfx.flare(Vector3(a_x + d * 0.3, 1.2, 0.4), Color(1, 1, 1, 1), 2.4, 8)
	if f >= 30 and f < 70 and f % 4 == 0:
		vfx.glow_fx(Vector3(a_x + randf_range(-0.2, 0.2), 0.6 + randf_range(0.0, 1.0), 0.3), "flare_01", CGOLD, 0.2, 14, 1.2)   # a transformação
	if f == 70:
		vfx.ring(Vector3(a_x, 0.1, 0.3), CGOLD, 0.3, 3.5, 20)
	for i in 3:
		var hf: int = int(CS_HITS[i])
		if f >= hf - 8 and f < hf and f % 2 == 0:
			vfx.speed_lines(Vector3(a_x + d * 0.6, 1.0, 0.3), Color(CGOLD, 0.6), 4, 1.0, 8, false)
	if f >= 168 and f < CS_FINAL and f % 2 == 0:
		vfx.glow_fx(Vector3(a_x + d * 0.9, 1.0 + 0.8 * sin(float(f - 168) / 32.0 * PI), 0.3), "flare_01", CGOLD, 0.35, 8, 1.2)


static func _cs_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "caesar")
		vfx.slash_arc(p, CGOLD, 40.0, 3.2, 22, dir)
		vfx.slash_arc(p, CGOLD2, -40.0, 3.0, 22, dir)
		vfx.ring(p, CGOLD, 0.3, 6.0, 24, true)
		vfx.ring(Vector3(v_x, 0.1, 0.0), CGOLD, 0.4, 7.0, 28)
		vfx.flare(p, Color(1, 1, 1, 1), 3.6, 12)
		vfx.burst(p, CGOLD, 40, 0.5, 26, 0.1)
		return
	for i in 3:
		vfx.slash_arc(p + Vector3(0, 0.1 * float(i - 1), 0), CGOLD2, float(i * 22 - 22) + float((f % 3) * 10), 1.6, 10, dir)   # três garras
	vfx.burst(p, CGOLD, 14, 0.28, 14, 0.06)
	vfx.impact(p, "hit", dir, false, "caesar")


# ============================================================================ t3_resposta: "Resposta ao Estalo" (Trinity)
## Cena do livro (16289): a espada de Lumina atravessa o peito de Razor por trás. [C] espada atravessando por trás; [A] ultimate de
## RESGATE/leitura: só dispara se o rival usar uma ultimate durante a postura; a cena dele é cancelada, Trinity some (clarividência),
## reaparece atrás dele e o atravessa; o medidor do rival zera e ela ganha 50; [O] montagem.
const TR_APPEAR := 56
const TR_HITS := [80, 120]
const TR_FINAL := 190
const LUMI := Color(1.0, 0.88, 0.5, 0.95)
const LUMI2 := Color(1.0, 1.0, 0.92, 0.95)
const CAM_T3 := [
	[0, [0.4, 1.4, 3.4], [0.8, 1.3, 0], 22, 0, 0],
	[24, [0.2, 1.4, 2.4], [0.0, 1.5, 0], 15, 0, 0],          # os olhos: ela viu
	[52, [0.9, 1.3, 4.6], [0.9, 1.2, 0], 28, 0, 0],          # some: palco com o rival congelado
	[66, [1.7, 1.4, 5.0], [1.6, 1.3, 0], 28, -2, 1],         # reaparece atrás (os dois no quadro)
	[110, [1.7, 1.3, 4.6], [1.6, 1.3, 0], 26, 2, 1],
	[188, [1.7, 1.3, 4.8], [1.6, 1.3, 0], 28, 0, 1],
	[214, [1.0, 1.3, 5.0], [0.8, 1.2, 0], 30, 0, 0],
	[270, [1.0, 1.3, 5.0], [0.8, 1.2, 0], 30, 0, 0],
]


static func _tr_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	if role == "attacker":
		if f < float(TR_APPEAR) - 8.0:
			pose = A.sample("sp_aura_read", lerpf(0.0, 0.8, _r(f, 0.0, 30.0)), t, style, inf)     # clarividência
			off.x = d * 0.0
		elif f < float(TR_APPEAR):
			pose = A.sample("idle", 0.0, t, style, inf)
		elif f < float(TR_FINAL) + 10.0:
			var u := _bump(f, TR_HITS, 8.0, 14.0)
			pose = A.sample("heavy", 0.7 + 0.3 * u, t, style, inf)                                  # estocada: espada atravessa
			off.x = d * 2.2
		else:
			pose = A.sample("idle", 0.0, t, style, inf)
			off.x = d * 2.2
	else:
		if f < float(TR_HITS[0]) - 4.0:
			pose = A.sample("heavy", 0.35 if f < 20.0 else 0.4, 0.0, style, inf)                  # congelado no meio da própria ultimate
		elif f < float(TR_FINAL):
			var h := _bump(f, TR_HITS, 3.0, 16.0)
			pose = A.sample("hit_heavy", 0.3 + 0.3 * h, 0.0, style, inf)
			off.x = d * 0.05 * h
		else:
			var kf := _r(f, float(TR_FINAL), 240.0)
			pose = A.sample("hit_heavy", lerpf(0.4, 1.0, kf), 0.0, style, inf)
			off.x = -d * 1.6 * _ss(minf(kf * 1.3, 1.0))
			off.y = 0.6 * sin(minf(kf * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _tr_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 4.0, 24.0)) * (1.0 - _ss(_r(f, 196.0, 226.0)))
	var w := {"dark": 0.1 * on, "flash": 0.0, "gold": 0.28 * on, "sky": 0.0}
	w["att_hide"] = f >= float(TR_APPEAR) - 8.0 and f < float(TR_APPEAR) - 1.0
	if f >= float(TR_APPEAR) - 8.0 and f < float(TR_APPEAR):
		w["flash"] = 0.4 * (1.0 - _r(f, float(TR_APPEAR) - 8.0, float(TR_APPEAR)))
	if f >= float(TR_FINAL) and f < float(TR_FINAL) + 14.0:
		w["flash"] = 0.8 * (1.0 - _r(f, float(TR_FINAL), float(TR_FINAL) + 14.0))
	return w


static func _tr_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var d := float(dir)
	if f >= 4 and f < 40 and f % 5 == 0:
		vfx.glow_fx(Vector3(a_x + d * 0.05, 1.6, 0.4), "flare_01", LUMI, 0.16, 10, 1.2)           # olhos acesos
	if f == TR_APPEAR - 8:
		vfx.ring(Vector3(a_x, 1.1, 0.3), LUMI, 0.2, 3.0, 16, true)
		vfx.burst(Vector3(a_x, 1.2, 0.3), LUMI2, 26, 0.35, 22, 0.07)
	if f > TR_APPEAR - 8 and f < TR_APPEAR and f % 2 == 0:
		vfx.speed_lines(Vector3(a_x + d * (0.3 + 0.07 * float(f - 48)) * 4.0, 1.2, 0.3), Color(LUMI, 0.6), 4, 1.4, 8, false)
	if f == TR_APPEAR:
		var bx := d_x + d * 0.7
		vfx.ring(Vector3(bx, 1.2, 0.3), LUMI, 0.2, 3.0, 16, true)
		vfx.flare(Vector3(bx, 1.3, 0.3), Color(1, 1, 1, 1), 2.6, 8)
	# a lâmina dourada brilha enquanto atravessa
	if f >= TR_APPEAR and f < TR_FINAL and f % 4 == 0:
		vfx.glow_fx(Vector3(d_x + d * 0.2, 1.3, 0.45), "flare_01", LUMI, 0.3, 8, 1.3)


static func _tr_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var d := float(dir)
	var p := Vector3(v_x, 1.25 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "trinity")
		vfx.slash_arc(p, LUMI, 0.0, 3.4, 22, dir)
		vfx.ring(p, LUMI, 0.3, 6.0, 24, true)
		vfx.ring(Vector3(v_x, 0.1, 0.0), LUMI, 0.4, 7.0, 28)
		vfx.flare(p, Color(1, 1, 1, 1), 3.6, 12)
		vfx.burst(p, LUMI, 40, 0.5, 26, 0.1)
		return
	vfx.impact(p, "heavy", dir, true, "trinity")
	vfx.slash_arc(p, LUMI2, 0.0, 2.2, 14, dir)
	vfx.burst(Vector3(v_x - d * 0.3, 1.25 + vic_y, 0.5), LUMI, 20, 0.35, 16, 0.07)   # a ponta da lâmina sai pelo peito
	vfx.ring(p, LUMI, 0.2, 2.2, 12, true)


# ============================================================================ l1_coroas: "Todas as Coroas" (Lena)
## Cena do livro (571-1040): as coroas de espinhos de todos estão ligadas à do líder por uma rede de fios luminosos; um corte só no
## ponto certo derruba tudo. [C] rede de fios que liga alvo e sombras à coroa; [A] VÍNCULO com escolha: a rede mostra dois nós
## (botões de forma A/B); o certo brilha mais. Acertou = a rede desaba toda (320); errou = os fios chicoteiam de volta (140);
## [O] montagem.
const LC_CHOICE := [100, 170]
const LC_CUT := 200
const LC_FINAL := 300
const CROWN := Color(1.0, 0.9, 0.5, 0.95)
const CROWN2 := Color(0.65, 0.42, 1.0, 0.95)
const CAM_L1 := [
	[0, [0.7, 1.5, 4.2], [0.7, 1.5, 0], 24, 0, 0],
	[60, [0.7, 1.8, 4.6], [0.7, 1.7, 0], 28, 0, 0],          # a rede inteira
	[110, [0.7, 1.8, 4.4], [0.7, 1.7, 0], 26, 0, 0],
	[190, [0.7, 1.6, 4.0], [0.7, 1.5, 0], 24, 2, 1],
	[204, [0.8, 1.5, 3.2], [0.9, 1.4, 0], 20, -2, 1],
	[260, [0.8, 1.6, 4.8], [0.8, 1.5, 0], 28, 0, 0],
	[298, [0.9, 1.4, 3.4], [1.0, 1.3, 0], 20, 0, 1],
	[322, [0.9, 1.4, 5.0], [0.7, 1.3, 0], 30, 0, 0],
	[380, [0.9, 1.4, 5.0], [0.7, 1.3, 0], 30, 0, 0],
]


static func _lc_node(which: int, d_x: float) -> Vector3:
	return Vector3(d_x + (-0.9 if which == 1 else 0.9), 2.1, 0.45)


static func _lc_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	if role == "attacker":
		if f < float(LC_CUT) - 20.0:
			pose = A.sample("sp_aura_read", lerpf(0.0, 0.9, _r(f, 0.0, 80.0)), t, style, inf)     # mostra a rede
			off.x = d * 0.2
		elif f < float(LC_CUT) + 8.0:
			var u := _ss(_r(f, float(LC_CUT) - 20.0, float(LC_CUT)))
			pose = A.sample("light", 0.2 + 0.8 * u, t, style, inf)                                  # o corte
			off.x = d * (0.2 + 0.4 * u)
		elif f < float(LC_FINAL) - 10.0:
			pose = A.sample("idle", 0.0, t, style, inf)
			off.x = d * 0.6
		else:
			var k := _r(f, float(LC_FINAL) - 10.0, float(LC_FINAL))
			pose = A.sample("heavy", lerpf(0.2, 1.0, k), t, style, inf)
			off.x = d * (0.6 + 0.3 * _ss(k))
	else:
		if f < float(LC_CUT):
			pose = A.sample("block_stand", 0.4 + 0.1 * sin(f * 0.15), 0.0, style, inf)           # preso na rede
		elif f < float(LC_FINAL):
			var h := _bump(f, [LC_CUT, LC_CUT + 40, LC_CUT + 70], 3.0, 14.0)
			pose = A.sample("hit_light", 0.3 + 0.5 * h, 0.0, style, inf)
			off.x = d * 0.1 * h
		else:
			var kf := _r(f, float(LC_FINAL), 350.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
			off.x = d * 2.2 * _ss(minf(kf * 1.3, 1.0))
			off.y = 0.6 * sin(minf(kf * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _lc_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 4.0, 40.0)) * (1.0 - _ss(_r(f, 305.0, 335.0)))
	var w := {"dark": 0.22 * on, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(0.9, 0.8, 0.45, 0.12 * on)
	if f >= float(LC_CUT) and f < float(LC_CUT) + 10.0:
		w["flash"] = 0.5 * (1.0 - _r(f, float(LC_CUT), float(LC_CUT) + 10.0))
	if f >= float(LC_FINAL) and f < float(LC_FINAL) + 14.0:
		w["flash"] = 0.8 * (1.0 - _r(f, float(LC_FINAL), float(LC_FINAL) + 14.0))
	return w


static func _lc_thread(vfx, a: Vector3, b: Vector3, col: Color, n: int, sz: float) -> void:
	for i in n:
		var k := float(i) / float(maxi(n - 1, 1))
		vfx.glow_fx(a.lerp(b, k) + Vector3(0, 0.12 * sin(k * PI), 0.1), "flare_01", col, sz, 10, 1.4)


static func _lc_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var vc := Vector3(d_x, 1.6, 0.35)               # a coroa do alvo
	var n1 := _lc_node(1, d_x)
	var n2 := _lc_node(2, d_x)
	# a rede: fios luminosos ligam a coroa de Lena, as sombras (nós) e a coroa do alvo
	if f >= 8 and f < LC_CUT and f % 3 == 0:
		var grow := _ss(_r(float(f), 8.0, 70.0))
		_lc_thread(vfx, Vector3(a_x, 1.7, 0.35), n1, CROWN, int(12.0 * grow) + 1, 0.3)
		_lc_thread(vfx, Vector3(a_x, 1.7, 0.35), n2, CROWN, int(12.0 * grow) + 1, 0.3)
		_lc_thread(vfx, n1, vc, CROWN2, int(10.0 * grow) + 1, 0.26)
		_lc_thread(vfx, n2, vc, CROWN2, int(10.0 * grow) + 1, 0.26)
	# os dois nós pulsam; o ponto CERTO (cur_truth) brilha mais, o errado só tremula
	if f >= 40 and f < LC_CUT and f % 2 == 0:
		var pulse := 0.5 + 0.5 * sin(float(f) * 0.4)
		for w in [1, 2]:
			var big: bool = (cur_truth == w) or cur_truth == 0
			vfx.glow_fx(_lc_node(w, d_x), "flare_01", CROWN if big else CROWN2, (0.9 + 0.6 * pulse) if big else 0.4, 6, 1.5)
	if f == LC_CUT:
		var cn := _lc_node(cur_choice if cur_choice > 0 else 1, d_x)
		vfx.ring(cn, Color(1, 1, 1, 1), 0.1, 3.0, 14, true)
		vfx.slash_arc(cn, CROWN, 20.0, 2.6, 14, dir)
		vfx.flare(cn, Color(1, 1, 1, 1), 2.4, 8)
		if cur_choice == cur_truth:
			# acertou: a rede inteira desaba em cascata
			vfx.ring(vc, CROWN, 0.2, 5.0, 22, true)
			vfx.shock_ring(Vector3(d_x, 0.0, 0.3), CROWN, 4.0, 24)
		else:
			# errou: os fios chicoteiam de volta para Lena
			vfx.burst(Vector3(a_x, 1.7, 0.35), CROWN2, 26, 0.4, 20, 0.08)
			vfx.ring(Vector3(a_x, 1.7, 0.35), CROWN2, 0.2, 3.0, 14, true)
	if f > LC_CUT and f < LC_CUT + 40 and f % 4 == 0 and cur_choice == cur_truth:
		vfx.burst(vc + Vector3(randf_range(-1.0, 1.0), randf_range(-0.6, 0.6), 0), CROWN, 8, 0.2, 14, 0.05)   # destroços da rede


static func _lc_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.4 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "lena")
		vfx.slash_arc(p, CROWN, 0.0, 3.2, 22, dir)
		vfx.ring(p, CROWN, 0.3, 6.0, 24, true)
		vfx.ring(Vector3(v_x, 0.1, 0.0), CROWN2, 0.4, 7.0, 28)
		vfx.flare(p, Color(1, 1, 1, 1), 3.4, 12)
		vfx.burst(p, CROWN, 36, 0.5, 26, 0.1)
		return
	vfx.slash_arc(p, CROWN, float((f % 3) * 30 - 30), 1.8, 12, dir)
	vfx.burst(p, CROWN2, 14, 0.3, 14, 0.06)
	vfx.impact(p, "hit", dir, false, "lena")


# ============================================================================ l3_adaga: "Adaga Lançada por Magia" (Lena)
## Cena do livro (~940): a adaga cerimonial é lançada por magia. [C] adaga guiada pela magia; [A] ela voa em 3 passagens pelo
## alvo, volta à mão e o corte final a CRAVA: sangramento depois da cena (12 a cada 0,5 s por 3 s = 72); [O] montagem.
const LA_THROW := 56
const LA_HITS := [110, 150, 190]
const LA_BACK := 232
const LA_FINAL := 268
const DAGGER := Color(0.85, 0.72, 1.0, 0.95)
const DAGGER2 := Color(1.0, 0.95, 0.7, 0.95)
const CAM_L3 := [
	[0, [0.5, 1.4, 3.4], [0.5, 1.4, 0], 22, 0, 0],
	[40, [0.2, 1.5, 2.6], [0.4, 1.5, 0], 16, 0, 0],
	[64, [0.7, 1.5, 4.4], [0.7, 1.4, 0], 26, 2, 1],
	[130, [0.7, 1.5, 4.0], [0.8, 1.4, 0], 24, -2, 1],
	[200, [0.7, 1.5, 4.6], [0.6, 1.4, 0], 28, 0, 1],
	[250, [0.5, 1.4, 3.0], [0.4, 1.4, 0], 18, 0, 0],
	[268, [0.8, 1.3, 3.2], [0.9, 1.3, 0], 20, 0, 1],
	[294, [0.8, 1.3, 5.0], [0.7, 1.2, 0], 30, 0, 0],
	[340, [0.8, 1.3, 5.0], [0.7, 1.2, 0], 30, 0, 0],
]


static func _la_dagger(f: int, a_x: float, d_x: float, dir: int) -> Vector3:
	var d := float(dir)
	var hand := Vector3(a_x + d * 0.5, 1.4, 0.45)
	var tgt := Vector3(d_x, 1.3, 0.45)
	if f < LA_THROW:
		return Vector3(a_x + d * 0.3, 1.9 + 0.05 * sin(float(f) * 0.2), 0.45)     # levita sobre a mão
	if f < 100:
		return hand.lerp(tgt, _ss(_r(float(f), float(LA_THROW), 100.0)))
	if f < LA_BACK - 22:
		var k := float(f - 100) / 90.0                                         # passagens em laço pelo alvo
		return tgt + Vector3(d * 0.9 * sin(k * TAU * 1.5), 0.5 * sin(k * TAU * 3.0), 0.0)
	if f < LA_BACK:
		return tgt.lerp(hand, _ss(_r(float(f), float(LA_BACK) - 22.0, float(LA_BACK))))
	return hand


static func _la_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	if role == "attacker":
		if f < float(LA_THROW) - 8.0:
			pose = A.sample("sp_aura_read", lerpf(0.0, 0.8, _r(f, 0.0, 40.0)), t, style, inf)
		elif f < float(LA_THROW) + 14.0:
			pose = A.sample("light", lerpf(0.2, 1.0, _r(f, float(LA_THROW) - 8.0, float(LA_THROW) + 4.0)), t, style, inf)   # o arremesso
			off.x = d * 0.1
		elif f < float(LA_FINAL) - 14.0:
			pose = A.sample("block_stand", 0.5 + 0.2 * sin(f * 0.1), t, style, inf)                                       # guia a adaga
			off.x = d * 0.1
		elif f < float(LA_FINAL) + 10.0:
			var k := _r(f, float(LA_FINAL) - 14.0, float(LA_FINAL))
			pose = A.sample("heavy", lerpf(0.2, 1.0, k), t, style, inf)
			off.x = d * (0.1 + 0.6 * _ss(k))
		else:
			pose = A.sample("idle", 0.0, t, style, inf)
			off.x = d * 0.7
	else:
		if f < float(LA_THROW):
			pose = A.sample("idle", 0.0, 0.0, style, inf)
		elif f < float(LA_FINAL):
			var h := _bump(f, LA_HITS, 3.0, 12.0)
			pose = A.sample("hit_light" if h > 0.2 else "block_stand", 0.3 + 0.5 * h, 0.0, style, inf)
			off.x = d * 0.1 * h
		else:
			var kf := _r(f, float(LA_FINAL), 320.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
			off.x = d * (0.1 + 2.0 * _ss(minf(kf * 1.3, 1.0)))
			off.y = 0.5 * sin(minf(kf * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _la_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 4.0, 30.0)) * (1.0 - _ss(_r(f, 275.0, 305.0)))
	var w := {"dark": 0.18 * on, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(0.7, 0.55, 1.0, 0.12 * on)
	if f >= float(LA_FINAL) and f < float(LA_FINAL) + 14.0:
		w["flash"] = 0.8 * (1.0 - _r(f, float(LA_FINAL), float(LA_FINAL) + 14.0))
	return w


static func _la_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	if f < LA_BACK + 20:
		var pos := _la_dagger(f, a_x, d_x, dir)
		vfx.glow_fx(pos, "flare_01", DAGGER2, 0.45, 6, 1.5)                 # a ponta da adaga
		vfx.glow_fx(pos, "flare_01", DAGGER, 0.28, 10, 1.3)
		if f > LA_THROW and f % 2 == 0:
			var prev := _la_dagger(f - 3, a_x, d_x, dir)
			vfx.glow_fx(prev, "flare_01", DAGGER, 0.2, 12, 1.2)               # rastro
	if f == LA_THROW:
		vfx.ring(Vector3(a_x + float(dir) * 0.4, 1.5, 0.45), DAGGER, 0.2, 2.6, 12, true)
	if f == LA_BACK:
		vfx.flare(Vector3(a_x + float(dir) * 0.5, 1.4, 0.45), Color(1, 1, 1, 1), 2.0, 8)         # volta à mão
	if f > LA_FINAL and f < LA_FINAL + 60 and f % 8 == 0:
		vfx.puff(Vector3(d_x + randf_range(-0.2, 0.2), 1.0, 0.45), Color(0.8, 0.1, 0.2, 0.6), 0.1, 0.3, 14, 0.03)   # sangramento


static func _la_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.3 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "lena")
		vfx.slash_arc(p, DAGGER2, 20.0, 3.0, 20, dir)
		vfx.ring(p, DAGGER, 0.3, 5.5, 22, true)
		vfx.ring(Vector3(v_x, 0.1, 0.0), DAGGER, 0.4, 6.5, 26)
		vfx.flare(p, Color(1, 1, 1, 1), 3.2, 12)
		vfx.burst(p, DAGGER, 34, 0.45, 24, 0.09)
		return
	vfx.slash_arc(p, DAGGER2, float((f % 3) * 40 - 40), 1.8, 12, dir)
	vfx.burst(p, DAGGER, 14, 0.28, 14, 0.06)
	vfx.impact(p, "hit", dir, false, "lena")


# ============================================================================ t1_correntes: "Vindheed Quebra-Correntes" (Trinity)
## Cena do livro (935): Trinity é presa, ilumina o fio de Vindheed e rompe tudo. [C] presa por correntes, a lâmina acende e
## quebra as correntes; [A] contra-ataque que SÓ dispara se ela for AGARRADA (o agarrão entra de propósito); as correntes
## quebram em 2 cortes e o corte final quebra a GUARDA do rival (não defende por 3 s); [O] montagem.
const TC_HITS := [86, 126]
const TC_FINAL := 200
const CHAIN := Color(0.75, 0.82, 0.95, 0.95)
const CAM_T1 := [
	[0, [0.3, 1.4, 3.0], [0.5, 1.3, 0], 20, 0, 0],
	[30, [0.0, 1.4, 2.4], [0.2, 1.4, 0], 15, 0, 1],          # presa; o fio acende
	[70, [0.4, 1.3, 3.6], [0.7, 1.3, 0], 22, 2, 1],
	[130, [0.4, 1.3, 3.6], [0.8, 1.3, 0], 22, -2, 1],
	[196, [0.6, 1.3, 3.0], [1.0, 1.3, 0], 18, 0, 1],
	[222, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
	[270, [0.6, 1.3, 5.0], [0.6, 1.2, 0], 30, 0, 0],
]


static func _tc_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	if role == "attacker":
		if f < 60.0:
			pose = A.sample("hit_light", lerpf(0.6, 0.35, _r(f, 0.0, 50.0)), 0.0, style, inf)      # presa pelas correntes
			off.x = d * 0.1
		elif f < float(TC_FINAL) - 14.0:
			var u := _bump(f, TC_HITS, 10.0, 12.0)
			pose = A.sample("sp_aura_read" if u < 0.2 else "medium", 0.3 + 0.7 * maxf(u, 0.3), t, style, inf)
			off.x = d * (0.1 + 0.2 * u)
		elif f < float(TC_FINAL) + 8.0:
			var k := _r(f, float(TC_FINAL) - 14.0, float(TC_FINAL))
			pose = A.sample("heavy", lerpf(0.2, 1.0, k), t, style, inf)
			off.x = d * (0.3 + 0.3 * _ss(k))
		else:
			pose = A.sample("idle", 0.0, t, style, inf)
			off.x = d * 0.6
	else:
		if f < 60.0:
			pose = A.sample("grab", 0.8, 0.0, style, inf)                                         # o agarrão que entrou
		elif f < float(TC_FINAL):
			var h := _bump(f, TC_HITS, 3.0, 14.0)
			pose = A.sample("hit_light", 0.3 + 0.5 * h, 0.0, style, inf)
			off.x = d * 0.1 * h
		else:
			var kf := _r(f, float(TC_FINAL), 250.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
			off.x = d * 2.2 * _ss(minf(kf * 1.3, 1.0))
			off.y = 0.6 * sin(minf(kf * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _tc_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 4.0, 24.0)) * (1.0 - _ss(_r(f, 205.0, 235.0)))
	var w := {"dark": 0.12 * on, "flash": 0.0, "gold": 0.18 * on, "sky": 0.0}
	if f >= float(TC_FINAL) and f < float(TC_FINAL) + 14.0:
		w["flash"] = 0.8 * (1.0 - _r(f, float(TC_FINAL), float(TC_FINAL) + 14.0))
	return w


static func _tc_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var d := float(dir)
	# correntes enrolando Trinity (pontos prateados em espiral) até o fio acender
	if f < 80 and f % 3 == 0:
		var k := float(f) * 0.5
		for i in 5:
			var ang := k + float(i) * 1.26
			vfx.glow_fx(Vector3(a_x + 0.28 * cos(ang), 0.5 + 0.22 * float(i) + 0.05 * sin(k), 0.4 + 0.28 * sin(ang)), "flare_01", CHAIN, 0.16, 8, 1.1)
	if f >= 28 and f < 80 and f % 4 == 0:
		vfx.glow_fx(Vector3(a_x + d * 0.4, 1.3, 0.4), "flare_01", Color(1.0, 0.9, 0.55, 1), 0.2 + 0.01 * float(f - 28), 8, 1.4)   # o fio de Vindheed acende
	for hf in TC_HITS:
		if f == hf - 8:
			vfx.ring(Vector3(a_x, 1.0, 0.4), Color(1.0, 0.9, 0.55, 1), 0.2, 3.0, 12, true)
			vfx.burst(Vector3(a_x, 1.0, 0.4), CHAIN, 22, 0.35, 18, 0.07)    # elos estourando


static func _tc_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.25 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "trinity")
		vfx.slash_arc(p, Color(1.0, 0.9, 0.55, 1), 10.0, 3.2, 22, dir)
		vfx.ring(p, CHAIN, 0.3, 6.0, 24, true)          # a guarda do rival se parte
		vfx.ring(p, Color(1.0, 0.9, 0.55, 1), 0.5, 3.0, 18, true)
		vfx.flare(p, Color(1, 1, 1, 1), 3.4, 12)
		vfx.burst(p, CHAIN, 40, 0.5, 26, 0.1)
		return
	vfx.slash_arc(p, Color(1.0, 0.9, 0.55, 1), float((f % 2) * 50 - 25), 1.9, 12, dir)
	vfx.burst(p, CHAIN, 16, 0.3, 14, 0.06)
	vfx.impact(p, "hit", dir, false, "trinity")


# ============================================================================ m3_esfera: "Esfera Negra" (Marie)
## Cena do livro (~3601): esfera negra enorme escondida atrás dela, estática crescente, o TEMPO que o alvo tem para fugir.
## [C] esfera que destruiria a mina; [A] o alvo precisa FUGIR (apertar botões repetidamente, 8 vezes, na janela 90-230): fugiu =
## só a borda da explosão (30+60 = 90); não fugiu = explosão cheia (30+250 = 280); [O] montagem.
const ME_ZAP := 130
const ME_BLAST := 260
const ESF := Color(0.75, 0.12, 0.3, 0.95)
const ESF2 := Color(0.12, 0.02, 0.08, 0.95)
const CAM_M3 := [
	[0, [0.0, 1.4, 4.0], [0.0, 1.4, 0], 24, 0, 0],
	[60, [-0.3, 1.9, 6.0], [-0.2, 1.9, 0], 32, 0, 0],        # a esfera cresce atrás dela
	[130, [0.0, 1.8, 6.8], [0.1, 1.8, 0], 36, 2, 1],
	[230, [0.1, 1.8, 6.8], [0.2, 1.8, 0], 36, 0, 1],
	[256, [0.2, 1.8, 7.4], [0.3, 1.8, 0], 38, 0, 0],
	[262, [0.2, 1.6, 6.0], [0.4, 1.5, 0], 30, -3, 1],
	[320, [0.8, 1.4, 6.4], [0.8, 1.3, 0], 34, 0, 0],
	[380, [0.8, 1.4, 6.4], [0.8, 1.3, 0], 34, 0, 0],
]


static func _me_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	if role == "attacker":
		if f < 220.0:
			pose = A.sample("sp_aura_read", lerpf(0.0, 0.9, _r(f, 0.0, 60.0)), t, style, inf)
		elif f < float(ME_BLAST) + 6.0:
			pose = A.sample("heavy", lerpf(0.2, 0.6, _r(f, 220.0, float(ME_BLAST))), t, style, inf)
		else:
			pose = A.sample("idle", 0.0, t, style, inf)
	else:
		var run := 0.0
		if cur_choice == 2:
			run = _ss(_r(f, 110.0, 200.0))
		if f < float(ME_ZAP) - 4.0:
			pose = A.sample("block_stand", 0.4 + 0.1 * sin(f * 0.2), 0.0, style, inf)
		elif f < float(ME_BLAST):
			var h := _bump(f, [ME_ZAP], 3.0, 12.0)
			pose = A.sample("hit_light" if h > 0.2 else ("run" if run > 0.05 else "block_stand"), 0.3 + 0.4 * h, t if run > 0.05 else 0.0, style, inf)
			off.x = d * 1.8 * run
		else:
			var kf := _r(f, float(ME_BLAST), 330.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
			off.x = d * (1.8 * run + (1.0 if cur_choice == 2 else 2.4) * _ss(minf(kf * 1.3, 1.0)))
			off.y = (0.3 if cur_choice == 2 else 0.9) * sin(minf(kf * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _me_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 4.0, 50.0)) * (1.0 - _ss(_r(f, 266.0, 310.0)))
	var w := {"dark": 0.1 + 0.3 * on, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(0.5, 0.05, 0.12, 0.16 * on)
	if f >= float(ME_BLAST) and f < float(ME_BLAST) + 16.0:
		w["flash"] = 1.0 * (1.0 - _r(f, float(ME_BLAST), float(ME_BLAST) + 16.0))
	return w


static func _me_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var d := float(dir)
	var c := Vector3(a_x - d * 0.4, 2.1, 0.2)                 # a esfera: atrás de Marie
	if f < ME_BLAST:
		var grow := _ss(_r(float(f), 10.0, 240.0))
		if f % 2 == 0:
			vfx.glow_fx(c, "flare_01", ESF, 1.6 + 5.0 * grow, 6, 1.3)            # halo vermelho
			vfx.glow_fx(c, "flare_01", ESF2, 1.0 + 3.4 * grow, 6, 1.0)           # núcleo negro
	# a "estática": faíscas que saltam da esfera para o chão e para o alvo
	if f >= 40 and f < ME_BLAST and f % 7 == 0:
		vfx.spark_fx(c + Vector3(d * randf_range(0.0, 1.5), randf_range(-1.0, 1.0), 0.3), ESF, 5, 0.3, 10, dir)
	if f == ME_ZAP:
		vfx.ring(Vector3(d_x, 1.2, 0.5), ESF, 0.2, 2.0, 12, true)
	if f == ME_BLAST:
		vfx.ring(c, Color(1, 1, 1, 1), 0.5, 14.0, 22, true)
		vfx.ring(c, ESF, 0.5, 10.0, 26, true)
		vfx.shock_ring(Vector3(a_x, 0.0, 0.3), ESF, 9.0, 34)
		vfx.flare(c, Color(1, 1, 1, 1), 8.0, 14)
		vfx.burst(c, ESF, 60, 0.9, 30, 0.12)


static func _me_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "marie")
		vfx.ring(p, ESF, 0.3, 6.0, 24, true)
		vfx.burst(p, ESF, 36, 0.5, 26, 0.1)
		return
	vfx.burst(p, ESF, 12, 0.25, 12, 0.06)
	vfx.impact(p, "hit", dir, false, "marie")


# ============================================================================ h2_executa: "Você Apenas Executa" (Heth)
## Cena do livro (7605): Heth lê a rotina do Cavaleiro Esmeralda e abre o ponto fraco. [C] "você apenas... executa"; [A] ult de
## LEITURA: marcas douradas no alvo = repetições do golpe que ele mais usou (últimos 8 golpes); 3 cortes (40) e final 80 +
## 30 por repetição (200-380); [O] montagem.
const HE_HITS := [110, 150, 190]
const HE_FINAL := 250
const HEXE := Color(0.62, 0.9, 1.0, 0.95)
const HEXE2 := Color(1.0, 0.85, 0.4, 0.95)
const CAM_H2 := [
	[0, [0.9, 1.4, 5.0], [0.9, 1.3, 0], 26, 0, 0],
	[40, [1.1, 1.5, 4.4], [1.3, 1.4, 0], 24, 0, 0],          # ele olha o alvo: marcas surgem
	[90, [1.1, 1.4, 5.0], [1.2, 1.3, 0], 26, 0, 0],
	[130, [1.1, 1.4, 5.0], [1.2, 1.3, 0], 26, 3, 1],
	[190, [1.1, 1.4, 5.0], [1.2, 1.3, 0], 26, -3, 1],
	[246, [1.1, 1.6, 4.4], [1.3, 1.5, 0], 22, 0, 1],
	[272, [0.8, 1.4, 5.0], [0.7, 1.2, 0], 30, 0, 0],
	[330, [0.8, 1.4, 5.0], [0.7, 1.2, 0], 30, 0, 0],
]


static func _he_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	if role == "attacker":
		if f < 100.0:
			pose = A.sample("block_stand", 0.5, t, style, inf)                      # calmo, lendo
		elif f < float(HE_FINAL) - 18.0:
			var u := _bump(f, HE_HITS, 10.0, 12.0)
			var nm: String = ["light", "medium", "heavy"][clampi(int((f - 100.0) / 40.0), 0, 2)]
			pose = A.sample(nm, 0.25 + 0.75 * u, t, style, inf)
			off.x = d * (0.2 + 0.25 * u)
		elif f < float(HE_FINAL) + 8.0:
			var k := _r(f, float(HE_FINAL) - 18.0, float(HE_FINAL))
			pose = A.sample("heavy", lerpf(0.2, 1.0, k), t, style, inf)
			off.x = d * (0.3 + 0.3 * _ss(k))
		else:
			pose = A.sample("idle", 0.0, t, style, inf)
			off.x = d * 0.6
	else:
		if f < float(HE_HITS[0]) - 6.0:
			pose = A.sample("idle", 0.0, 0.0, style, inf)
		elif f < float(HE_FINAL):
			var h := _bump(f, HE_HITS, 3.0, 14.0)
			pose = A.sample("hit_light", 0.3 + 0.5 * h, 0.0, style, inf)
			off.x = d * 0.1 * h
		else:
			var kf := _r(f, float(HE_FINAL), 300.0)
			pose = A.sample("hit_heavy", lerpf(0.2, 1.0, kf), 0.0, style, inf)
			off.x = d * 2.2 * _ss(minf(kf * 1.3, 1.0))
			off.y = 0.6 * sin(minf(kf * 1.4, 1.0) * PI)
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _he_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 4.0, 30.0)) * (1.0 - _ss(_r(f, 255.0, 285.0)))
	var w := {"dark": 0.14 * on, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(0.55, 0.8, 1.0, 0.12 * on)
	if f >= float(HE_FINAL) and f < float(HE_FINAL) + 14.0:
		w["flash"] = 0.8 * (1.0 - _r(f, float(HE_FINAL), float(HE_FINAL) + 14.0))
	return w


static func _he_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	# marcas douradas no corpo do alvo: uma por repetição lida (mínimo 1), surgindo entre os quadros 40 e 100
	var n: int = maxi(cur_read, 1)
	for i in n:
		var born := 40 + i * 8
		if f >= born and f < HE_FINAL and f % 4 == 0:
			var ang := float(i) * 2.4
			var pos := Vector3(d_x + 0.22 * cos(ang), 0.7 + 0.18 * float(i % 6) + 0.1 * sin(float(f) * 0.15), 0.55 + 0.1 * sin(ang))
			vfx.glow_fx(pos, "flare_01", HEXE2, 0.4, 8, 1.6)
			if f == born or f == born + 1:
				vfx.ring(pos, HEXE2, 0.1, 0.8, 10, true)
	if f >= 8 and f < 90 and f % 12 == 0:
		vfx.ring(Vector3(a_x + float(dir) * 0.1, 1.5, 0.5), HEXE, 0.1, 1.2, 14, true)          # ele "lê"


static func _he_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.15 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "hethepheres")
		vfx.slash_arc(p, HEXE, 40.0, 3.2, 22, dir)
		vfx.slash_arc(p, HEXE2, -40.0, 3.0, 22, dir)
		vfx.ring(p, HEXE, 0.3, 6.0, 24, true)
		vfx.flare(p, Color(1, 1, 1, 1), 3.4, 12)
		vfx.burst(p, HEXE2, 36, 0.5, 26, 0.1)
		return
	vfx.slash_arc(p, HEXE, float((f % 3) * 35 - 35), 1.8, 12, dir)
	vfx.ring(p, HEXE2, 0.1, 1.4, 10, true)
	vfx.impact(p, "hit", dir, false, "hethepheres")


# ============================================================================ d3_asas: "Asas de Mubarak" (Dan)
## Cena do livro (~965-990, 10342): as asas se desdobram e Dan alça voo. [C] asas, primeiro voo; [A] ele agarra o alvo, sobe,
## mergulha em 3 passagens e esmaga no chão (40+40+40+120 = 240); depois o CHÃO ENCOLHE (o palco fica com metade da largura por
## 12 s: `end.arena`); [O] montagem.
const DA_HITS := [150, 190, 230]
const DA_FINAL := 290
const WING := Color(1.0, 0.95, 0.85, 0.95)
const WING2 := Color(1.0, 0.65, 0.25, 0.95)
const CAM_D3 := [
	[0, [0.4, 1.4, 3.4], [0.4, 1.4, 0], 22, 0, 0],
	[16, [0.0, 1.5, 2.8], [0.0, 1.5, 0], 18, 2, 1],          # as asas se abrem
	[50, [0.5, 2.2, 5.0], [0.5, 2.4, 0], 28, 0, 0],          # sobe com o alvo
	[100, [0.5, 4.2, 7.2], [0.5, 4.4, 0], 36, 0, 0],
	[140, [0.6, 4.8, 7.6], [0.6, 4.8, 0], 38, 0, 0],         # topo
	[160, [0.6, 4.0, 6.8], [0.6, 3.6, 0], 34, 3, 1],
	[200, [0.6, 2.8, 5.8], [0.6, 2.6, 0], 30, -3, 1],
	[244, [0.6, 1.4, 4.6], [0.6, 1.0, 0], 24, 0, 1],
	[284, [0.6, 1.2, 3.4], [0.6, 0.8, 0], 20, 0, 1],         # o esmagamento
	[312, [0.6, 1.4, 6.0], [0.4, 1.0, 0], 32, 0, 0],
	[380, [0.6, 1.4, 6.0], [0.4, 1.0, 0], 32, 0, 0],
]


static func _da_height(f: float) -> float:
	if f < 40.0:
		return 0.0
	if f < 140.0:
		return 4.2 * _ss(_r(f, 40.0, 140.0))                          # sobe
	if f < 240.0:
		return lerpf(4.2, 1.6, _ss(_r(f, 140.0, 240.0)))               # desce em passagens
	if f < float(DA_FINAL):
		return lerpf(1.6, 0.0, _ss(_r(f, 240.0, float(DA_FINAL))))   # mergulho final
	return 0.0


static func _da_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var d := float(dir)
	var off := Vector3.ZERO
	var pose: Dictionary
	var h := _da_height(f)
	if role == "attacker":
		if f < 40.0:
			pose = A.sample("block_stand", lerpf(0.2, 0.7, _r(f, 0.0, 30.0)), t, style, inf)
			off.x = d * 0.2 * _ss(_r(f, 20.0, 40.0))
		elif f < float(DA_FINAL) + 6.0:
			pose = A.sample("air", 0.3 + 0.4 * sin(f * 0.1), t, style, inf)
			off.x = d * (0.6 + 0.2 * sin(f * 0.05))
			off.y = h
		else:
			pose = A.sample("idle", 0.0, t, style, inf)
			off.x = d * 0.6
	else:
		if f < 40.0:
			pose = A.sample("grab", lerpf(0.0, 0.8, _r(f, 20.0, 40.0)) if f > 20.0 else 0.0, 0.0, style, inf)
			off.x = -d * 0.5 * _ss(_r(f, 20.0, 40.0))
		elif f < float(DA_FINAL):
			var hb := _bump(f, DA_HITS, 3.0, 12.0)
			pose = A.sample("hit_heavy", 0.25 + 0.2 * hb, 0.0, style, inf)                      # carregado
			off.x = -d * 0.5 + d * 0.55
			off.y = h - 0.15
		else:
			var kf := _r(f, float(DA_FINAL), 330.0)
			pose = A.sample("hit_heavy", lerpf(0.5, 1.0, kf), 0.0, style, inf)
			off.x = d * (0.05 + 1.0 * _ss(kf))
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _da_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 4.0, 30.0)) * (1.0 - _ss(_r(f, 296.0, 330.0)))
	var w := {"dark": 0.05 * on, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(1.0, 0.85, 0.6, 0.12 * on)
	if f >= 10.0 and f < 22.0:
		w["flash"] = 0.6 * (1.0 - _r(f, 10.0, 22.0))
	if f >= float(DA_FINAL) and f < float(DA_FINAL) + 16.0:
		w["flash"] = 0.9 * (1.0 - _r(f, float(DA_FINAL), float(DA_FINAL) + 16.0))
	return w


static func _da_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	var d := float(dir)
	var h := _da_height(float(f))
	var px := a_x + d * 0.6
	if f == 12:
		vfx.ring(Vector3(a_x, 1.3, 0.3), WING, 0.2, 4.0, 18, true)
		vfx.flare(Vector3(a_x, 1.5, 0.3), Color(1, 1, 1, 1), 3.4, 10)
		vfx.burst(Vector3(a_x, 1.4, 0.3), WING, 40, 0.6, 26, 0.09)     # penas
	if f >= 40 and f < 140 and f % 3 == 0:
		vfx.speed_lines(Vector3(px, 0.4 + h * 0.5, 0.3), Color(WING, 0.6), 5, 1.6, 10, false)           # corrente de ar
		vfx.puff(Vector3(px, 0.1, 0.3), Color(0.9, 0.9, 0.9, 0.3), 0.2, 0.7, 20, 0.02)
	if f >= 140 and f < DA_FINAL and f % 2 == 0:
		vfx.glow_fx(Vector3(px, 1.2 + h, 0.3), "flare_01", WING2, 0.4, 10, 1.4)                          # rastro do mergulho
		vfx.speed_lines(Vector3(px, 1.2 + h, 0.3), Color(WING, 0.55), 4, 1.4, 8, false)
	if f >= 12 and f < DA_FINAL and f % 14 == 0:
		vfx.burst(Vector3(px - d * 0.5, 1.4 + h, 0.3), WING, 4, 0.12, 14, 0.03)                          # penas caindo


static func _da_hit(fx: String, f: int, vfx, v_x: float, dir: int, vic_y: float) -> void:
	var p := Vector3(v_x, 1.2 + vic_y, 0.5)
	if fx == "final":
		vfx.impact(p, "heavy", dir, true, "dan")
		vfx.crack(Vector3(v_x, 0.0, 0.3), WING2, 4.0, 70, 12)
		vfx.shock_ring(Vector3(v_x, 0.0, 0.3), WING2, 7.0, 30)
		vfx.ring(p, WING, 0.3, 5.0, 24, true)
		vfx.flare(p, Color(1, 1, 1, 1), 3.6, 12)
		vfx.burst(Vector3(v_x, 0.2, 0.4), WING, 44, 0.6, 28, 0.1)
		return
	vfx.slash_arc(p, WING, float((f % 3) * 25 - 25), 2.0, 12, dir)
	vfx.burst(p, WING2, 16, 0.3, 14, 0.06)
	vfx.impact(p, "hit", dir, false, "dan")


# ============================================================================ p3_manto: "Manto de Dores" (Penélope)
## Cena do livro (7377-7387): manto escuro flutua como se tivesse vida própria, correntes viram lâminas e escudo cintilante.
## [C] manto/escudo; [A] ultimate de ESTADO em tempo real: a cena só ABRE o manto (120 quadros, sem dano); por 7 s Penélope joga
## normalmente e absorve todo dano (sem stun nem empurrão), guardando-o; no fim a onda de choque devolve 60 + o guardado (máx.
## 420) a quem estiver a até 3.5; [O] montagem.
const MANTLE := Color(0.5, 0.15, 0.75, 0.95)
const MANTLE2 := Color(0.9, 0.75, 1.0, 0.95)
const CAM_PM := [
	[0, [0.4, 1.4, 3.6], [0.3, 1.3, 0], 22, 0, 0],
	[40, [0.0, 1.5, 2.8], [0.0, 1.5, 0], 17, 0, 0],
	[90, [0.3, 1.5, 3.8], [0.3, 1.4, 0], 24, 2, 1],
	[130, [0.3, 1.5, 4.4], [0.3, 1.4, 0], 26, 0, 0],
]


static func _pm_fighter(role: String, f: float, t: float, style: String, dir: int) -> Dictionary:
	var A = AnimLibrary
	var inf := {"s": 0.4, "a": 0.3}
	var off := Vector3.ZERO
	var pose: Dictionary
	if role == "attacker":
		pose = A.sample("sp_aura_read", lerpf(0.0, 0.9, _r(f, 0.0, 80.0)), t, style, inf)
	else:
		pose = A.sample("idle", 0.0, t, style, inf)
	return {"pose": pose, "off": off, "face": 0, "yaw": 0.0}


static func _pm_world(f: float) -> Dictionary:
	var on := _ss(_r(f, 2.0, 30.0)) * (1.0 - _ss(_r(f, 96.0, 120.0)))
	var w := {"dark": 0.2 * on, "flash": 0.0, "gold": 0.0, "sky": 0.0}
	w["tint"] = Color(0.5, 0.2, 0.75, 0.16 * on)
	if f >= 92.0 and f < 106.0:
		w["flash"] = 0.6 * (1.0 - _r(f, 92.0, 106.0))
	return w


static func _pm_fx(f: int, vfx, a_x: float, d_x: float, dir: int, vic_off: Vector3) -> void:
	# o manto sobe em espiral ao redor dela; correntes viram lâminas (pontos claros)
	if f >= 4 and f < 100 and f % 2 == 0:
		var k := float(f) * 0.22
		for i in 3:
			var ang := k + float(i) * 2.09
			var r := 0.7 - 0.3 * _ss(_r(float(f), 4.0, 100.0))
			var y := 0.2 + 1.6 * fmod(float(f) * 0.012 + float(i) * 0.33, 1.0)
			vfx.glow_fx(Vector3(a_x + r * cos(ang), y, 0.35 + r * sin(ang)), "flare_01", MANTLE, 0.5, 12, 1.4)
			vfx.glow_fx(Vector3(a_x + r * cos(ang), y, 0.35 + r * sin(ang)), "flare_01", MANTLE2, 0.2, 8, 1.2)
	if f == 92:
		vfx.ring(Vector3(a_x, 1.0, 0.35), MANTLE2, 0.2, 5.0, 20, true)
		vfx.flare(Vector3(a_x, 1.2, 0.35), Color(1, 1, 1, 1), 3.0, 10)
		vfx.burst(Vector3(a_x, 1.2, 0.35), MANTLE, 40, 0.6, 26, 0.09)
