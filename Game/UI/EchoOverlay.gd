extends Control
## Ecos de Verden: camada de apresentação (cartão de título, tarjas de cinema, legendas de diálogo, objetivos, avisos e cartão final).
## Só desenha o estado de Modes/EchoRun.gd; não decide nada.
const UiFit = preload("res://Game/UI/UiFit.gd")
const MenuKit = preload("res://Game/UI/MenuKit.gd")
const Fonts = preload("res://Game/UI/Fonts.gd")
const GOLD := Color(0.86, 0.70, 0.36)
const TAGS := {"C": ["CANÔNICO", Color(0.55, 0.9, 0.6)], "A": ["ADAPTAÇÃO", Color(0.6, 0.8, 1.0)], "P": ["A DEFINIR", Color(1.0, 0.7, 0.35)]}
var run: RefCounted
var scene
var tt := 0.0
var bars := 0.0
var banner := ""       ## aviso grande temporário
var banner_t := 0.0
var end_t := -1.0
var end_idx := 0


func _ready() -> void:
	UiFit.attach(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_banner(s: String) -> void:
	banner = s
	banner_t = 2.4


func _process(d: float) -> void:
	tt += d
	banner_t = maxf(0.0, banner_t - d)
	var want := 1.0 if (run != null and run.busy()) else 0.0
	bars = move_toward(bars, want, d * 2.5)
	if run != null and run.phase == "ending" and end_t < 0.0:
		end_t = 0.0
	if end_t >= 0.0:
		end_t += d
	queue_redraw()


func _speaker_col(who: String) -> Color:
	return MenuKit.accent(who)


func _tag_chip(s: String, p: Vector2, tag: String, a := 1.0) -> float:
	var t: Array = TAGS.get(tag, TAGS["A"])
	var col: Color = t[1]
	col.a = a
	var f := Fonts.label(true)
	var w := f.get_string_size(String(t[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12.0
	draw_rect(Rect2(p, Vector2(w, 18)), Color(col.r * 0.2, col.g * 0.2, col.b * 0.2, 0.85 * a))
	draw_rect(Rect2(p, Vector2(w, 18)), col, false, 1.0)
	draw_string(f, p + Vector2(6, 14), String(t[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)
	return w


func _draw() -> void:
	if run == null:
		return
	var e: Dictionary = run.echo
	# tarjas de cinema
	if bars > 0.01:
		var h := 70.0 * MenuKit.ease_out(bars)
		draw_rect(Rect2(0, 0, 1280, h), Color(0, 0, 0, 1))
		draw_rect(Rect2(0, 720 - h, 1280, h), Color(0, 0, 0, 1))
	match run.phase:
		"title":
			_title(e)
		"talk", "beat":
			_subtitle()
		"fight":
			_objectives()
		"finale":
			_subtitle()
	if banner_t > 0.0 and run.phase != "title":
		var a := clampf(banner_t * 2.0, 0.0, 1.0)
		var k := MenuKit.ease_out(clampf((2.4 - banner_t) * 4.0, 0.0, 1.0))
		MenuKit.spaced(self, banner, Vector2(0, 190 - 10 * (1.0 - k)), 34, Color(1, 0.92, 0.7, a), 6.0, Fonts.title(800), 1280.0)
	if run.phase == "ending":
		_ending()


func _title(e: Dictionary) -> void:
	var t: int = run.t
	var a := clampf(float(t) / 40.0, 0.0, 1.0) * clampf((230.0 - float(t)) / 30.0, 0.0, 1.0) if t > 150 else clampf(float(t) / 40.0, 0.0, 1.0)
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.01, 0.03, 0.88 * a))
	MenuKit.spaced(self, "ECOS DE VERDEN", Vector2(0, 118), 22, Color(0.86, 0.7, 0.36, a), 9.0, Fonts.title(600), 1280.0)
	MenuKit.divider(self, 440, 150, 400, a)
	MenuKit.text(self, String(e["title"]), Vector2(0, 205), 54, Color(1, 0.95, 0.85, a), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(800))
	MenuKit.text(self, String(e["subtitle"]) + "   ·   " + String(e["place"]), Vector2(0, 250), 20, Color(0.8, 0.75, 0.7, a), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label(true))
	var y := 330.0
	for c in e["context"]:
		var yy := MenuKit.para(self, String(c["text"]), Vector2(250, y), 780, 20, Color(0.92, 0.9, 0.86, a), 28.0, Fonts.label())
		_tag_chip("", Vector2(250, y - 40), String(c.get("tag", "C")), a * 0.0)
		y = yy + 14.0
	MenuKit.text(self, "Fonte: " + String(e["source"]), Vector2(0, 650), 15, Color(0.6, 0.58, 0.55, a), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label())
	MenuKit.text(self, "Enter: avançar", Vector2(0, 676), 15, Color(0.7, 0.68, 0.64, a * (0.5 + 0.5 * sin(tt * 4.0))), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label())


func _subtitle() -> void:
	var l: Dictionary = run.current_line()
	if run.phase == "beat" and run.cur_beat != "" and run.lt < 70 and run.li == 0:
		var b: Dictionary = run.beat(run.cur_beat)
		MenuKit.spaced(self, String(b["title"]), Vector2(0, 150), 32, Color(1, 0.9, 0.65), 6.0, Fonts.title(800), 1280.0)
		MenuKit.text(self, String(b.get("note", "")).replace("[C] ", ""), Vector2(200, 190), 17, Color(0.82, 0.8, 0.76), 880, HORIZONTAL_ALIGNMENT_CENTER, Fonts.label())
	if l.is_empty():
		return
	var who := String(l["who"])
	var col := _speaker_col(who)
	var a := clampf(float(run.lt) / 8.0, 0.0, 1.0)
	var r := Rect2(190, 546, 900, 100)
	draw_rect(r, Color(0.03, 0.02, 0.05, 0.82 * a))
	draw_rect(Rect2(r.position.x, r.position.y, 5, r.size.y), col)
	MenuKit.text(self, who.to_upper(), Vector2(210, 574), 20, col, -1, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
	MenuKit.para(self, String(l["text"]), Vector2(210, 604), 860, 22, Color(0.97, 0.95, 0.9, a), 28.0, Fonts.label())
	MenuKit.text(self, "Enter ▸", Vector2(960, 640), 14, Color(0.7, 0.68, 0.64, 0.6), 110, HORIZONTAL_ALIGNMENT_RIGHT, Fonts.label())


func _objectives() -> void:
	var o: Dictionary = run.objectives_for(run.me())
	var x := 18.0
	var y := 150.0
	var lines: Array = []
	for m in o["marcos"]:
		lines.append(m)
	for f in o["feitos"]:
		lines.append(f)
	var h := 44.0 + lines.size() * 24.0 + 18.0
	draw_rect(Rect2(x, y, 300, h), Color(0.03, 0.02, 0.05, 0.62))
	draw_rect(Rect2(x, y, 300, h), Color(0.86, 0.7, 0.36, 0.5), false, 1.0)
	MenuKit.text(self, "OBJETIVOS HISTÓRICOS" if not run.alt else "REALIDADE ALTERNATIVA", Vector2(x + 12, y + 24), 15, GOLD, -1, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
	var yy := y + 50.0
	var nm: int = o["marcos"].size()
	for i in lines.size():
		var s: Dictionary = lines[i]
		var col := Color(0.5, 1.0, 0.6) if s["done"] else (Color(1, 0.45, 0.4) if s.get("failed", false) else Color(0.85, 0.83, 0.8))
		var mark := "✓" if s["done"] else ("✗" if s.get("failed", false) else ("◆" if i < nm else "◇"))
		MenuKit.text(self, mark, Vector2(x + 12, yy), 15, col, -1, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
		var txt := String(s["text"])
		if String(s["progress"]) != "" and String(s["progress"]) != "ok":
			txt += "  (%s)" % s["progress"]
		MenuKit.text_fit(self, txt, Vector2(x + 32, yy), 15, col, 262, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(), 11)
		yy += 24.0


func _ending() -> void:
	var k := MenuKit.ease_out(clampf(end_t * 1.4, 0.0, 1.0))
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.01, 0.03, 0.78 * k))
	var c: Dictionary = run.ending_card()
	MenuKit.spaced(self, "ECOS DE VERDEN · " + String(run.echo["title"]).to_upper(), Vector2(0, 92), 16, Color(0.86, 0.7, 0.36, k), 5.0, Fonts.title(600), 1280.0)
	MenuKit.text(self, String(c.get("title", "")), Vector2(0, 160), 52, Color(1, 0.95, 0.85, k), 1280, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(800))
	var y := MenuKit.para(self, String(c.get("text", "")), Vector2(240, 214), 800, 21, Color(0.93, 0.91, 0.87, k), 30.0, Fonts.label())
	if c.has("winner") and String(c["winner"]) != "":
		MenuKit.text(self, "Vencedor nesta realidade: " + String(c["winner"]).capitalize(), Vector2(240, y + 24), 18, Color(1, 0.9, 0.6, k), 800, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label(true))
		y += 28.0
	_tag_chip("", Vector2(240, y + 4), String(c.get("tag", "C")), k)
	y += 40.0
	if c.has("note"):
		y = MenuKit.para(self, String(c["note"]), Vector2(240, y), 800, 18, Color(0.75, 0.85, 1.0, k), 26.0, Fonts.label()) + 8.0
	# objetivos finais
	var o: Dictionary = run.objectives_for(run.me())
	MenuKit.text(self, "OBJETIVOS", Vector2(240, y + 14), 16, GOLD, -1, HORIZONTAL_ALIGNMENT_LEFT, Fonts.title(800))
	y += 40.0
	for g in ["marcos", "feitos"]:
		for s in o[g]:
			var col := Color(0.5, 1.0, 0.6, k) if s["done"] else Color(0.7, 0.68, 0.66, k)
			MenuKit.text(self, ("✓ " if s["done"] else "· ") + String(s["text"]), Vector2(250, y), 17, col, 780, HORIZONTAL_ALIGNMENT_LEFT, Fonts.label())
			y += 24.0
	var items: Array = scene.result_items()
	for i in items.size():
		var sel: bool = i == int(scene.result.get("idx", 0))
		var r := Rect2(440, 560 + i * 50, 400, 42)
		draw_rect(r, Color(0.10, 0.07, 0.14, 0.92 * k) if sel else Color(0.05, 0.04, 0.08, 0.7 * k))
		draw_rect(r, GOLD if sel else Color(0.4, 0.33, 0.22, 0.7), false, 2.0 if sel else 1.0)
		MenuKit.text(self, String(items[i]), Vector2(440, 560 + i * 50 + 29), 21, Color(1, 0.95, 0.8) if sel else Color(0.75, 0.72, 0.7), 400, HORIZONTAL_ALIGNMENT_CENTER, Fonts.title(600))
