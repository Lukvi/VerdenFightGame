extends Control
const UiFit = preload("res://Game/UI/UiFit.gd")
## HUD de combate (layout inspirado nas referências do projeto):
## barras de vida ancoradas ao centro, retratos nos cantos, timer em losango,
## pips de rounds, medidor de Vestígio embaixo e contador de combo.

const HelpOverlay = preload("res://Game/UI/HelpOverlay.gd")
const TexUtil = preload("res://Game/Core/TexUtil.gd")
const Fonts = preload("res://Game/UI/Fonts.gd")
const Energy = preload("res://Game/Core/Energy.gd")

var sim
var wins := [0, 0]
var portraits: Array = [null, null]
var shown_hp := [1.0, 1.0]
var combo := [{"n": 0, "t": 0}, {"n": 0, "t": 0}]
var cpu_tag := ["", ""]
var form_tag := ["", ""]   # forma atual (Caesar) e despertar
var text_level := 1   ## 0 mínimo, 1 reduzido, 2 completo (Opções)
var banner := ""
var sub_banner := ""
var flair := ""   ## linha de destaque sob o banner (ROUND FINAL / PERFEITO); aparece também no texto REDUZIDO

const RES_COL := {"water": Color(0.3, 0.75, 1.0), "vapor": Color(0.85, 0.9, 0.95), "darts": Color(0.95, 0.75, 0.35), "nevoa": Color(0.95, 0.15, 0.25), "chi": Color(1.0, 0.9, 0.55), "runa": Color(0.95, 0.75, 0.3), "fulgor": Color(0.95, 0.2, 0.22), "lumina": Color(1.0, 0.88, 0.45), "fio": Color(0.6, 0.85, 0.9), "vestigio": Color(0.7, 0.45, 1.0)}
const RES_LAB := {"water": "ÁGUA", "vapor": "VAPOR", "darts": "DARDOS", "nevoa": "NÉVOA", "chi": "CHI", "runa": "RUNA", "fulgor": "FULGOR", "lumina": "LUMINA", "fio": "FIO", "vestigio": "VESTÍGIO"}
const GOLD := Color(0.78, 0.62, 0.3)
const DARK := Color(0.06, 0.05, 0.08, 0.92)


func _ready() -> void:
	UiFit.attach(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


var bench_portraits: Array = [null, null]   ## parceiros (duplas)


func set_portraits(a: Texture2D, b: Texture2D, ba: Texture2D = null, bb: Texture2D = null) -> void:
	portraits = [a, b]
	bench_portraits = [ba, bb]


func _process(_d: float) -> void:
	if sim != null:
		for i in 2:
			var p: float = float(sim.f[i].hp) / float(sim.f[i].max_hp)
			shown_hp[i] = move_toward(shown_hp[i], p, 0.004) if shown_hp[i] > p else p
		for i in 2:
			if combo[i]["t"] > 0:
				combo[i]["t"] -= 1
	queue_redraw()



var tt := 0.0
const SHEAR := 14.0


var colorblind := false   ## paleta de vida para daltonismo (azul → amarelo → magenta, sem depender de verde/vermelho)


func _hp_top(p: float) -> Color:
	if colorblind:
		return Color(0.40, 0.80, 1.0) if p > 0.5 else (Color(1.0, 0.88, 0.25) if p > 0.25 else Color(1.0, 0.45, 0.80))
	if p > 0.5:
		return Color(0.55, 0.95, 0.30)
	if p > 0.25:
		return Color(1.0, 0.88, 0.25)
	return Color(1.0, 0.35, 0.22)


func _hp_bot(p: float) -> Color:
	if colorblind:
		return Color(0.10, 0.34, 0.72) if p > 0.5 else (Color(0.80, 0.55, 0.05) if p > 0.25 else Color(0.55, 0.08, 0.42))
	if p > 0.5:
		return Color(0.13, 0.55, 0.16)
	if p > 0.25:
		return Color(0.80, 0.50, 0.08)
	return Color(0.62, 0.08, 0.10)


## Paralelogramo (bordas verticais inclinadas por `sh`), de xa a xb no topo.
func _para(xa: float, xb: float, y: float, h: float, sh: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(xa, y), Vector2(xb, y), Vector2(xb + sh, y + h), Vector2(xa + sh, y + h)])


func _fill_grad(pts: PackedVector2Array, top: Color, bot: Color) -> void:
	draw_polygon(pts, PackedColorArray([top, top, bot, bot]))


func _outline(pts: PackedVector2Array, col: Color, w: float) -> void:
	var c := pts.duplicate()
	c.append(pts[0])
	draw_polyline(c, col, w, true)


func _txt(font: Font, pos: Vector2, text: String, al: int, w: float, sz: int, col: Color, ol := 4) -> void:
	draw_string_outline(font, pos, text, al, w, sz, ol, Color(0.03, 0.02, 0.05, 0.9))
	draw_string(font, pos, text, al, w, sz, col)


func _keycap(pos: Vector2, key: String) -> float:
	var f := Fonts.label(true)
	var tw := maxf(26.0, f.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14.0)
	var r := Rect2(pos, Vector2(tw, 22.0))
	draw_rect(r, Color(0.14, 0.12, 0.2, 0.95))
	draw_rect(r, GOLD, false, 1.5)
	draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(tw - 4, 6)), Color(1, 1, 1, 0.12))
	draw_string(f, pos + Vector2(0, 16.0), key, HORIZONTAL_ALIGNMENT_CENTER, tw, 15, Color(1, 0.95, 0.8))
	return tw


func _icon(kind: String, c: Vector2, r: float, col: Color) -> void:
	match kind:
		"water":
			draw_circle(c + Vector2(0, r * 0.25), r * 0.7, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.62, r * 0.05), c + Vector2(-r * 0.62, r * 0.05)]), col)
		"vapor":
			draw_circle(c + Vector2(-r * 0.4, r * 0.2), r * 0.5, col)
			draw_circle(c + Vector2(r * 0.3, r * 0.1), r * 0.6, col)
			draw_circle(c + Vector2(-r * 0.05, -r * 0.3), r * 0.5, col)
		"darts":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.45, r * 0.7), c + Vector2(0, r * 0.35), c + Vector2(-r * 0.45, r * 0.7)]), col)
		"nevoa":
			draw_arc(c, r * 0.75, 0.3, 5.6, 16, col, 2.5)
			draw_arc(c, r * 0.35, 3.4, 8.6, 12, col, 2.5)
		"fulgor":
			draw_arc(c, r * 0.8, 0.5, TAU - 0.5, 20, col, 2.5)
			draw_line(c + Vector2(-r * 0.35, r * 0.35), c + Vector2(r * 0.35, -r * 0.35), col, 2.5)
			draw_circle(c, r * 0.22, col)
		"chi":
			draw_arc(c, r * 0.8, 0.0, TAU, 20, col, 2.5)
			draw_circle(c, r * 0.35, col)
		_:
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.7, 0), c + Vector2(0, r), c + Vector2(-r * 0.7, 0)]), col)
			draw_line(c + Vector2(0, -r * 0.5), c + Vector2(0, r * 0.5), Color(0.1, 0.07, 0.04), 2.0)


func _draw() -> void:
	if sim == null:
		return
	tt += get_process_delta_time()
	var tf := Fonts.title(700)
	var lf := Fonts.label(true)
	for i in 2:
		var left := i == 0
		var fl = sim.f[i]
		var x0 := 168.0 if left else 712.0
		var w := 400.0
		var y := 30.0
		var h := 26.0
		var p: float = float(fl.hp) / float(fl.max_hp)
		var sp: float = shown_hp[i]
		# trilho (fundo) com moldura dupla
		_fill_grad(_bar_shape(x0 - 6.0, w + 12.0, y - 6.0, h + 12.0, left), Color(0.10, 0.08, 0.14, 0.96), Color(0.03, 0.02, 0.06, 0.96))
		# vida: perda recente (vermelho) e vida atual (gradiente)
		var chip := w * sp
		var fill := w * p
		if left:
			_fill_grad(_bar_shape(x0 + w - chip, chip, y, h, true), Color(1.0, 0.55, 0.35), Color(0.65, 0.1, 0.08))
			if fill > 0.5:
				_fill_grad(_bar_shape(x0 + w - fill, fill, y, h, true), _hp_top(p), _hp_bot(p))
		else:
			_fill_grad(_bar_shape(x0, chip, y, h, false), Color(1.0, 0.55, 0.35), Color(0.65, 0.1, 0.08))
			if fill > 0.5:
				_fill_grad(_bar_shape(x0, fill, y, h, false), _hp_top(p), _hp_bot(p))
		# brilho superior e marcas a cada 10%
		draw_rect(Rect2(x0 + 4.0, y + 2.0, w - 8.0, 3.0), Color(1, 1, 1, 0.10))
		for k in range(1, 10):
			var tx := x0 + w * k / 10.0
			draw_line(Vector2(tx + (0.0), y + h - 6.0), Vector2(tx, y + h), Color(0, 0, 0, 0.35), 1.0)
		# vida baixa pulsa
		if p < 0.25 and p > 0.0:
			var pl := 0.5 + 0.5 * sin(tt * 9.0)
			_outline(_bar_shape(x0 - 6.0, w + 12.0, y - 6.0, h + 12.0, left), Color(1.0, 0.2, 0.15, 0.35 + 0.5 * pl), 3.0)
		_outline(_bar_shape(x0 - 6.0, w + 12.0, y - 6.0, h + 12.0, left), GOLD.darkened(0.15), 2.0)
		_outline(_bar_shape(x0 - 2.0, w + 4.0, y - 2.0, h + 4.0, left), Color(0.55, 0.42, 0.2, 0.7), 1.0)
		# nome + selo CPU
		var nm: String = String(fl.data["name"]).to_upper()
		var nx := x0 - 4.0 if left else x0 + w + 4.0 - 320.0
		_txt(tf, Vector2(nx, y + h + 30.0), nm, HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT, 320.0, 24, Color(0.97, 0.93, 0.84), 5)
		if form_tag[i] != "" and text_level >= 1:
			_txt(lf, Vector2(nx, y + h + (85.0 if cpu_tag[i] != "" else 67.0)), form_tag[i], HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT, 320.0, 16, Color(1.0, 0.86, 0.45), 3)
		if cpu_tag[i] != "" and text_level >= 1:
			_txt(lf, Vector2(nx, y + h + 67.0), cpu_tag[i], HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT, 320.0, 16, Color(0.65, 0.88, 1.0), 3)
		# retrato com moldura chanfrada e cantoneiras
		var pw := 128.0
		var ph := 112.0
		var px := 6.0 if left else size.x - pw - 6.0
		var pr := Rect2(px, 6.0, pw, ph)
		draw_rect(Rect2(pr.position - Vector2(4, 4), pr.size + Vector2(8, 8)), Color(0.03, 0.02, 0.06, 0.95))
		if portraits[i] != null:
			draw_texture_rect(portraits[i], pr, false)
		draw_rect(Rect2(pr.position + Vector2(0, ph - 30.0), Vector2(pw, 30.0)), Color(0, 0, 0, 0.0))
		draw_rect(pr, GOLD, false, 2.5)
		draw_rect(Rect2(pr.position - Vector2(4, 4), pr.size + Vector2(8, 8)), Color(0.55, 0.42, 0.2, 0.8), false, 1.0)
		for cc in [Vector2(0, 0), Vector2(pw, 0), Vector2(0, ph), Vector2(pw, ph)]:
			var cp: Vector2 = pr.position + cc
			var sx := -1.0 if cc.x == 0.0 else 1.0
			var sy := -1.0 if cc.y == 0.0 else 1.0
			draw_colored_polygon(PackedVector2Array([cp + Vector2(sx * 6, sy * 6), cp + Vector2(-sx * 10, sy * 6), cp + Vector2(sx * 6, -sy * 10)]), GOLD)
		# parceiro (duplas): retrato pequeno, vida própria e tecla de troca
		if sim.has_partner(i):
			var bf = sim.bench[i]
			var bp: float = clampf(float(bf.hp) / float(bf.max_hp), 0.0, 1.0)
			var bw := 56.0
			var bh := 50.0
			var bx := px + (0.0 if left else pw - bw)
			var br := Rect2(bx, 128.0, bw, bh)
			draw_rect(Rect2(br.position - Vector2(3, 3), br.size + Vector2(6, 6)), Color(0.03, 0.02, 0.06, 0.95))
			if bench_portraits[i] != null:
				draw_texture_rect(bench_portraits[i], br, false, Color(1, 1, 1, 1.0 if bp > 0.0 else 0.35))
			var ready: bool = bp > 0.0 and sim.tag_cd[i] <= 0
			draw_rect(br, GOLD if ready else GOLD.darkened(0.5), false, 2.0 if ready else 1.2)
			draw_rect(Rect2(br.position + Vector2(0, bh + 4.0), Vector2(bw, 6.0)), Color(0.06, 0.04, 0.1, 0.95))
			draw_rect(Rect2(br.position + Vector2(0, bh + 4.0), Vector2(bw * bp, 6.0)), _hp_top(bp))
			if text_level >= 1:
				var tk: String = HelpOverlay.key_name("p1_tag" if left else "p2_tag")
				_txt(lf, Vector2(bx + (bw + 8.0 if left else -78.0), 138.0), "TROCAR" if ready else ("FORA" if bp <= 0.0 else "..."), HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT, 74.0, 15, Color(1.0, 0.9, 0.55) if ready else Color(0.6, 0.55, 0.5), 3)
				if sim.can_assist(i):
					_txt(lf, Vector2(bx + (bw + 8.0 if left else -118.0), 170.0), "↓+[" + tk + "] ASSISTE", HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT, 120.0, 14, Color(0.65, 0.9, 1.0), 3)
				if ready:
					_txt(lf, Vector2(bx + (bw + 8.0 if left else -78.0), 154.0), "[" + tk + "]", HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT, 74.0, 15, Color(0.8, 0.85, 1.0), 3)
		# pips de round (losangos com brilho)
		for k in 2:
			var cx := (x0 + w - 12.0 - k * 24.0) if left else (x0 + 12.0 + k * 24.0)
			var cy := y + h + 22.0
			var d := PackedVector2Array([Vector2(cx, cy - 9), Vector2(cx + 9, cy), Vector2(cx, cy + 9), Vector2(cx - 9, cy)])
			draw_colored_polygon(d, Color(0.04, 0.03, 0.07))
			if k < wins[i]:
				draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - 7), Vector2(cx + 7, cy), Vector2(cx, cy + 7), Vector2(cx - 7, cy)]), Color(1.0, 0.85, 0.4))
			_outline(d, GOLD if k < wins[i] else GOLD.darkened(0.4), 2.0)
		# medidor de Vestígio: 4 segmentos inclinados
		var mw := 380.0
		var mx := 78.0 if left else size.x - 78.0 - mw
		var my := size.y - 44.0
		var full: bool = fl.meter >= 100.0
		var pulse := 0.5 + 0.5 * sin(tt * 8.0)
		var eid := String(fl.data.get("id", ""))
		var encol := Energy.color(eid)
		_fill_grad(_bar_shape(mx - 5.0, mw + 10.0, my - 5.0, 26.0, left), Color(0.10, 0.08, 0.14, 0.96), Color(0.03, 0.02, 0.06, 0.96))
		var seg_gap := 4.0
		var seg_w := (mw - seg_gap * 3.0) / 4.0
		for sidx in 4:
			var sx2 := mx + sidx * (seg_w + seg_gap) if left else mx + mw - (sidx + 1) * seg_w - sidx * seg_gap
			var sh2 := _para(sx2, sx2 + seg_w, my, 16.0, -6.0 if left else 6.0)
			draw_colored_polygon(sh2, Color(0.06, 0.07, 0.12).lerp(encol.darkened(0.8), 0.45))
			var amt := clampf((fl.meter - sidx * 25.0) / 25.0, 0.0, 1.0)
			if amt > 0.0:
				var fw := seg_w * amt
				var fx := sx2 if left else sx2 + seg_w - fw
				var topc := encol.lightened(0.3) if amt >= 1.0 else encol
				var botc := encol.darkened(0.45) if amt >= 1.0 else encol.darkened(0.6)
				if full:
					topc = Color(1.0, 0.86, 0.35).lerp(Color(1.0, 0.95, 0.65), 0.35 * pulse)
					botc = Color(0.95, 0.45, 0.08).lerp(Color(1.0, 0.65, 0.15), 0.4 * pulse)
				var glow_a: float = (0.26 + 0.16 * pulse) if (full or fl.charging) else 0.16
				_fill_grad(_para(fx - 2.0, fx + fw + 2.0, my - 3.0, 22.0, -6.0 if left else 6.0), Color(encol.lightened(0.2), glow_a * 0.0), Color(encol, glow_a))
				_fill_grad(_para(fx, fx + fw, my, 16.0, -6.0 if left else 6.0), topc, botc)
				draw_line(Vector2(fx + 4.0, my + 3.0), Vector2(fx + fw - 4.0, my + 3.0), Color(1, 1, 1, 0.28), 1.5)
				if fl.charging and sidx == int(fl.meter / 25.0) and fl.meter < 100.0:   # brilho que corre pela barra enquanto recarrega
					var sw: float = fmod(tt * 1.6, 1.0)
					var shx: float = fx + fw * sw if left else fx + fw * (1.0 - sw)
					draw_rect(Rect2(shx - 5.0, my - 1.0, 10.0, 18.0), Color(1, 1, 1, 0.32))
			_outline(sh2, Color(0.4, 0.45, 0.6, 0.6), 1.0)
		_outline(_bar_shape(mx - 5.0, mw + 10.0, my - 5.0, 26.0, left), GOLD if not full else Color(1.0, 0.9, 0.5, 0.7 + 0.3 * pulse), 2.0)
		if text_level >= 1:
			_txt(lf, Vector2(mx + (mw + 12.0 if left else -50.0), my + 14.0), "%d%%" % int(fl.meter), HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT, 44.0, 16, Color(1.0, 0.92, 0.6) if full else encol.lightened(0.35), 4)
		# nome próprio da energia (+ tecla da ultimate quando cheia, + aviso de recarga)
		var ename := Energy.label(eid)
		var lal := HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT
		var txw := 420.0
		var tx2 := mx if left else mx + mw - txw
		if text_level >= 1:
			var lab_txt := ename
			var lab_col := encol.lightened(0.25) if not full else Color(1.0, 0.92, 0.55, 0.7 + 0.3 * pulse)
			if fl.charging:
				lab_txt = ename + "  ·  RECARREGANDO"
				lab_col = encol.lightened(0.45)
			elif full and sim.cine == null and text_level >= 2:
				lab_txt = ename + "  ·  ULTIMATE PRONTA"
			_txt(tf, Vector2(tx2, my - 10.0), lab_txt, lal, txw, 18, lab_col, 5)
			if full and sim.cine == null and text_level >= 2 and not fl.charging:
				var ukey: String = HelpOverlay.key_name("p1_ult" if left else "p2_ult")
				var tw_est: float = tf.get_string_size(lab_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
				var kx := (tx2 + tw_est + 10.0) if left else (tx2 + txw - tw_est - 10.0 - 34.0)
				_keycap(Vector2(kx, my - 27.0), ukey)
		# recursos do kit com ícones
		var ry := 100.0
		for k in fl.res.keys():
			var mxv: float = fl.res_max[k]
			var cur: float = fl.res[k]
			var col: Color = RES_COL.get(k, Color(0.8, 0.8, 0.8))
			var lab: String = RES_LAB.get(k, String(k))
			var ix := x0 + 8.0 if left else x0 + w - 8.0
			_icon(String(k), Vector2(ix, ry + 6.0), 7.0, col)
			if mxv <= 6.0:
				var pw2 := 22.0
				for q in int(mxv):
					var qx := (x0 + 22.0 + q * (pw2 + 4.0)) if left else (x0 + w - 22.0 - pw2 - q * (pw2 + 4.0))
					var f2 := clampf(cur - q, 0.0, 1.0)
					var rr := _para(qx, qx + pw2, ry, 11.0, -4.0)
					draw_colored_polygon(rr, Color(0.06, 0.06, 0.1, 0.92))
					if f2 > 0.0:
						_fill_grad(_para(qx, qx + pw2 * f2, ry, 11.0, -4.0), col.lightened(0.25), col.darkened(0.3))
					_outline(rr, GOLD.darkened(0.3), 1.0)
				if text_level >= 1:
					_txt(lf, Vector2(x0 + 22.0 + mxv * (pw2 + 4.0) + 4.0 if left else x0 + w - 22.0 - mxv * (pw2 + 4.0) - 102.0, ry + 11.0), lab, HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT, 92.0, 16, col.lightened(0.35), 3)
			else:
				var bw := 230.0
				var bx := x0 + 22.0 if left else x0 + w - 22.0 - bw
				var bb := _para(bx, bx + bw, ry, 11.0, -4.0)
				draw_colored_polygon(bb, Color(0.06, 0.06, 0.1, 0.92))
				_fill_grad(_para(bx, bx + bw * clampf(cur / mxv, 0.0, 1.0), ry, 11.0, -4.0), col.lightened(0.25), col.darkened(0.3))
				_outline(bb, GOLD.darkened(0.3), 1.0)
				if text_level >= 1:
					_txt(lf, Vector2(bx + bw + 10.0 if left else bx - 100.0, ry + 11.0), lab, HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT, 92.0, 16, col.lightened(0.35), 3)
			ry += 18.0
		if fl.data.has("elegance"):   # Elegância Arcana (Varhen): barra fina verde; pulsa enquanto ativa
			var ecol := Color(0.4, 1.0, 0.55)
			var eact: bool = fl.eleg_left > 0
			var ew := 230.0
			var ex := x0 + 22.0 if left else x0 + w - 22.0 - ew
			var eb := _para(ex, ex + ew, ry + 2.0, 7.0, -3.0)
			draw_colored_polygon(eb, Color(0.06, 0.06, 0.1, 0.92))
			if fl.elegance > 0.0:
				_fill_grad(_para(ex, ex + ew * clampf(fl.elegance / 100.0, 0.0, 1.0), ry + 2.0, 7.0, -3.0), ecol.lightened(0.3 if eact else 0.1), ecol.darkened(0.35))
			_outline(eb, ecol.lightened(0.2) if eact else GOLD.darkened(0.3), 1.5 if eact else 1.0)
			if text_level >= 1:
				_txt(lf, Vector2(ex + ew + 10.0 if left else ex - 90.0, ry + 10.0), "ELEGÂNCIA", HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT, 90.0, 15, ecol.lightened(0.3), 3)
			ry += 14.0
		# combo
		var c: Dictionary = combo[i]
		if c["n"] >= 2 and c["t"] > 0:
			var pop := 1.0 + clampf(float(c["t"]) - 50.0, 0.0, 10.0) * 0.03
			var tx := 40.0 if left else size.x - 300.0
			var al3 := HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT
			_txt(tf, Vector2(tx, 270), "%d" % c["n"], al3, 260.0, int(84 * pop), Color(1, 0.97, 0.88), 8)
			if text_level >= 1:
				_txt(lf, Vector2(tx, 304), "HITS", al3, 260.0, 30, Color(1.0, 0.82, 0.4), 5)
				if int(c.get("dmg", 0)) > 0:
					_txt(lf, Vector2(tx, 334), "%d" % int(c["dmg"]), al3, 260.0, 22, Color(1, 0.97, 0.88, 0.85), 4)
	# timer
	var cx := size.x * 0.5
	var cy := 56.0
	var t1 := PackedVector2Array([Vector2(cx, cy - 46), Vector2(cx + 46, cy), Vector2(cx, cy + 46), Vector2(cx - 46, cy)])
	var t2 := PackedVector2Array([Vector2(cx, cy - 38), Vector2(cx + 38, cy), Vector2(cx, cy + 38), Vector2(cx - 38, cy)])
	draw_colored_polygon(t1, Color(0.04, 0.03, 0.08, 0.96))
	_outline(t1, GOLD, 3.0)
	draw_colored_polygon(t2, Color(0.11, 0.08, 0.17))
	_outline(t2, Color(0.55, 0.42, 0.2, 0.9), 1.5)
	var secs_n := int(ceil(float(sim.frames_left) / 60.0))
	var urgent := secs_n <= 10
	_txt(tf, Vector2(cx - 40.0, cy + 14.0), str(secs_n), HORIZONTAL_ALIGNMENT_CENTER, 80.0, 40, Color(1.0, 0.45, 0.35) if urgent and int(tt * 3.0) % 2 == 0 else Color(1, 0.97, 0.9), 5)
	# banners
	if banner != "":
		_txt(Fonts.title(800), Vector2(0, size.y * 0.42), banner, HORIZONTAL_ALIGNMENT_CENTER, size.x, 96, Color(1.0, 0.92, 0.62), 10)
	if flair != "" and text_level >= 1:
		_txt(Fonts.title(700), Vector2(0, size.y * 0.42 + 52.0), flair, HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color(1.0, 0.86, 0.45), 5)
	elif sub_banner != "" and text_level >= 2:
		_txt(Fonts.title(500), Vector2(0, size.y * 0.42 + 52.0), sub_banner, HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color(0.93, 0.93, 0.98), 5)


## Barra com a ponta voltada ao centro inclinada (esquerda: "/", direita: "\").
func _bar_shape(x: float, w: float, y: float, h: float, left: bool) -> PackedVector2Array:
	var s := SHEAR * h / 26.0 * 0.5
	if left:
		return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w - s, y + h), Vector2(x, y + h)])
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x + s, y + h)])
