extends RefCounted
## Tutorial jogável: lições em sequência, cada uma validada pela própria simulação (eventos e estado do P1).
## Lógica pura, sem cena: o FightScene3D chama feed() a cada quadro simulado e usa dummy_input() para o P2.
const LESSONS := [
	{"id": "walk", "title": "MOVER", "text": "Segure {right} ou {left} para andar.", "goal": 3.0, "unit": "m"},
	{"id": "jump", "title": "PULAR", "text": "Aperte {up} para pular.", "goal": 1, "unit": "x"},
	{"id": "dash", "title": "DASH", "text": "Toque duas vezes {right} ou {left} para dar um dash.", "goal": 2, "unit": "x"},
	{"id": "block", "title": "BLOQUEAR", "text": "Segure {back} (para trás) enquanto o boneco ataca. Agachado ({down}) também bloqueia golpes baixos.", "goal": 3, "unit": "x"},
	{"id": "light", "title": "GOLPE LEVE", "text": "Aproxime-se e aperte {light}. É rápido e abre os combos.", "goal": 3, "unit": "hits", "move": "light"},
	{"id": "medium", "title": "GOLPE MÉDIO", "text": "Aperte {medium}: mais alcance e dano que o leve.", "goal": 2, "unit": "hits", "move": "medium"},
	{"id": "heavy", "title": "GOLPE PESADO", "text": "Aperte {heavy}: lento, mas muito forte.", "goal": 2, "unit": "hits", "move": "heavy"},
	{"id": "fwd", "title": "GOLPE DE AVANÇO", "text": "Segure {forward} e aperte {medium}: o golpe avança e acerta quem se defende agachado.", "goal": 1, "unit": "hits", "move": "fwd_m", "needs": "fwd_m"},
	{"id": "sweep", "title": "RASTEIRA", "text": "Segure {down} e aperte {heavy}: derruba o oponente.", "goal": 1, "unit": "hits", "move": "sweep", "needs": "sweep"},
	{"id": "air", "title": "GOLPE NO AR", "text": "Pule ({up}) e aperte {light}, {medium} ou {heavy} no ar. O pesado no ar mergulha. Máximo 2 golpes por pulo.", "goal": 1, "unit": "hits", "moves": ["air", "air_m", "air_h"]},
	{"id": "combo", "title": "COMBO", "text": "Encadeie 3 golpes seguidos sem o oponente se recuperar. Dica: leve, leve, médio.", "goal": 3, "unit": "hits"},
	{"id": "special", "title": "ESPECIAL", "text": "Aperte {special}. Alguns especiais mudam com a direção ({forward}, {back}, {down}).", "goal": 1, "unit": "x"},
	{"id": "ex", "title": "ESPECIAL REFORÇADO", "text": "Aperte {special} e {medium} juntos. Gasta 25 de medidor e dá +30% de dano e mais vantagem.", "goal": 1, "unit": "x"},
	{"id": "tech", "title": "ESCAPAR DE AGARRÃO", "text": "O boneco vai tentar te agarrar. Aperte {grab} um instante antes do contato para escapar.", "goal": 2, "unit": "x"},
	{"id": "breaker", "title": "QUEBRA-COMBO", "text": "Quando o boneco te acertar em combo, segure {forward} e aperte {heavy} (50 de medidor, uma vez por combo).", "goal": 1, "unit": "x"},
	{"id": "ult", "title": "ULTIMATE", "text": "O medidor está cheio. Aperte {ult} para soltar a ultimate.", "goal": 1, "unit": "x"},
]

var lessons: Array = []
var idx := 0
var progress := 0.0
var done_t := -1          ## contagem após concluir uma lição (mostra ✓ antes de avançar)
var finished := false
var _walk_prev := 0.0
var _last_hit_count := 0
var _t := 0


static func create(moves: Dictionary) -> RefCounted:
	var t = load("res://Game/Modes/Tutorial.gd").new()
	for l in LESSONS:
		if l.has("needs") and not moves.has(String(l["needs"])):
			continue
		t.lessons.append(l)
	return t


func lesson() -> Dictionary:
	return lessons[mini(idx, lessons.size() - 1)]


func fraction() -> float:
	return clampf(progress / float(lesson()["goal"]), 0.0, 1.0)


## Quadro simulado: atualiza o progresso da lição atual. sim = FightSim; events = sim.last_events.
func feed(sim, events: Array) -> void:
	if finished:
		return
	_t += 1
	if done_t >= 0:
		done_t += 1
		if done_t >= 70:
			done_t = -1
			idx += 1
			progress = 0.0
			_walk_prev = sim.f[0].x
			if idx >= lessons.size():
				finished = true
		return
	var l: Dictionary = lesson()
	var p = sim.f[0]
	match String(l["id"]):
		"walk":
			if p.is_grounded() and p.state == 1:   # S.WALK
				progress += absf(p.x - _walk_prev)
			_walk_prev = p.x
		"jump":
			if p.y > 0.4 and progress < 1.0:
				progress = 1.0
		"dash":
			if p.state == 9 and _last_state != 9:   # S.DASH (borda de subida)
				progress += 1.0
		"block":
			for ev in events:
				if String(ev["type"]) == "block" and int(ev["defender"]) == 0:
					progress += 1.0
		"combo":
			progress = maxf(progress, float(p.combo_hits))
		"special":
			for ev in events:
				if int(ev["attacker"]) != 0:
					continue
				var t := String(ev["type"])
				if t == "spawn" or (t == "hit" and (String(ev["move"]).begins_with("sp_") or String(ev["move"]).ends_with("_proj"))):
					progress += 1.0
		"ex":
			p.meter = maxf(p.meter, 60.0)
			if p.ex_just:
				progress += 1.0
		"tech":
			for ev in events:
				if String(ev["type"]) == "tech" and int(ev["attacker"]) == 0:
					progress += 1.0
		"breaker":
			p.meter = maxf(p.meter, 60.0)
			for ev in events:
				if String(ev["type"]) == "breaker" and int(ev["attacker"]) == 0:
					progress += 1.0
		"ult":
			p.meter = 100.0
			for ev in events:
				if String(ev["type"]) == "ult_start" and int(ev["attacker"]) == 0:
					progress += 1.0
		_:
			for ev in events:
				if String(ev["type"]) == "hit" and int(ev["attacker"]) == 0:
					var mv := String(ev["move"])
					if (l.has("move") and mv == String(l["move"])) or (l.has("moves") and mv in l["moves"]):
						progress += 1.0
	_last_state = p.state
	if progress >= float(l["goal"]) - 0.0001:
		progress = float(l["goal"])
		done_t = 0


var _last_state := 0


## Entrada do boneco (P2): parado; na lição "bloquear" se aproxima e ataca de tempos em tempos.
func dummy_input(sim) -> Dictionary:
	var d := {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false}
	if finished or idx >= lessons.size() or done_t >= 0:
		return d
	var id := String(lesson()["id"])
	if not id in ["block", "tech", "breaker"]:
		return d
	var dist: float = absf(sim.f[0].x - sim.f[1].x)
	var me = sim.f[1]
	if not me.is_actionable() and me.state != 4:   # só age livre ou em ataque (4 = ATTACK)
		return d
	match id:
		"block":
			if dist > 1.3:
				d["x"] = -1 if sim.f[1].x > sim.f[0].x else 1
			elif _t % 80 == 0:
				d["light"] = true
		"tech":
			if dist > 1.1:
				d["x"] = -1 if sim.f[1].x > sim.f[0].x else 1
			elif _t % 110 == 0:
				d["grab"] = true
		"breaker":
			if dist > 1.15:
				d["x"] = -1 if sim.f[1].x > sim.f[0].x else 1
			else:
				var c := _t % 150
				if c == 0:
					d["light"] = true
				elif c == 9:
					d["medium"] = true
				elif c == 22:
					d["heavy"] = true
	return d
