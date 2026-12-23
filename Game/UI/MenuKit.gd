extends RefCounted
## Kit visual compartilhado por todas as telas de menu (mesma linguagem: preto, dourado, vermelho escuro, púrpura).
## Funções estáticas que desenham num Control (`c`) com a área de projeto 1280x720. Só apresentação.
const CharIdentity = preload("res://Game/Core/CharIdentity.gd")
const Fonts = preload("res://Game/UI/Fonts.gd")
const GOLD := Color(0.86, 0.70, 0.36)
const GOLD_HI := Color(1.0, 0.90, 0.58)
const CREAM := Color(1.0, 0.95, 0.80)
const CRIMSON := Color(0.55, 0.07, 0.12)
const PURPLE := Color(0.30, 0.16, 0.46)
const INK := Color(0.04, 0.03, 0.07)
const FULLR := Rect2(-4000, -4000, 9280, 8720)


static func ease_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


static func ease_back(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)


## Entrada escalonada: 0..1 para o item `i` (cada um atrasa `step` s) a partir do tempo de tela `t`.
static func stagger(t: float, i: int, step := 0.07, dur := 0.45) -> float:
	return ease_out((t - float(i) * step) / dur)


# ------------------------------------------------------------------ texto
static func text(c: Control, s: String, p: Vector2, size: int, col: Color, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT, font: Font = null, shadow := true) -> void:
	var f: Font = font if font != null else Fonts.title(600)
	if shadow:
		var lum := col.r * 0.3 + col.g * 0.59 + col.b * 0.11
		if lum > 0.4:   # sombra só sob texto claro; texto escuro (sobre dourado) fica nítido, sem borrão
			c.draw_string(f, p + Vector2(1.5, 2), s, al, w, size, Color(0, 0, 0, col.a * (0.65 if size >= 22 else 0.5)))
	c.draw_string(f, p, s, al, w, size, col)


static func text_fit(c: Control, s: String, p: Vector2, size: int, col: Color, w: float, al := HORIZONTAL_ALIGNMENT_LEFT, font: Font = null, min_size := 16) -> void:
	var f: Font = font if font != null else Fonts.title(700)
	var sz := size
	while sz > min_size and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w:
		sz -= 1
	text(c, s, p, sz, col, w, al, f)


## Quebra de linha por largura real em pixels. Devolve o y final.
static func para(c: Control, s: String, p: Vector2, w: float, size: int, col: Color, step: float, font: Font = null, max_lines := 99) -> float:
	var f: Font = font if font != null else Fonts.label()
	var line := ""
	var y := p.y
	var n := 0
	for word in s.split(" "):
		var test := (line + " " + word) if line != "" else word
		if f.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w and line != "":
			c.draw_string(f, Vector2(p.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, w + 8, size, col)
			y += step
			n += 1
			if n >= max_lines:
				return y
			line = word
		else:
			line = test
	if line != "":
		c.draw_string(f, Vector2(p.x, y), line, HORIZONTAL_ALIGNMENT_LEFT, w + 8, size, col)
		y += step
	return y


## Texto com letras espaçadas (subtítulos).
static func spaced(c: Control, s: String, p: Vector2, size: int, col: Color, gap: float, font: Font = null, center_w := -1.0) -> void:
	var f: Font = font if font != null else Fonts.title(600)
	var total := 0.0
	for ch in s:
		total += f.get_string_size(String(ch), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + gap
	total -= gap
	var x := p.x
	if center_w > 0.0:
		x = p.x + (center_w - total) * 0.5
	for ch in s:
		var cs := String(ch)
		c.draw_string(f, Vector2(x, p.y), cs, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
		x += f.get_string_size(cs, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + gap


# ------------------------------------------------------------------ logo
static var _tex_cache := {}


## Carrega uma textura de Assets (importada ou, se ainda não importada, direto do arquivo). null se não existir.
static func tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t: Texture2D = null
	if ResourceLoader.exists(path):
		t = load(path) as Texture2D
	if t == null:
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null:
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
	_tex_cache[path] = t
	return t


## Logo VERDEN com brilho que varre as letras e subtítulo; `a` = opacidade de entrada, `tt` = tempo.
static func logo(c: Control, p: Vector2, size: int, tt: float, a: float, width := 460.0) -> void:
	var lt := tex("res://Assets/UI/logo_verden.png")
	if lt != null:
		# logo oficial (arte do usuário): cabe no bloco do título, com respiração suave e brilho dourado que varre
		var w := 440.0 * float(size) / 98.0
		var h := w * float(lt.get_height()) / float(lt.get_width())
		var r := Rect2(Vector2(p.x - 26.0, p.y - 126.0), Vector2(w, h))
		var br := 0.93 + 0.07 * sin(tt * 1.3)
		c.draw_texture_rect(lt, r, false, Color(br, br, br, a))
		var sweep := fmod(tt * 0.35, 2.2) - 0.6   # faixa de brilho cruzando as letras (aditivo suave)
		if sweep > 0.0 and sweep < 1.0:
			var gx := r.position.x + r.size.x * sweep
			c.draw_rect(Rect2(gx - 18.0, r.position.y + r.size.y * 0.30, 36.0, r.size.y * 0.30), Color(GOLD_HI.r, GOLD_HI.g, GOLD_HI.b, 0.05 * a * sin(sweep * PI)))
		return
	var f := Fonts.title(900)
	var s := "VERDEN"
	var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var sc := minf(1.0, width / tw)
	var sz := int(size * sc)
	var x := p.x
	var wave_pos := fmod(tt * 0.55, 3.2) * 1.0
	# halo dourado atrás das letras
	for k in 3:
		var halo := Color(GOLD.r, GOLD.g, GOLD.b, 0.05 * a * (3 - k))
		for d in [Vector2(-3 - k * 2, 0), Vector2(3 + k * 2, 0), Vector2(0, -3 - k * 2), Vector2(0, 3 + k * 2)]:
			c.draw_string(f, p + d, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, halo)
	var i := 0
	for ch in s:
		var cs := String(ch)
		var w := f.get_string_size(cs, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		var glint := clampf(1.0 - absf(wave_pos - float(i) * 0.5) * 1.6, 0.0, 1.0)
		var col := CREAM.lerp(Color(1, 1, 0.95), glint)
		col.a = a
		c.draw_string(f, Vector2(x + 3, p.y + 4), cs, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0.25, 0.02, 0.06, 0.9 * a))
		c.draw_string(f, Vector2(x, p.y), cs, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
		x += w
		i += 1
	var wtot := x - p.x
	# filete dourado com pulso
	var pulse := 0.8 + 0.2 * sin(tt * 1.7)
	var ly := p.y + 18.0
	c.draw_rect(Rect2(p.x + 4, ly, wtot * pulse * a, 2), Color(GOLD, 0.9 * a))
	c.draw_rect(Rect2(p.x + 4, ly + 5, wtot * 0.55 * a, 1), Color(CRIMSON.lightened(0.25), 0.8 * a))
	c.draw_colored_polygon(PackedVector2Array([Vector2(p.x + wtot * pulse * a + 4, ly - 4), Vector2(p.x + wtot * pulse * a + 12, ly + 1), Vector2(p.x + wtot * pulse * a + 4, ly + 6)]), Color(GOLD_HI, a))
	spaced(c, "THE LAST VESTIGE", Vector2(p.x + 6, ly + 42), maxi(16, int(size * 0.27)), Color(GOLD.r, GOLD.g, GOLD.b, a), 5.0 * sc, Fonts.title(600))


# ------------------------------------------------------------------ painéis
## Painel ornamentado: fundo escuro, brilho superior, moldura dourada, cantos em losango.
static func panel(c: Control, r: Rect2, sel := false, a := 0.86, accent := GOLD) -> void:
	## Painel no estilo do menu novo: chapa escura lisa, barra de acento à esquerda e fio no topo (sem moldura ornamental).
	c.draw_rect(Rect2(r.position + Vector2(0, 8), r.size), Color(0, 0, 0, 0.28 * a))
	c.draw_rect(r, Color(INK.r * 0.8, INK.g * 0.8, INK.b * 0.9, a * 0.96))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, minf(r.size.y, 90.0))), Color(accent.r, accent.g, accent.b, 0.05 * a))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color(accent.r, accent.g, accent.b, (0.7 if sel else 0.35) * a))
	c.draw_rect(Rect2(r.position, Vector2(4 if sel else 3, r.size.y)), Color(accent.r, accent.g, accent.b, (1.0 if sel else 0.75) * a))
	c.draw_rect(r, Color(accent.r, accent.g, accent.b, 0.22 if not sel else 0.6), false, 1.0)


static func _diamond(c: Control, p: Vector2, r: float, col: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), col)


## Divisória ornamental horizontal centrada em x.
static func divider(c: Control, x: float, y: float, w: float, a := 1.0) -> void:
	c.draw_rect(Rect2(x - w * 0.5, y, w * 0.5 - 10, 1), Color(GOLD, 0.7 * a))
	c.draw_rect(Rect2(x + 10, y, w * 0.5 - 10, 1), Color(GOLD, 0.7 * a))
	_diamond(c, Vector2(x, y + 0.5), 5.0, Color(GOLD_HI, a))


## Placa inclinada do menu principal; `k` = 0..1 (foco animado).
static func plate(c: Control, r: Rect2, k: float, accent := GOLD) -> void:
	if k <= 0.01:
		return
	var sk := 14.0
	var w := r.size.x * (0.82 + 0.18 * k)
	var pts := PackedVector2Array([r.position + Vector2(sk, 0), r.position + Vector2(w, 0), r.position + Vector2(w - sk, r.size.y), r.position + Vector2(0, r.size.y)])
	c.draw_colored_polygon(pts, Color(0.16, 0.07, 0.17, 0.88 * k))
	c.draw_colored_polygon(PackedVector2Array([r.position + Vector2(sk, 0), r.position + Vector2(sk + 9, 0), r.position + Vector2(9, r.size.y), r.position + Vector2(0, r.size.y)]), Color(accent, k))
	c.draw_line(r.position + Vector2(w, 0), r.position + Vector2(w - sk, r.size.y), Color(accent, 0.8 * k), 2.0)
	c.draw_rect(Rect2(r.position.x + sk, r.position.y + r.size.y - 2, (w - sk) * k, 2), Color(accent, 0.7 * k))


# ------------------------------------------------------------------ controles
static func keycap(c: Control, label: String, p: Vector2, col := CREAM) -> float:
	var f := Fonts.label(true)
	var tw: float = maxf(32.0, f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 18.0)
	var r := Rect2(p + Vector2(0, -22), Vector2(tw, 30))
	c.draw_rect(Rect2(r.position + Vector2(0, 3), r.size), Color(0, 0, 0, 0.55))
	c.draw_rect(r, Color(0.16, 0.13, 0.22, 0.98))
	c.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 9)), Color(1, 1, 1, 0.10))
	c.draw_rect(r, Color(0.7, 0.56, 0.3), false, 1.5)
	c.draw_string(f, p + Vector2(0, -1), label, HORIZONTAL_ALIGNMENT_CENTER, tw, 20, col)
	return tw


## Barra de dicas de comando (canto inferior direito): [(tecla, ação), ...]; `pad` troca por botões do controle.
static func hints(c: Control, items: Array, pad: bool, y := 700.0, right := 1250.0) -> void:
	var f := Fonts.label()
	var total := 0.0
	var widths: Array = []
	for it in items:
		var lab: String = it[1] if pad == false else String(it[2] if it.size() > 2 else it[0])
		var key: String = it[0] if pad == false else String(it[2] if it.size() > 2 else it[0])
		var kw: float = maxf(32.0, Fonts.label(true).get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 18.0)
		var tw := f.get_string_size(String(it[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		widths.append([kw, tw])
		total += kw + 8.0 + tw + 22.0
	var x := right - total + 22.0
	for i in items.size():
		var key2: String = items[i][0]
		if pad and items[i].size() > 2:
			key2 = items[i][2]
		keycap(c, key2, Vector2(x, y))
		x += widths[i][0] + 8.0
		c.draw_string(f, Vector2(x, y - 1), String(items[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85, 0.83, 0.9, 0.85))
		x += widths[i][1] + 22.0


## Slider moderno: trilho, preenchimento dourado com brilho e miolo; r = área total. Devolve o retângulo clicável do trilho.
static func slider(c: Control, r: Rect2, v: float, sel: bool, tt: float) -> Rect2:
	var track := Rect2(r.position.x, r.position.y + r.size.y * 0.5 - 4, r.size.x, 8)
	c.draw_rect(track, Color(0.12, 0.10, 0.16))
	c.draw_rect(track, Color(0.4, 0.32, 0.2, 0.9), false, 1.0)
	var fw := track.size.x * clampf(v, 0.0, 1.0)
	c.draw_rect(Rect2(track.position, Vector2(fw, track.size.y)), Color(GOLD.r, GOLD.g, GOLD.b, 0.95 if sel else 0.7))
	c.draw_rect(Rect2(track.position, Vector2(fw, 3)), Color(1, 1, 0.9, 0.35))
	for i in 11:
		var tx := track.position.x + track.size.x * float(i) / 10.0
		c.draw_rect(Rect2(tx - 0.5, track.position.y + 10, 1, 5 if i % 5 else 8), Color(0.6, 0.5, 0.35, 0.5))
	var kp := Vector2(track.position.x + fw, track.position.y + 4)
	var g := 0.5 + 0.5 * sin(tt * 4.0)
	if sel:
		c.draw_circle(kp, 13.0 + g * 2.0, Color(GOLD, 0.14))
	_diamond(c, kp, 9.0, Color(0.1, 0.07, 0.12))
	_diamond(c, kp, 7.0, GOLD_HI if sel else GOLD)
	return track.grow_individual(8, 14, 8, 14)


## Chave liga/desliga animada (k = 0..1).
static func toggle(c: Control, r: Rect2, k: float, sel: bool) -> void:
	c.draw_rect(r, Color(0.12, 0.10, 0.16))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * k, r.size.y)), Color(GOLD.r, GOLD.g, GOLD.b, 0.55))
	c.draw_rect(r, Color(GOLD, 0.95 if sel else 0.5), false, 1.5)
	var kx := r.position.x + 4.0 + (r.size.x - r.size.y - 4.0 + 0.0) * k
	c.draw_rect(Rect2(kx, r.position.y + 3, r.size.y - 6, r.size.y - 6), GOLD_HI if k > 0.5 else Color(0.6, 0.56, 0.62))


# ------------------------------------------------------------------ atmosfera 2D
## Brasas douradas subindo (determinísticas por tempo, sem estado).
static func embers(c: Control, tt: float, area: Rect2, n := 36, a := 1.0, seed := 0) -> void:
	for i in n:
		var h := float((i + seed) * 7919 % 1000) / 1000.0
		var h2 := float((i + seed) * 104729 % 1000) / 1000.0
		var spd := 14.0 + h2 * 26.0
		var yy := fmod(h * area.size.y + tt * spd, area.size.y)
		var xx := area.position.x + fmod(h2 * area.size.x * 1.7 + sin(tt * 0.6 + h * 9.0) * 22.0 + area.size.x, area.size.x)
		var py := area.position.y + area.size.y - yy
		var life := yy / area.size.y
		var tw := 0.5 + 0.5 * sin(tt * (1.5 + h * 3.0) + h * 20.0)
		var al := (1.0 - life) * clampf(life * 6.0, 0.0, 1.0) * (0.25 + 0.6 * tw) * a
		var rad := 1.0 + h2 * 2.2
		c.draw_circle(Vector2(xx, py), rad * 2.4, Color(GOLD.r, GOLD.g, GOLD.b, al * 0.12))
		c.draw_circle(Vector2(xx, py), rad, Color(1.0, 0.86, 0.5, al))


## Cortina diagonal de transição. k = 0..1 (quanto a tela está coberta). Ao fechar, a cortina cresce da esquerda para a
## direita; ao abrir (`opening`), continua no mesmo sentido: a borda esquerda avança e revela a nova tela.
## A borda dourada brilha e solta fagulhas; um segundo painel mais claro vem atrás, dando profundidade.
static func sweep(c: Control, k: float, tt: float, opening := false) -> void:
	if k <= 0.0:
		return
	var e := k * k * (3.0 - 2.0 * k)   # suaviza início e fim
	var w := 1280.0
	var skew := 150.0
	var lead := -skew + (w + skew * 2.0) * e   # posição da borda que avança
	var panels := [[-90.0, Color(0.07, 0.04, 0.12, 1.0), 0.0], [0.0, Color(0.02, 0.01, 0.04, 1.0), 0.0]]   # fundo mais claro primeiro, cortina escura na frente
	for pn in panels:
		var off: float = pn[0]
		var col: Color = pn[1]
		var pts := PackedVector2Array()
		if not opening:
			var x := lead + off
			pts = PackedVector2Array([Vector2(-200, 0), Vector2(x + skew, 0), Vector2(x - skew, 720), Vector2(-200, 720)])
		else:
			var x2 := (w + skew * 2.0) * (1.0 - e) - skew - off
			pts = PackedVector2Array([Vector2(x2 + skew, 0), Vector2(w + 200, 0), Vector2(w + 200, 720), Vector2(x2 - skew, 720)])
		if pts.size() == 4 and (pts[1].x > pts[0].x or opening):
			c.draw_colored_polygon(pts, col)
	# borda dourada brilhante na frente da cortina
	var ex := lead if not opening else (w + skew * 2.0) * (1.0 - e) - skew
	var a0 := Vector2(ex + skew, 0)
	var a1 := Vector2(ex - skew, 720)
	for g in 5:
		c.draw_line(a0, a1, Color(GOLD.r, GOLD.g, GOLD.b, 0.07 * (5 - g)), 22.0 - g * 4.0)
	c.draw_line(a0, a1, Color(1.0, 0.92, 0.65, 0.95), 2.5)
	# fagulhas na borda
	for i in 46:
		var h := float(i * 7919 % 1000) / 1000.0
		var h2 := float(i * 104729 % 1000) / 1000.0
		var y := h * 720.0
		var bx := ex + skew - (y / 720.0) * skew * 2.0
		var drift := (20.0 + h2 * 90.0) * (1.0 if not opening else 1.0) * (0.4 + 0.6 * sin(tt * 9.0 + h * 12.0) * 0.5 + 0.3)
		var px := bx - drift * (1.0 if not opening else -1.0)
		c.draw_circle(Vector2(px, y), 1.2 + h2 * 2.2, Color(1.0, 0.9, 0.6, 0.85 * (1.0 - h2 * 0.5)))
		c.draw_line(Vector2(px, y), Vector2(px - (30.0 + h2 * 60.0) * (1.0 if not opening else -1.0), y), Color(GOLD.r, GOLD.g, GOLD.b, 0.35), 1.0)


## Vinheta + faixas cinematográficas.
static func vignette(c: Control, strength := 0.5, bars := 0.0) -> void:
	var steps := 14
	for i in steps:
		var k := 1.0 - float(i) / float(steps)
		var w := 14.0
		c.draw_rect(Rect2(-4000, -4000, 4000 + (i * w), 8720), Color(0, 0, 0, strength * k * k * 0.5))
		c.draw_rect(Rect2(1280 - i * w, -4000, 4000, 8720), Color(0, 0, 0, strength * k * k * 0.5))
	for i in 8:
		var k2 := 1.0 - float(i) / 8.0
		c.draw_rect(Rect2(-4000, 720 - i * 14.0, 9280, 4000), Color(0, 0, 0, strength * k2 * k2 * 0.4))
	if bars > 0.0:
		c.draw_rect(Rect2(-4000, -4000, 9280, 4000 + 56.0 * bars), Color(0, 0, 0, 1))
		c.draw_rect(Rect2(-4000, 720 - 56.0 * bars, 9280, 4000), Color(0, 0, 0, 1))


## Sombra suave no topo (legibilidade do título sobre o cenário), sem borda dura.
static func top_shade(c: Control, h := 150.0, a := 0.7) -> void:
	var n := 16
	for i in n:
		var k := 1.0 - float(i) / float(n)
		c.draw_rect(Rect2(-4000, i * h / n, 9280, h / n + 1.0), Color(0.02, 0.01, 0.05, a * k * k))


## Cabeçalho de tela: título grande, subtítulo, filete.
static func header(c: Control, title: String, sub: String, k: float, center := false) -> void:
	var a := clampf(k, 0.0, 1.0)
	var off := (1.0 - ease_out(k)) * -26.0
	if center:
		text(c, title, Vector2(0, 66 + off), 42, Color(CREAM, a), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(800))
		if sub != "":
			text(c, sub, Vector2(0, 92 + off), 18, Color(GOLD, a), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
		divider(c, 640, 104 + off, 420.0 * ease_out(k), a)
	else:
		text(c, title, Vector2(54, 76 + off), 42, Color(CREAM, a), 700, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
		if sub != "":
			text(c, sub, Vector2(56, 104 + off), 18, Color(GOLD, a), 700, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
		c.draw_rect(Rect2(54, 114 + off, 360.0 * ease_out(k), 2), Color(GOLD, a))


## Cor de destaque por lutador (visual): reaproveita a paleta das ultimates.
static func accent(cid: String) -> Color:
	var pal: Dictionary = {
		"trinity": Color(1.0, 0.82, 0.45), "dan": Color(1.0, 0.58, 0.22), "marie": Color(1.0, 0.25, 0.35), "lena": Color(0.78, 0.6, 1.0),
		"hethepheres": Color(0.6, 0.78, 1.0), "caesar": Color(1.0, 0.78, 0.30), "razor": Color(0.62, 0.42, 1.0), "penelope": Color(1.0, 0.55, 0.80),
	}
	return CharIdentity.accent(cid, pal.get(cid, GOLD))


# ------------------------------------------------------------------ fundos por tela
## Atmosfera de fundo: gradação de cor do destaque, raios de luz animados, brilho de chão, moldura com cantos e marca d'água.
## `k` = entrada 0..1; `wm` = texto grande e discreto atrás da interface.
static func backdrop(c: Control, tt: float, accent: Color, k := 1.0, wm := "", wm_a := 0.07, grade := 0.16) -> void:
	k = clampf(k, 0.0, 1.0)
	c.draw_rect(FULLR, Color(accent.r * 0.5, accent.g * 0.35, accent.b * 0.6, grade * k))
	# raios de luz (polígonos com gradiente vertical) que derivam devagar
	for i in 6:
		var h := float(i * 7919 % 1000) / 1000.0
		var x0 := -200.0 + fmod(h * 1500.0 + tt * (6.0 + h * 8.0), 1700.0)
		var wtop := 30.0 + h * 70.0
		var shear := 260.0 + h * 140.0
		var pts := PackedVector2Array([Vector2(x0, -20), Vector2(x0 + wtop, -20), Vector2(x0 + wtop + shear + 90.0, 740), Vector2(x0 + shear, 740)])
		var a := (0.05 + 0.04 * sin(tt * 0.7 + h * 12.0)) * k
		var cols := PackedColorArray([Color(accent.r, accent.g * 0.9 + 0.1, accent.b * 0.8 + 0.2, a), Color(accent.r, accent.g * 0.9 + 0.1, accent.b * 0.8 + 0.2, a), Color(accent, 0.0), Color(accent, 0.0)])
		c.draw_polygon(pts, cols)
	# brilho de chão
	var g := PackedVector2Array([Vector2(-4000, 470), Vector2(5280, 470), Vector2(5280, 780), Vector2(-4000, 780)])
	c.draw_polygon(g, PackedColorArray([Color(accent, 0.0), Color(accent, 0.0), Color(accent, 0.16 * k), Color(accent, 0.16 * k)]))
	# marca d'água
	if wm != "":
		var f := Fonts.title(900)
		var sz := 230
		var w := f.get_string_size(wm, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		while w > 1500.0 and sz > 80:
			sz -= 10
			w = f.get_string_size(wm, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		c.draw_string(f, Vector2(640.0 - w * 0.5 + sin(tt * 0.2) * 14.0, 520.0), wm, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(accent.r, accent.g, accent.b, wm_a * k))
	frame_corners(c, tt, k)


## Moldura de cantos dourados com losangos, estilo "tela de jogo".
static func frame_corners(c: Control, tt: float, k := 1.0) -> void:
	var a := 0.75 * k
	var m := 14.0
	var l := 54.0 * ease_out(k)
	for corner in [[Vector2(m, m), 1.0, 1.0], [Vector2(1280 - m, m), -1.0, 1.0], [Vector2(m, 720 - m), 1.0, -1.0], [Vector2(1280 - m, 720 - m), -1.0, -1.0]]:
		var p: Vector2 = corner[0]
		var sx: float = corner[1]
		var sy: float = corner[2]
		c.draw_line(p, p + Vector2(l * sx, 0), Color(GOLD, a), 2.0)
		c.draw_line(p, p + Vector2(0, l * sy), Color(GOLD, a), 2.0)
		c.draw_line(p + Vector2(7 * sx, 7 * sy), p + Vector2((l * 0.5) * sx, 7 * sy), Color(GOLD, a * 0.45), 1.0)
		_diamond(c, p, 4.0 + 1.2 * sin(tt * 2.0), Color(GOLD_HI, a))


## Placa de informação ("destaque") com arte no topo; devolve o y logo abaixo da arte.
static func art_card(c: Control, r: Rect2, art: Texture2D, accent: Color, a := 1.0, art_h := 190.0) -> float:
	panel(c, r, true, 0.92 * a, accent)
	var ar := Rect2(r.position.x + 8, r.position.y + 8, r.size.x - 16, art_h)
	if art != null:
		# preenche a área mantendo proporção (corte central)
		var ts := art.get_size()
		var sc := maxf(ar.size.x / ts.x, ar.size.y / ts.y)
		var src := Rect2((ts.x - ar.size.x / sc) * 0.5, (ts.y - ar.size.y / sc) * 0.5, ar.size.x / sc, ar.size.y / sc)
		c.draw_texture_rect_region(art, ar, src, Color(1, 1, 1, a))
	else:
		c.draw_rect(ar, Color(accent.r * 0.3, accent.g * 0.3, accent.b * 0.3, a))
	var fade := PackedVector2Array([ar.position + Vector2(0, ar.size.y - 70), ar.position + Vector2(ar.size.x, ar.size.y - 70), ar.end, ar.position + Vector2(0, ar.size.y)])
	c.draw_polygon(fade, PackedColorArray([Color(INK, 0.0), Color(INK, 0.0), Color(INK, 0.95 * a), Color(INK, 0.95 * a)]))
	c.draw_rect(ar, Color(accent, 0.5 * a), false, 1.0)
	return ar.end.y
