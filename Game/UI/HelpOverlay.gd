extends Control
const UiFit = preload("res://Game/UI/UiFit.gd")
## Ícones de ajuda ao lado da tela: cada um liga/desliga um painel que ensina um assunto (controles, especiais,
## ultimate, CPU). Clique no ícone ou use F5-F8 (H fecha tudo). Os textos vêm dos dados dos personagens (JSON), então
## valem para qualquer lutador. Não altera a simulação.
const InputSetup = preload("res://Game/Core/InputSetup.gd")

const Fonts = preload("res://Game/UI/Fonts.gd")
const Energy = preload("res://Game/Core/Energy.gd")
const GOLD := Color(0.78, 0.62, 0.3)
const DARK := Color(0.05, 0.04, 0.08, 0.90)
const TOPICS := [
	{"id": "basic", "icon": "?", "title": "CONTROLES BÁSICOS", "key": KEY_F5},
	{"id": "special", "icon": "★", "title": "ESPECIAIS", "key": KEY_F6},
	{"id": "ult", "icon": "ULT", "title": "ULTIMATE", "key": KEY_F7},
	{"id": "cpu", "icon": "CPU", "title": "IA / MODOS", "key": KEY_F8},
]
const LABELS := {
	"sp_vindheed": "Vindheed, Corte da Ventania (crescente de vento)", "sp_lunge": "Estocada longa",
	"sp_aura_read": "Leitura de Aura (parry; se aparar, contra-ataca)", "sp_blade_zone": "Lâminas de água do chão",
	"sp_water_air": "Jato de água (no ar)", "ult_t3": "Luz que Rompe a Escuridão",
	"sp_darts": "Dardos do punho", "sp_wing_dash": "Investida de asas", "sp_hold": "Segurar a energia (absorve projétil)",
	"sp_steam": "Explosão de vapor", "sp_dive": "Mergulho (no ar)", "ult_d1": "Asas de Mubarak", "ult_t1": "Veredito da Clarividência", "ult_t2": "Maré de Lumina", "ult_d2": "Arsenal do Príncipe", "ult_d3": "Inabalável (contra-ataque)",
}
const SHORT := {"ult_t3": "Luz", "ult_t1": "Veredito", "ult_t2": "Maré", "ult_d1": "Asas de Mubarak", "ult_d2": "Arsenal", "ult_d3": "Inabalável"}
const RES_NAMES := {"meter": "medidor", "water": "água", "vapor": "vapor", "darts": "dardos", "nevoa": "névoa", "chi": "chi", "runa": "runa", "fulgor": "fulgor"}

var sim
var on := {}
var _rects := {}


func _ready() -> void:
	UiFit.attach(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for t in TOPICS:
		on[t["id"]] = false


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var p := get_local_mouse_position()
		for id in _rects:
			if (_rects[id] as Rect2).has_point(p):
				toggle(id)
				get_viewport().set_input_as_handled()
				return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_H:
			for k in on:
				on[k] = false
		for t in TOPICS:
			if ev.keycode == t["key"]:
				toggle(t["id"])


func toggle(id: String) -> void:
	on[id] = not on[id]


func _process(_d: float) -> void:
	queue_redraw()


static func key_name(action: String) -> String:
	if not InputSetup.MAP.has(action):
		return "?"
	return InputSetup.key_label(InputSetup.get_key(action))   # tecla ATUAL (respeita o remapeamento)


static func cost_text(mv: Dictionary) -> String:
	var parts: Array = []
	var c: Dictionary = mv.get("cost", {})
	for k in c:
		parts.append("%d %s" % [int(c[k]), RES_NAMES.get(k, k)])
	return ", ".join(parts) if not parts.is_empty() else "sem custo"


func _draw() -> void:
	_rects.clear()
	var fl_ := Fonts.label(true)
	var x := 10.0
	var y := 330.0
	var any_on := false
	for t in TOPICS:
		if on[t["id"]]:
			any_on = true
	for t in TOPICS:
		var r := Rect2(x, y, 34, 34)
		_rects[t["id"]] = r
		var active: bool = on[t["id"]]
		var a := 0.95 if active else (0.55 if any_on else 0.32)
		draw_circle(r.get_center(), 17.0, Color(0.78, 0.62, 0.3, a) if active else Color(0.06, 0.05, 0.09, a))
		draw_arc(r.get_center(), 17.0, 0.0, TAU, 28, Color(GOLD, a), 1.8)
		var col := Color(0.08, 0.06, 0.1) if active else Color(0.95, 0.9, 0.75, minf(1.0, a + 0.3))
		var ic: String = String(t["icon"])
		draw_string(fl_, Vector2(x, y + 23.0), ic, HORIZONTAL_ALIGNMENT_CENTER, 34.0, 18 if ic.length() == 1 else 13, col)
		y += 42.0
	if sim == null:
		return
	for t in TOPICS:
		if on[t["id"]]:
			_panel(t, fl_)
			break


func _lines_for(id: String) -> Array:
	var L: Array = []
	match id:
		"basic":
			for p in ["p1", "p2"]:
				var nm: String = sim.f[0 if p == "p1" else 1].data["name"]
				L.append({"h": "%s (%s)" % [nm, p.to_upper()]})
				L.append({"t": "Mover: %s / %s   Pular: %s   Agachar: %s" % [key_name(p + "_left"), key_name(p + "_right"), key_name(p + "_up"), key_name(p + "_down")]})
				L.append({"t": "Leve %s · Médio %s · Pesado %s · Agarrão %s" % [key_name(p + "_light"), key_name(p + "_medium"), key_name(p + "_heavy"), key_name(p + "_grab")]})
				L.append({"t": "Especial %s · Ultimate %s · Recarregar %s (segure)" % [key_name(p + "_special"), key_name(p + "_ult"), key_name(p + "_charge")]})
			L.append({"t": "Dash: toque duas vezes para a frente/trás. Bloquear: segure para trás (agachado bloqueia golpes baixos)."})
			L.append({"h": "DEFESA AVANÇADA E REFORÇOS"})
			L.append({"t": "Escape de agarrão: aperte AGARRAR um instante antes de ser agarrado (até 10 quadros antes do contato)."})
			L.append({"t": "Quebra-combo (50 de medidor, 1 por combo): em combo de 2+ golpes, segure PARA A FRENTE e aperte PESADO."})
			L.append({"t": "Levantar: segure para trás para rolar; aperte PESADO (25 de medidor) para o golpe de despertar, invulnerável até ficar ativo."})
			L.append({"t": "Especial reforçado (25 de medidor): aperte ESPECIAL + MÉDIO juntos. +30% de dano e mais vantagem."})
			if sim.has_partner(0) or sim.has_partner(1):
				L.append({"t": "Duplas: o parceiro espera fora de campo com vida própria. Aperte %s (P1) / %s (P2) para trocar (espera de 2 s). A energia é compartilhada. Segurando ↓ junto com o botão de trocar (%s / %s), o parceiro só ASSISTE: entra em salto, faz um golpe e o titular volta (custa 25 de energia). Se o lutador cai, o parceiro entra sozinho; a luta só acaba quando a dupla inteira cai." % [key_name("p1_tag"), key_name("p2_tag"), key_name("p1_tag"), key_name("p2_tag")]})
			L.append({"t": "Recarregar energia: SEGURE o botão parado no chão. A energia sobe (cerca de 3 s do vazio ao cheio), mas você fica exposto: leva +25% de dano e qualquer golpe interrompe."})
			L.append({"t": "Treino: F9 abre as ferramentas (vida, medidor, posições, CPU, ultimates)."})
		"special":
			for i in 2:
				var fl = sim.f[i]
				var p := "p1" if i == 0 else "p2"
				L.append({"h": "%s: especial = %s" % [fl.data["name"], key_name(p + "_special")]})
				var sp: Dictionary = fl.data.get("specials", {})
				var names := {"neutral": "parado", "fwd": "para frente +", "back": "para trás +", "down": "agachado (baixo) +", "air": "no ar"}
				for k in ["neutral", "fwd", "back", "down", "air"]:
					if sp.has(k):
						var mvn: String = sp[k]
						var mv: Dictionary = fl.moves.get(mvn, {})
						L.append({"t": "%s %s → %s  [%s]" % [names[k], key_name(p + "_special"), LABELS.get(mvn, mvn), cost_text(mv)]})
				for ex in fl.data.get("help_extra", []):   # mecânicas próprias do personagem, escritas nos dados
					L.append({"t": String(ex).replace("{S}", key_name(p + "_special")).replace("{G}", key_name(p + "_grab")).replace("{B}", key_name(p + "_left" if fl.facing > 0 else p + "_right"))})
		"ult":
			L.append({"h": "COMO USAR A ULTIMATE"})
			L.append({"t": "1) Encha a barra de energia de baixo (golpes certos, bloqueios, dano sofrido ou o botão de recarga). Tem que estar em 100%."})
			L.append({"t": "2) Aperte o botão de ULTIMATE (sem direcional): o jogo sorteia uma das 3 ultimates do personagem."})
			L.append({"t": "3) As 3 têm a mesma chance e a mesma ultimate não sai duas vezes seguidas. A CPU usa o mesmo sorteio."})
			L.append({"t": "4) Durante a cinemática ninguém controla. O nome da ultimate aparece na tela."})
			for i in 2:
				var fl = sim.f[i]
				var p := "p1" if i == 0 else "p2"
				var en := Energy.label(String(fl.data.get("id", "")))
				var state := "%s PRONTA! aperte %s" % [en, key_name(p + "_ult")] if fl.meter >= 100.0 else "%s %d%% (faltam %d%%)" % [en, int(fl.meter), 100 - int(fl.meter)]
				L.append({"h": "%s" % fl.data["name"]})
				for un in fl.ult_pool():
					L.append({"t": "• " + String(LABELS.get(un, un))})
				L.append({"t": state, "ok": fl.meter >= 100.0})
		"cpu":
			L.append({"h": "IA / MODOS"})
			L.append({"t": "CPU: escolha no menu. Ferramentas de teste só existem no modo Treino (F9)."})
			L.append({"t": "“Assistir CPU x CPU” está no menu principal."})
			L.append({"t": "Os selos “CPU …” aparecem embaixo dos nomes na barra de vida."})
	return L


func _panel(t: Dictionary, font: Font) -> void:
	var lines := _lines_for(t["id"])
	var w := 680.0
	var h := 40.0
	for l in lines:
		h += 26.0 if l.has("h") else 20.0
	var r := Rect2(56.0, 296.0, w + 10.0, h + 6.0)
	draw_rect(r, DARK)
	draw_rect(r, GOLD, false, 2.0)
	draw_string(Fonts.title(800), Vector2(78.0, 320.0), t["title"], HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, 18, GOLD)
	var yy := 342.0
	for l in lines:
		if l.has("h"):
			yy += 6.0
			draw_string(Fonts.title(700), Vector2(78.0, yy), l["h"], HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, 15, Color(0.98, 0.9, 0.6))
			yy += 20.0
		else:
			var c := Color(0.55, 1.0, 0.6) if l.get("ok", false) else Color(0.92, 0.92, 0.96)
			draw_string(Fonts.label(), Vector2(78.0, yy), l["t"], HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, 16, c)
			yy += 20.0
