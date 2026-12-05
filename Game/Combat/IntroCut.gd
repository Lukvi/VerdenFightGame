extends RefCounted
const CharIdentity = preload("res://Game/Core/CharIdentity.gd")
## Diretor de cutscene de introdução (Game/Data/IntroCut.json): lista de planos por confronto.
## Só calcula: quem está em cena, qual clipe, onde fica a câmera. A FightScene3D aplica o resultado.
const FILE := "res://Game/Data/IntroCut.json"
static var _d := {}

static func data() -> Dictionary:
	if _d.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if j is Dictionary:
			_d = j.get("pairs", {})
	return _d

## Planos do confronto (ordem dos lutadores não importa). Confronto sem roteiro próprio em IntroCut.json
## recebe o roteiro padrão (default_shots); [] só se algum lutador for desconhecido.
static func shots(a: String, b: String) -> Array:
	var d := data()
	var k := "%s|%s" % [a, b]
	if not d.has(k):
		k = "%s|%s" % [b, a]
	if d.has(k):
		return (d[k] as Dictionary).get("shots", [])
	return default_shots(a, b)

## Cor de destaque por lutador (mesma paleta de MenuKit.accent / ultimates) e altura do olho acima do osso da cabeça.
const ACCENT := {
	"trinity": Color(1.0, 0.82, 0.45), "dan": Color(1.0, 0.58, 0.22), "marie": Color(1.0, 0.25, 0.35), "lena": Color(0.78, 0.6, 1.0),
	"hethepheres": Color(0.6, 0.78, 1.0), "caesar": Color(1.0, 0.78, 0.30), "razor": Color(0.62, 0.42, 1.0), "penelope": Color(1.0, 0.55, 0.80),
}
const EYE_UP := {"trinity": 0.15, "dan": 0.05, "marie": 0.08, "lena": 0.04, "hethepheres": 0.10, "caesar": -0.03, "razor": 0.05, "penelope": -0.04}
## Efeitos de corpo nos closes, derivados do que o livro mostra ([C] em GDD/References/Powers-Reference.md; a forma visual é [A]):
## "sp" = faíscas/partículas (cor, quantidade, velocidade, gravidade); "fog" = névoa/vapor (cor rgba, quantidade, tamanho, subida), "fy" = altura da névoa em relação à cabeça.
const FX := {
	"trinity": {"sp": [[0.62, 0.86, 1.0], 44, [0.10, 0.40], 0.10]},                                   # controle de água: gotas claras subindo
	"dan": {"sp": [[1.0, 0.7, 0.35], 10, [0.2, 0.6], -0.1], "fog": [[0.95, 0.96, 1.0, 0.26], 14, [0.10, 0.22], 0.25], "fy": -0.75},   # vapor dos cilindros da cintura
	"marie": {"sp": [[1.0, 0.25, 0.30], 26, [0.1, 0.35], 0.08], "fog": [[0.78, 0.05, 0.14, 0.50], 16, [0.12, 0.26], 0.12], "fy": -0.30},   # névoa carmesim
	"lena": {"sp": [[0.82, 0.62, 1.0], 36, [0.12, 0.45], 0.12], "fog": [[0.92, 0.9, 1.0, 0.24], 10, [0.10, 0.2], 0.20], "fy": -0.35},   # luz roxa/dourada e fumaça esbranquiçada do chi
	"hethepheres": {"sp": [[1.0, 0.82, 0.38], 48, [0.3, 0.9], 0.0]},                                 # runa da espada: faíscas douradas vibrando
	"caesar": {"sp": [[1.0, 0.82, 0.32], 40, [0.08, 0.3], -0.12]},                                     # luz dourada / penas caindo devagar
	"razor": {"sp": [[0.45, 0.2, 0.6], 18, [0.1, 0.3], 0.05], "fog": [[0.04, 0.02, 0.07, 0.65], 18, [0.14, 0.30], 0.10], "fy": -0.30},   # aura negra
	"penelope": {"sp": [[1.0, 0.7, 0.9], 34, [0.1, 0.4], 0.12], "fog": [[1.0, 0.92, 0.96, 0.13], 12, [0.10, 0.22], 0.15], "fy": -0.35},   # aura rosada, névoa branca
}

static func fx(who: String) -> Dictionary:
	return FX.get(who, CharIdentity.intro_fx(who))


static func accent_of(who: String) -> Color:
	return CharIdentity.accent(who, ACCENT.get(who, Color(1, 0.85, 0.5)))


static func has_accent(who: String) -> bool:
	return ACCENT.has(who) or CharIdentity.has(who)

static var _lines := {}

static func _line(a: String, b: String) -> String:
	if _lines.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://Game/Data/IntroLines.json"))
		_lines = (j as Dictionary).get("vs", {}) if j is Dictionary else {"_": {}}
	return String((_lines.get(a, {}) as Dictionary).get(b, ""))

static func _col(c: Color) -> Array:
	return [c.r, c.g, c.b]

## Roteiro padrão: rosto de A (fala A→B) → rosto de B (fala B→A) → plano duplo. Cores vêm do destaque de cada lutador;
## as falas são as de IntroLines.json (já existentes, [A]). Nada novo é inventado aqui.
static func default_shots(a: String, b: String) -> Array:
	if not has_accent(a) or not has_accent(b):
		return []
	var out: Array = []
	var side := 0
	for pair in [[a, b], [b, a]]:
		var who: String = pair[0]
		var other: String = pair[1]
		var ac: Color = accent_of(who)
		var sgn := 1.0 if side == 0 else -1.0
		out.append({"cam": "face", "who": who, "dur": 125, "up": CharIdentity.eye_up(who, float(EYE_UP.get(who, 0.1))), "ang": 44 if side == 0 else 38, "low": 0.16,
			"dist": [1.15, 0.85], "fov": [26, 20], "roll": 2.0 * sgn, "dark": 0.62,
			"beats": [["idle", 0.2], ["intro_0" if side == 0 else "intro_2", 0.6], ["intro_1" if side == 0 else "intro_0", 1.0]],
			"speaker": who.to_upper(), "line": _line(who, other),
			"key": _col(Color(1.0, 0.9, 0.8).lerp(ac, 0.35)), "rim": _col(ac), "ember": _col(ac.lightened(0.25)), "fx": who})
		side += 1
	var ca: Color = accent_of(a)
	var cb: Color = accent_of(b)
	out.append({"cam": "two", "dur": 95, "dark": 0.3, "fov": [40, 34], "roll": [3.0, 0.0], "flash_end": 0.7,
		"beats": {a: [["intro_2", 0.5], ["idle", 1.0]], b: [["intro_1", 0.5], ["idle", 1.0]]},
		"speaker": "", "line": "", "key": [1.0, 0.9, 0.8], "rim": _col(ca.lerp(cb, 0.5)), "ember": _col(ca.lerp(cb, 0.5).lightened(0.2))})
	return out

static func total(sh: Array) -> int:
	var n := 0
	for s in sh:
		n += int(s["dur"])
	return n

## {"shot": plano, "i": índice, "t": 0..1 dentro do plano} para o quadro `e` (a partir do fim do plano geral).
static func at(sh: Array, e: int) -> Dictionary:
	var acc := 0
	for i in sh.size():
		var d := int(sh[i]["dur"])
		if e < acc + d:
			return {"shot": sh[i], "i": i, "t": float(e - acc) / float(d)}
		acc += d
	return {}

static func _pick(beats: Array, t: float) -> String:
	for b in beats:
		if t <= float(b[1]):
			return String(b[0])
	return String((beats[beats.size() - 1] as Array)[0]) if not beats.is_empty() else ""

## Clipe do lutador `cid` no plano na fração t; "" = deixa a guarda normal.
static func clip(shot: Dictionary, cid: String, t: float) -> String:
	var b = shot.get("beats", [])
	if b is Dictionary:
		return _pick(b.get(cid, []), t)
	if String(shot.get("who", "")) == cid:
		return _pick(b, t)
	return ""

static func _ss(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

static func _rng(v, k: float) -> float:
	return lerpf(float(v[0]), float(v[1]), k) if v is Array else float(v)

## Câmera do plano. head = cabeça do falante (mundo), facing = lado para onde ele olha, mid = centro entre os dois.
static func camera(shot: Dictionary, t: float, head: Vector3, facing: int, mid: Vector3) -> Dictionary:
	var k := _ss(t)
	if String(shot["cam"]) == "face":
		var a := deg_to_rad(float(shot.get("ang", 45.0)))
		var d := _rng(shot.get("dist", 1.4), k)
		var f := float(facing)
		var tgt := head + Vector3(0, float(shot.get("up", 0.02)), 0)   # "up": do osso Head até a linha dos olhos
		var pos := tgt + Vector3(cos(a) * d * f, -float(shot.get("low", 0.0)) * (1.0 - k * 0.5), sin(a) * d)
		# respiração de câmera de mão: quase imperceptível, só tira a rigidez
		pos += Vector3(sin(t * 7.0) * 0.006, cos(t * 5.0) * 0.005, 0)
		var look := tgt + Vector3(-f * 0.03, 0.0, 0.0)
		return {"pos": pos, "look": look, "fov": _rng(shot.get("fov", 20.0), k), "roll": float(shot.get("roll", 0.0)) * (1.0 - k)}
	# plano aberto dos dois, baixo, avançando
	return {"pos": Vector3(mid.x, lerpf(0.6, 1.0, k), lerpf(7.8, 6.6, k)), "look": Vector3(mid.x, 1.25, 0.0),
		"fov": _rng(shot.get("fov", 38.0), k), "roll": _rng(shot.get("roll", 0.0), k)}

static func color(shot: Dictionary, key: String, fallback: Color) -> Color:
	var v = shot.get(key, null)
	return Color(float(v[0]), float(v[1]), float(v[2])) if v is Array and v.size() >= 3 else fallback


## Close de vitória: rosto do vencedor em contra-plongée leve, fundo escuro, contorno na cor de destaque.
static func victory_shot(who: String) -> Dictionary:
	var ac: Color = accent_of(who)
	return {"cam": "face", "who": who, "dur": 140, "up": CharIdentity.eye_up(who, float(EYE_UP.get(who, 0.1))), "ang": 28, "low": 0.28,
		"dist": [1.45, 1.05], "fov": [28, 23], "roll": 0.0, "dark": 0.6, "beats": [],
		"key": _col(Color(1.0, 0.9, 0.8).lerp(ac, 0.3)), "rim": _col(ac), "ember": _col(ac.lightened(0.25)), "fx": who}
