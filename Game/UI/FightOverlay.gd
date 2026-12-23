extends Control
const UiFit = preload("res://Game/UI/UiFit.gd")
## Camada de apresentação da luta: cartões de intro com fala, menu de pausa e tela de resultado.
const Fonts = preload("res://Game/UI/Fonts.gd")
const TexUtil = preload("res://Game/Core/TexUtil.gd")
const MenuKit = preload("res://Game/UI/MenuKit.gd")
const HelpOverlay = preload("res://Game/UI/HelpOverlay.gd")
const GOLD := Color(0.86, 0.70, 0.36)
var scene
var tt := 0.0


func _ready() -> void:
	UiFit.attach(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(d: float) -> void:
	tt += d
	queue_redraw()


func _btn_list(items: Array, idx: int, cx: float, y0: float, step: float, w := 380.0) -> void:
	## Lista de botões no estilo do menu novo: placa inclinada com barra de acento no item selecionado.
	var f := Fonts.title(700)
	for i in items.size():
		var y := y0 + i * step
		var sel := i == idx
		var r := Rect2(cx - w * 0.5, y - 32.0, w, 46.0)
		if sel:
			MenuKit.plate(self, r, 1.0)
		else:
			draw_rect(Rect2(r.position.x, r.position.y + 6, w * 0.82, r.size.y - 12), Color(0.04, 0.03, 0.08, 0.55))
		draw_string(f, Vector2(cx - w * 0.5 + (28.0 if sel else 20.0), y + 2.0), items[i], HORIZONTAL_ALIGNMENT_LEFT, w - 40.0, 24, Color(1, 0.95, 0.8) if sel else Color(0.7, 0.67, 0.75))


## Cutscene em close: nome do falante e fala legendada (a fala só aparece com texto ≥ 1; faixas e nome sempre).
func _draw_cut(card: Dictionary) -> void:
	var t: float = float(card["t"])
	var sp := String(card.get("speaker", ""))
	if sp == "":
		return
	var fi: float = clampf(t * 7.0, 0.0, 1.0)
	var fo: float = clampf((1.0 - t) * 10.0, 0.0, 1.0)
	var al: float = minf(fi, fo)
	var left: bool = int(card["side"]) == 0
	var al_h := HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT
	var bx := 80.0 if left else 400.0
	var slide: float = (1.0 - fi) * (-50.0 if left else 50.0)
	draw_string(Fonts.title(800), Vector2(bx + slide, 640), sp, al_h, 800.0, 64, Color(1, 0.96, 0.85, al))
	draw_rect(Rect2(bx + slide if left else bx + 800.0 - 140.0 - slide, 654, 140, 3), Color(GOLD, al))
	if scene.text_level >= 1 and String(card.get("line", "")) != "":
		var la: float = clampf((t - 0.22) * 5.0, 0.0, 1.0) * fo
		var txt := "“%s”" % String(card["line"])
		var lx := 80.0 if left else 1200.0 - 900.0   # caixa de 900 px: falas longas quebram em até 2 linhas
		var fs := 24 if txt.length() <= 58 else 21
		draw_multiline_string(Fonts.title(500), Vector2(lx, 690 if txt.length() <= 58 else 683), txt, al_h, 900.0, fs, 2, Color(0.94, 0.92, 0.98, la))


func _draw() -> void:
	if scene == null:
		return
	_draw_subtitle()
	var card: Dictionary = scene.intro_card
	if not card.is_empty():
		var k: float = clampf(float(card["t"]) * 6.0, 0.0, 1.0)
		var out: float = clampf((1.0 - float(card["t"])) * 8.0, 0.0, 1.0)
		var a: float = minf(k, out)
		if card.has("cut"):
			a = 1.0   # faixas fixas durante toda a cutscene
		# faixas de cinema
		draw_rect(Rect2(-4000, -4000, 9280, 4000.0 + 70.0 * a), Color(0, 0, 0, 0.92))
		draw_rect(Rect2(-4000, 720.0 - 160.0 * a, 9280, 4160.0 * a), Color(0, 0, 0, 0.92))
		draw_rect(Rect2(-4000, 70.0 * a - 2.0, 9280, 2), Color(GOLD, 0.7 * a))
		draw_rect(Rect2(-4000, 720.0 - 160.0 * a, 9280, 2), Color(GOLD, 0.7 * a))
		if card.has("cut"):
			_draw_cut(card)
		elif int(card["side"]) < 0:   # plano geral da arena: título e confronto
			draw_string(Fonts.label(true), Vector2(0, 40), String(card["arena"]), HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 20, Color(GOLD, a))
			draw_string(Fonts.title(800), Vector2(0, 640), String(card["name"]), HORIZONTAL_ALIGNMENT_CENTER, 1280.0, clampi(int(56.0 * 26.0 / maxf(26.0, float(String(card["name"]).length()))), 30, 56), Color(1, 0.96, 0.85, a))
			if scene.text_level >= 1 and String(card.get("blurb", "")) != "":
				draw_string(Fonts.title(500), Vector2(0, 600), "“%s”" % String(card["blurb"]), HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 20, Color(0.92, 0.9, 0.96, a * clampf((float(card["t"]) - 0.15) * 4.0, 0.0, 1.0)))
			if scene.text_level >= 2:
				draw_string(Fonts.label(), Vector2(0, 690), "ENTER pula a apresentação", HORIZONTAL_ALIGNMENT_CENTER, 1280.0, 16, Color(0.8, 0.8, 0.85, 0.55 * a))
		else:
			var left: bool = card["side"] == 0
			var al := HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT
			var bx := 80.0 if left else 400.0
			var slide: float = (1.0 - clampf(float(card["t"]) * 5.0, 0.0, 1.0)) * (-60.0 if left else 60.0)
			var tagl := String(card["tag"])
			if String(card.get("with", "")) != "":
				tagl += "   ·   COM " + String(card["with"])
			if String(card.get("vs", "")) != "":
				tagl += "   ·   CONTRA " + String(card["vs"])
			if scene.text_level >= 1:
				draw_string(Fonts.label(true), Vector2(bx + slide, 584), tagl, al, 800.0, 22, Color(GOLD, a))
			draw_string(Fonts.title(800), Vector2(bx + slide * 0.5, 652), String(card["name"]).to_upper(), al, 800.0, 66, Color(1, 0.96, 0.85, a))
			var la: float = clampf((float(card["t"]) - 0.25) * 4.0, 0.0, 1.0) * out
			if scene.text_level >= 1:
				draw_string(Fonts.title(500), Vector2(bx, 692), "“%s”" % String(card["line"]), al, 800.0, 22, Color(0.92, 0.9, 0.96, la))
	if scene.pause_open and not scene.photo_open:
		var pk := minf(1.0, float(scene.get_meta("pause_k", 0.0)) + 0.12)
		scene.set_meta("pause_k", pk)
		var pe := MenuKit.ease_out(pk)
		for gi in 28:   # sombra lateral onde ficam o título e a lista
			draw_rect(Rect2(-4000, -4000, 4000 + 30 + gi * 24.0, 8720), Color(0.02, 0.01, 0.05, 0.7 * pow(1.0 - float(gi) / 28.0, 2.0) * pe))
		draw_rect(UiFit.FULL, Color(0.02, 0.01, 0.05, 0.38 * pe))
		MenuKit.spaced(self, "COMBATE INTERROMPIDO", Vector2(80 - (1.0 - pe) * 40.0, 196), 17, Color(GOLD, pe), 3.0, Fonts.label(true))
		draw_string(Fonts.title(800), Vector2(78 - (1.0 - pe) * 40.0, 270), "PAUSA", HORIZONTAL_ALIGNMENT_LEFT, 700, 84, Color(1, 0.96, 0.85, pe))
		draw_rect(Rect2(80, 288, 320.0 * pe, 3), Color(GOLD, pe))
		if scene.pause_sub:
			MenuKit.spaced(self, "AJUSTES DE ÁUDIO", Vector2(80, 340), 17, Color(GOLD, pe), 3.0, Fonts.label(true))
			for i in scene.PAUSE_AUDIO.size():
				var row: Array = scene.PAUSE_AUDIO[i]
				var y: float = 400.0 + i * 64.0
				var sel: bool = i == scene.pause_aidx
				var frac: float = clampf((scene.audio_setting(String(row[1])) - float(row[2])) / (0.0 - float(row[2])), 0.0, 1.0)
				if sel:
					MenuKit.plate(self, Rect2(80, y - 32, 520, 46), 1.0)
				draw_string(Fonts.title(700), Vector2(108, y + 2), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, 200, 24, Color(1, 0.95, 0.8) if sel else Color(0.7, 0.67, 0.75))
				draw_rect(Rect2(260, y - 8, 240, 6), Color(0.15, 0.12, 0.2, 0.9))
				draw_rect(Rect2(260, y - 8, 240.0 * frac, 6), GOLD)
				draw_string(Fonts.label(true), Vector2(510, y), "%d%%" % int(frac * 100.0), HORIZONTAL_ALIGNMENT_LEFT, 80, 20, Color(1, 0.9, 0.6))
			draw_string(Fonts.label(), Vector2(80, 660), "↑↓ escolher   ◄► ajustar   Esc voltar", HORIZONTAL_ALIGNMENT_LEFT, 800, 18, Color(0.8, 0.8, 0.85, 0.7 * pe))
			return
		_btn_list(scene.PAUSE_ITEMS, scene.pause_idx, 80.0 + 190.0 - (1.0 - pe) * 40.0, 350.0, 58.0, 380.0)
		draw_string(Fonts.label(), Vector2(80, 660), "↑↓ navegar   Enter confirmar   Esc continuar", HORIZONTAL_ALIGNMENT_LEFT, 800, 18, Color(0.8, 0.8, 0.85, 0.7 * pe))
	else:
		scene.set_meta("pause_k", 0.0)
	_draw_ult()
	if scene.mode == "training" and scene.text_level >= 1:
		draw_string(Fonts.label(), Vector2(0, 700), "TREINO · F9 abre as ferramentas de teste (não existem em outros modos)", HORIZONTAL_ALIGNMENT_CENTER, 1280, 14, Color(0.9, 0.85, 0.6, 0.65))
	if scene.low_k > 0.02:
		var beat := pow(maxf(0.0, sin(float(scene.heart_t) * 0.12)), 3.0)
		var a0: float = scene.low_k * (0.16 + 0.22 * beat)
		for gi in 14:
			var t := float(gi) / 14.0
			var al := a0 * pow(1.0 - t, 2.0)
			var w := 14.0 + gi * 14.0
			draw_rect(Rect2(0, 0, w, 720), Color(0.75, 0.04, 0.06, al / 1.4))
			draw_rect(Rect2(1280.0 - w, 0, w, 720), Color(0.75, 0.04, 0.06, al / 1.4))
			draw_rect(Rect2(0, 0, 1280, w * 0.6), Color(0.75, 0.04, 0.06, al / 1.4))
			draw_rect(Rect2(0, 720.0 - w * 0.6, 1280, w * 0.6), Color(0.75, 0.04, 0.06, al / 1.4))
	if scene.mode == "training" and scene.rec_mode > 0 and not scene.train_panel:
		var blink := 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.008)
		if scene.rec_mode == 1:
			draw_string(Fonts.title(800), Vector2(0, 150), "● GRAVANDO  %d/%d" % [scene.rec_buf.size(), scene.REC_MAX], HORIZONTAL_ALIGNMENT_CENTER, 1280, 26, Color(1.0, 0.3, 0.3, blink))
			draw_string(Fonts.label(), Vector2(0, 174), "o boneco usa os comandos do Jogador 2 · F9 → Gravar para parar", HORIZONTAL_ALIGNMENT_CENTER, 1280, 15, Color(0.9, 0.85, 0.85, 0.7))
		else:
			draw_string(Fonts.title(800), Vector2(0, 150), "▶ REPETINDO GRAVAÇÃO", HORIZONTAL_ALIGNMENT_CENTER, 1280, 26, Color(0.5, 0.9, 1.0, blink))
	if scene.train_panel:
		draw_rect(UiFit.FULL, Color(0, 0, 0, 0.66))
		draw_string(Fonts.title(800), Vector2(0, 90), "FERRAMENTAS DE TREINO", HORIZONTAL_ALIGNMENT_CENTER, 1280, 40, GOLD)
		draw_string(Fonts.label(), Vector2(0, 120), "Somente no modo Treino · ferramentas de depuração", HORIZONTAL_ALIGNMENT_CENTER, 1280, 16, Color(0.9, 0.5, 0.4))
		var items: Array = scene.train_items()
		var f := Fonts.title(600)
		for i in items.size():
			var y := 168.0 + i * 46.0
			var sel: bool = i == scene.train_sel
			var rr := Rect2(300, y - 28, 680, 38)
			draw_rect(rr, Color(0.10, 0.07, 0.14, 0.92) if sel else Color(0.05, 0.04, 0.08, 0.7))
			draw_rect(rr, GOLD if sel else Color(0.4, 0.33, 0.22, 0.7), false, 2.0 if sel else 1.0)
			draw_string(f, Vector2(316, y), String(items[i][0]), HORIZONTAL_ALIGNMENT_LEFT, 420.0, 20, Color(1, 0.95, 0.8) if sel else Color(0.75, 0.72, 0.7))
			draw_string(f, Vector2(640, y), String(items[i][1]), HORIZONTAL_ALIGNMENT_RIGHT, 330.0, 18, Color(0.7, 0.9, 1.0))
		draw_string(Fonts.label(), Vector2(0, 700), "↑↓ navegar   ◄► alterar   Enter executar   F9/Esc fechar", HORIZONTAL_ALIGNMENT_CENTER, 1280, 16, Color(0.8, 0.8, 0.85, 0.7))
	var r: Dictionary = scene.result
	if not r.is_empty() and scene.echo == null:
		var cl: float = float(scene.VICTORY_CLOSE) if scene.echo == null else 0.0
		if float(r["t"]) < cl:   # close de vitória: faixas de cinema + nome e fala do vencedor
			draw_rect(Rect2(-4000, -4000, 9280, 4070), Color(0, 0, 0, 0.92))
			draw_rect(Rect2(-4000, 560, 9280, 4160), Color(0, 0, 0, 0.92))
			draw_rect(Rect2(-4000, 68, 9280, 2), Color(GOLD, 0.7))
			draw_rect(Rect2(-4000, 560, 9280, 2), Color(GOLD, 0.7))
			_draw_cut({"t": clampf(float(r["t"]) / cl, 0.0, 1.0) * 0.9, "side": 0 if r["winner"] == 0 else 1, "speaker": String(r["name"]).to_upper(), "line": String(r["line"])})
			return
		var a2: float = clampf((float(r["t"]) - cl) / 40.0, 0.0, 1.0)
		var wl: bool = r["winner"] == 0
		draw_rect(UiFit.FULL, Color(0, 0, 0, 0.35 * a2))
		var px := 70.0 if wl else 1210.0
		var al2 := HORIZONTAL_ALIGNMENT_LEFT if wl else HORIZONTAL_ALIGNMENT_RIGHT
		var bx2 := 70.0 if wl else 410.0
		var wpart: String = String(scene.partner_ids[int(r["winner"])]) if int(r["winner"]) >= 0 and int(r["winner"]) < 2 else ""
		var vtxt := "VITÓRIA"
		if wpart != "" and scene.text_level >= 1:
			vtxt = "VITÓRIA DA DUPLA  ·  %s + %s" % [String(scene.sim.f[int(r["winner"])].data["name"]).to_upper(), String(scene.sim.bench[int(r["winner"])].data["name"]).to_upper()]
		draw_string(Fonts.label(true), Vector2(bx2, 120), vtxt, al2, 800.0, 30, Color(GOLD, a2))
		draw_string(Fonts.title(800), Vector2(bx2, 190), String(r["name"]).to_upper(), al2, 800.0, 76, Color(1, 0.96, 0.85, a2))
		if scene.text_level >= 1:
			draw_string(Fonts.title(500), Vector2(bx2, 232), "“%s”" % String(r["line"]), al2, 800.0, 22, Color(0.92, 0.9, 0.96, a2))
		if scene.text_level >= 1 and String(r.get("lose_line", "")) != "":
			draw_string(Fonts.title(400), Vector2(bx2, 262), "%s, derrotado: “%s”" % [String(r["lose_name"]), String(r["lose_line"])], al2, 800.0, 18, Color(0.75, 0.72, 0.82, a2 * 0.9))
		var compact: bool = (r["stats"] as Array).size() > 4
		var step: float = 38.0 if compact else 66.0
		var fs2: int = 24 if compact else 34
		var y := 290.0 if compact else 312.0
		var cx0: float = 70.0 if wl else 850.0
		for line in (r["stats"] if scene.text_level >= 1 else []):
			var kc := Color(0.75, 0.72, 0.8, a2)
			var vc := Color(1, 1, 1, a2)
			if String(line[0]) == "CONQUISTA":
				kc = Color(GOLD, a2)
				vc = Color(1.0, 0.9, 0.55, a2)
			if compact:
				# uma linha: rótulo e valor lado a lado
				draw_string(Fonts.label(true), Vector2(cx0, y), String(line[0]), HORIZONTAL_ALIGNMENT_LEFT, 800.0, 17, kc)
				draw_string(Fonts.label(true), Vector2(cx0 + 190.0, y), String(line[1]), HORIZONTAL_ALIGNMENT_LEFT, 800.0, fs2, vc)
			else:
				draw_string(Fonts.label(true), Vector2(bx2, y), String(line[0]), al2, 800.0, 20, kc)
				draw_string(Fonts.label(true), Vector2(bx2, y + step * 0.36), String(line[1]), al2, 800.0, fs2, vc)
			y += step
		if float(r["t"]) > 50.0 + cl:
			_btn_list(scene.result_items(), r["idx"], (260.0 if wl else 1020.0), 600.0 if compact else 536.0, 56.0, 340.0)


var _port_cache := {}


func _draw_subtitle() -> void:
	var sb: Dictionary = scene.subtitle
	if sb.is_empty() or scene.text_level < 1:
		return
	var a: float = clampf(float(sb["t"]) / 20.0, 0.0, 1.0)
	var txt := String(sb["text"])
	var w := 760.0
	var r := Rect2(640.0 - w * 0.5, 600.0, w, 62.0)
	draw_rect(r, Color(0.03, 0.02, 0.06, 0.78 * a))
	var side_c := Color(0.9, 0.75, 0.4, a)
	draw_rect(Rect2(r.position.x, r.position.y, 4, r.size.y), side_c)
	draw_string(Fonts.label(true), Vector2(r.position.x + 18, r.position.y + 22), String(sb["name"]), HORIZONTAL_ALIGNMENT_LEFT, w - 30, 16, side_c)
	draw_string(Fonts.title(500), Vector2(r.position.x + 18, r.position.y + 48), txt, HORIZONTAL_ALIGNMENT_LEFT, w - 30, 24, Color(1, 0.97, 0.9, a))


func _portrait(cid: String) -> Texture2D:
	if not _port_cache.has(cid):
		_port_cache[cid] = TexUtil.load_tex("res://Assets/Characters/%s/Portrait/portrait.png" % cid)
	return _port_cache[cid]


## Apresentação das ultimates: faixas de cinema, cut-in diagonal com retrato e nome, números de dano.
func _draw_ult() -> void:
	if scene.sim == null:
		return
	var cin: bool = scene.sim.cine != null
	var bar: float = float(scene.get_meta("ult_bar", 0.0))
	bar = move_toward(bar, 1.0 if cin else 0.0, 0.08)
	scene.set_meta("ult_bar", bar)
	if bar > 0.01:
		var e := bar * bar * (3.0 - 2.0 * bar)
		draw_rect(Rect2(-4000, -4000, 9280, 4000.0 + 52.0 * e), Color(0, 0, 0, 0.95))
		draw_rect(Rect2(-4000, 720.0 - 52.0 * e, 9280, 4052.0 * e), Color(0, 0, 0, 0.95))
	# números de dano flutuando sobre a vítima
	for pp in (scene.ult_pops if scene.text_level >= 2 else []):
		var tp: float = float(pp["t"])
		if scene.cam.is_position_behind(pp["p"]):
			continue
		var sp: Vector2 = scene.cam.unproject_position(pp["p"]) - position
		var rise := tp * 0.9 + 40.0
		var pop := 1.0 + 0.7 * maxf(0.0, 1.0 - tp / 6.0)
		var fs := int((64 if pp["big"] else 44) * pop)
		var a4: float = clampf((70.0 - tp) / 25.0, 0.0, 1.0)
		var c4: Color = pp["col"]
		var txt := str(int(pp["n"]))
		draw_string(Fonts.title(900), Vector2(sp.x - 200 + 3, sp.y - rise + 3), txt, HORIZONTAL_ALIGNMENT_CENTER, 400.0, fs, Color(0, 0, 0, 0.8 * a4))
		draw_string(Fonts.title(900), Vector2(sp.x - 200, sp.y - rise), txt, HORIZONTAL_ALIGNMENT_CENTER, 400.0, fs, Color(1, 0.96, 0.8, a4).lerp(c4, 0.35))
