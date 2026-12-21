extends RefCounted
## IA de luta genérica (serve a QUALQUER personagem com JSON no formato dos kits; não há lógica por personagem).
## Lê só o estado da simulação e devolve um dicionário de entrada igual ao do teclado.
## Determinística: depende apenas do estado e da semente (RandomNumberGenerator próprio) => testável e reprodutível.
## Níveis: 0 fácil, 1 normal, 2 difícil (muda reação, bloqueio, uso de especiais e punição).
const FighterLogic = preload("res://Game/Combat/FighterLogic.gd")
const S = FighterLogic.S

const LEVEL_NAMES := ["FÁCIL", "NORMAL", "DIFÍCIL"]
## [atraso de reação (quadros), prob. de bloquear, prob. de punir, agressividade, prob. de especial]
const LEVELS := [
	{"react": 22, "block": 0.35, "punish": 0.25, "aggr": 0.45, "special": 0.20, "think": 26},
	{"react": 12, "block": 0.65, "punish": 0.55, "aggr": 0.65, "special": 0.35, "think": 16},
	{"react": 5, "block": 0.88, "punish": 0.85, "aggr": 0.80, "special": 0.50, "think": 9},
]

var idx := 0
var level := 1
var rng := RandomNumberGenerator.new()
var _react_at := -1   # quadro em que tentará reagir a uma janela de ultimate (-1 = não reage)
var _think := 0
var _plan := "approach"
var _plan_left := 0
var _threat_frames := 0
var _charging := false   ## IA recarregando energia
var _spec_hold := 0
var _out := {}
var _next_btn := ""
var _down_next := false
var _tech_at := -1
var _fwd_next := 0


func _init(player_index: int, lvl := 1, seed_value := 12345) -> void:
	idx = player_index
	level = clampi(lvl, 0, 2)
	rng.seed = seed_value + player_index * 977


func _cfg() -> Dictionary:
	return LEVELS[level]


## Alcance efetivo (distância entre centros) de um golpe.
static func reach(mv: Dictionary) -> float:
	return float(mv.get("range", 1.0)) + FighterLogic.HALF_W


static func _can(fl, name: String) -> bool:
	return name != "" and fl.moves.has(name) and fl.can_pay(fl.moves[name])


## Classifica especiais do kit pelo que o JSON declara (sem nomes de personagem).
static func special_roles(fl) -> Dictionary:
	var roles := {}
	var sp: Dictionary = fl.data.get("specials", {})
	for key in sp:
		var name: String = sp[key]
		if not fl.moves.has(name):
			continue
		var mv: Dictionary = fl.moves[name]
		var role := "strike"
		if mv.has("spawn"):
			var s0: Dictionary = mv["spawn"][0]
			role = "zone" if absf(float(s0.get("vx", 0.0))) < 0.05 else "ranged"
		elif mv.has("parry") or mv.has("absorb"):
			role = "defense"
		elif mv.has("adv") and float(mv["adv"].get("vx", 0.0)) <= -0.1:
			role = "evade"   # recuo/teletransporte para trás (Passo Rúnico)
		elif mv.has("adv") and float(mv["adv"].get("vx", 0.0)) >= 0.1 and float(mv.get("range", 0.0)) < 2.3:
			role = "rush"
		elif bool(mv.get("air_move", false)):
			role = "air"
		roles[key] = {"name": name, "role": role}
	return roles


func decide(sim) -> Dictionary:
	return _extras(sim, _decide_core(sim))


## Defesa avançada e reforço (escape de agarrão, quebra-combo, golpe de despertar, especial reforçado), por nível.
func _extras(sim, out: Dictionary) -> Dictionary:
	var me = sim.f[idx]
	var op = sim.f[1 - idx]
	if sim.cine != null or sim.winner != -1 or me.state == S.CINE or me.state == S.KO:
		return out
	var lv := clampi(level, 0, 2)
	if me.state == S.HITSTUN and me.combo_hits >= FighterLogic.BREAKER_MIN_HITS and not me.breaker_used \
			and me.meter >= FighterLogic.BREAKER_COST and rng.randf() < [0.0, 0.05, 0.1][lv]:
		out["x"] = me.facing
		out["heavy"] = true
		return out
	if me.state == S.GETUP and me.meter >= FighterLogic.WAKE_COST and lv >= 1 and rng.randf() < [0.0, 0.08, 0.15][lv]:
		out["heavy"] = true
		return out
	if op.state == S.ATTACK and not op.move.is_empty() and str(op.move.get("height", "")) == "grab" and absf(op.x - me.x) < 1.8 and me.y <= 0.0:
		if op.move_frame == 1:
			_tech_at = maxi(2, int(op.move["startup"]) - 3) if rng.randf() < [0.1, 0.35, 0.6][lv] else -1
		if _tech_at > 0 and op.move_frame == _tech_at:
			out["grab"] = true
	# Duplas: troca de parceiro quando a vida está baixa e o parceiro está saudável (ou quando apanha muito no combo)
	if lv >= 1 and sim.can_tag(idx):
		var hp_r: float = float(me.hp) / float(me.max_hp)
		var bp_r: float = float(sim.bench[idx].hp) / float(sim.bench[idx].max_hp)
		if hp_r < [0.0, 0.22, 0.32][lv] and bp_r > hp_r + 0.3 and rng.randf() < 0.08:
			out = {"tag": true}
			return out
	# Duplas: chama a assistência com energia sobrando, no meio da distância
	if lv >= 1 and sim.can_assist(idx) and me.meter >= 60.0 and absf(op.x - me.x) < 5.5 and absf(op.x - me.x) > 1.2 \
			and rng.randf() < [0.0, 0.004, 0.01][lv]:
		out = {"tag": true, "down": true}
		return out
	# Recarga de energia: de longe, ou com o rival caído; interrompe se o rival se aproxima ou ataca
	if lv >= 1:
		var dist := absf(op.x - me.x)
		var threat: bool = dist < 2.6 or op.state == S.ATTACK or not sim.projs.is_empty()
		if _charging:
			if me.meter >= 100.0 or threat or not me.is_actionable() or me.y > 0.0:
				_charging = false
			else:
				out = {"charge": true}
				return out
		elif me.meter < 70.0 and me.is_actionable() and me.y <= 0.0 and not threat \
				and (dist > 3.6 or op.state in [S.DOWN, S.GETUP]) and rng.randf() < [0.0, 0.015, 0.035][lv]:
			_charging = true
			out = {"charge": true}
			return out
	# Varhen: Purificação Arcana (limpa efeitos negativos) e Esquiva Espectral (bloqueio no instante exato)
	if lv >= 1 and me.moves.has("purge") and me.has_negative() and me.is_actionable() and me.meter >= 25.0 and rng.randf() < [0.0, 0.05, 0.12][lv]:
		out["special"] = true
		out["grab"] = true
		return out
	if _spec_hold > 0:
		_spec_hold -= 1
		out["x"] = -me.facing
		return out
	if lv >= 1 and me.data.has("spectral") and me.spectral_cd <= 0 and me.guard_broken <= 0 and me.y <= 0.0 and op.state == S.ATTACK \
			and not op.move.is_empty() and not op.move.get("no_hit", false) and float(op.move.get("damage", 0)) > 0.0 \
			and str(op.move.get("height", "")) != "grab" and absf(op.x - me.x) < reach(op.move) + 0.4:
		var left: int = int(op.move["startup"]) - op.move_frame
		if left == 4 and rng.randf() < [0.0, 0.35, 0.7][lv]:
			_spec_hold = 8
			out["x"] = -me.facing
			return out
	if out.get("special", false) and not out.get("ult", false) and me.meter >= FighterLogic.EX_COST and lv >= 1 and rng.randf() < 0.3:
		out["medium"] = true
	return out


func _decide_core(sim) -> Dictionary:
	var me = sim.f[idx]
	var op = sim.f[1 - idx]
	var out := {"x": 0, "up": false, "down": false}
	if sim.cine != null and String(sim.cine.get("choice_by", "")) == "def" and int(sim.cine["def"]) == idx:
		# ultimate com janela de reação do alvo (ex.: agarrar o Dan invisível): decide uma vez, por nível, e aperta um ataque a tempo
		var win: Array = sim.cine["choice_win"]
		var fr: int = int(sim.cine["frame"])
		if fr == int(win[0]) - 1:
			_react_at = rng.randi_range(int(win[0]) + 6, int(win[1]) - 4) if rng.randf() < [0.15, 0.45, 0.85][clampi(level, 0, 2)] else -1
		if _react_at >= 0 and fr == _react_at:
			out["light"] = true
		return out
	if sim.cine != null or me.state == S.CINE or me.state == S.KO or sim.winner != -1:
		return out
	var cfg := _cfg()
	var toward: int = 1 if op.x >= me.x else -1
	var dist: float = absf(op.x - me.x)

	# ------- Manto de Dores: o oponente absorve tudo e libera uma onda (raio 3.5) ao fim -> não atacar, manter distância
	if op.manto_left > 0:
		out["x"] = -toward if dist < 4.4 else 0
		return out
	# ------- eu estou com o manto: aproxima para a onda alcançar o alvo
	if me.manto_left > 0:
		out["x"] = toward if dist > 2.6 else 0
		if dist <= 2.6 and me.is_actionable() and rng.randf() < 0.05:
			out["light"] = true
		return out
	# ------- defesa: ameaças (golpe do oponente em andamento, projétil vindo)
	var threat := _threat(sim, me, op, dist)
	if threat != "":
		_threat_frames += 1
	else:
		_threat_frames = 0
	if threat != "" and _threat_frames >= int(cfg["react"]):
		if me.is_actionable() or me.state == S.BLOCK or me.state == S.CROUCH or me.state == S.WALK:
			if rng.randf() < float(cfg["block"]) or _threat_frames > int(cfg["react"]) + 6:
				out["x"] = -toward
				out["down"] = threat != "overhead"
				if threat == "overhead":
					out["down"] = false
				# defesa ativa do kit (parry/absorção), quando o JSON tiver
				if level >= 1 and _threat_frames == int(cfg["react"]) and rng.randf() < 0.4:
					var d := _defense_special(me)
					if d != "":
						out["special"] = true
						out["x"] = _dir_for_key(me, d, toward)
						out["down"] = d == "down"
						return out
				return out
	# ------- punir golpe que errou / está em recuperação
	if op.state == S.ATTACK and not op.move.is_empty():
		var tot: int = int(op.move["startup"]) + int(op.move["active"])
		if op.move_frame > tot and dist <= reach(me.moves["medium"] if me.moves.has("medium") else me.moves["light"]) + 0.3 and me.is_actionable():
			if rng.randf() < float(cfg["punish"]) * 0.08 + (0.9 if level == 2 else 0.0) * 0.1:
				return _attack_out(me, "medium" if me.moves.has("medium") else "light", toward)

	if not me.is_actionable():
		# dentro de golpe: tenta encadear (cancel) quando acertou
		if me.state == S.ATTACK and me.move_has_hit and rng.randf() < 0.18 * float(cfg["aggr"]):
			var nxt := _chain(me)
			if nxt != "":
				return _attack_out(me, nxt, toward)
		return out

	# ------- ultimate
	if me.meter >= 100.0 and level >= 1 and op.y < 0.3:
		# comando único: a CPU aperta o mesmo botão do humano; o sorteio acontece no FighterLogic.
		var pool: Array = me.ult_pool()
		var ready_ok := false
		var any_pay := false
		for un in pool:
			var mv: Dictionary = me.moves[un]
			if not me.can_pay(mv):
				continue
			any_pay = true
			if mv.has("counter_cine"):
				if op.state == S.ATTACK and dist <= 1.6:
					ready_ok = true
			elif dist <= reach(mv) - 0.1 and op.state in [S.HITSTUN, S.BLOCKSTUN, S.ATTACK, S.IDLE, S.WALK]:
				ready_ok = true
		if any_pay and ready_ok and rng.randf() < 0.25:
			out["ult"] = true
			return out

	_think -= 1
	if _think <= 0:
		_think = int(cfg["think"]) + rng.randi_range(0, 8)
		_choose_plan(me, op, dist)
	return _act(sim, me, op, toward, dist, out)


func _threat(sim, me, op, dist: float) -> String:
	if op.state == S.ATTACK and not op.move.is_empty() and not op.move.get("no_hit", false) and float(op.move.get("damage", 0)) > 0.0:
		var tot: int = int(op.move["startup"]) + int(op.move["active"])
		if op.move_frame <= tot and dist <= reach(op.move) + 0.6:
			return String(op.move.get("height", "mid"))
	for p in sim.projs:
		if int(p["owner"]) == idx:
			continue
		var dx: float = float(p["x"]) - me.x
		if absf(dx) < 2.8 and signf(float(p["vx"])) == -signf(dx):
			return String(p["move"].get("height", "mid"))
	return ""


func _defense_special(me) -> String:
	var roles := special_roles(me)
	for key in roles:
		if roles[key]["role"] == "defense" and _can(me, roles[key]["name"]):
			return String(key)
	return ""


func _dir_for_key(me, key: String, toward: int) -> int:
	if key == "fwd":
		return toward
	if key == "back":
		return -toward
	return 0


func _chain(me) -> String:
	var cancels: Array = me.move.get("cancels", [])
	if cancels.is_empty():
		return ""
	return String(cancels[rng.randi_range(0, cancels.size() - 1)])


func _choose_plan(me, op, dist: float) -> void:
	var cfg := _cfg()
	var normal_reach: float = reach(me.moves["medium"] if me.moves.has("medium") else me.moves["light"])
	if dist > 3.6:
		_plan = "approach" if rng.randf() < float(cfg["aggr"]) else "zone"
	elif dist > normal_reach + 0.4:
		var r := rng.randf()
		if r < float(cfg["special"]):
			_plan = "special_mid"
		elif r < 0.7:
			_plan = "approach"
		else:
			_plan = "wait"
	else:
		var r2 := rng.randf()
		if op.state == S.BLOCKSTUN and r2 < 0.5:
			_plan = "grab"
		elif r2 < float(cfg["aggr"]):
			_plan = "pressure"
		elif r2 < float(cfg["aggr"]) + 0.15:
			_plan = "retreat"
		else:
			_plan = "wait"


func _act(sim, me, op, toward: int, dist: float, out: Dictionary) -> Dictionary:
	var cfg := _cfg()
	var roles := special_roles(me)
	var normal_reach: float = reach(me.moves["medium"] if me.moves.has("medium") else me.moves["light"])
	match _plan:
		"approach":
			out["x"] = toward
			if dist > 3.0 and rng.randf() < 0.03 and level >= 1:
				out["dash"] = toward
		"zone":
			var k := _find_role(me, roles, "ranged")
			if k == "" or not _can(me, roles[k]["name"]) or rng.randf() < 0.5:
				k = _find_role(me, roles, "zone")
			if k != "" and _can(me, roles[k]["name"]) and rng.randf() < 0.12:
				return _special_out(k, toward)
			out["x"] = toward if dist > 4.5 else 0
		"special_mid":
			var k2 := _find_role(me, roles, "rush")
			if k2 == "" or not _can(me, roles[k2]["name"]):
				k2 = _find_role(me, roles, "ranged")
			if k2 != "" and _can(me, roles[k2]["name"]):
				_plan = "approach"
				return _special_out(k2, toward)
			_plan = "approach"
		"pressure":
			if dist <= normal_reach + 0.1:
				var r := rng.randf()
				if r < 0.15:
					if r < 0.04 and me.moves.has("sweep"):
						return _attack_out(me, "sweep", toward)
					if r < 0.09 and me.moves.has("fwd_h"):
						return _attack_out(me, "fwd_h", toward)
					return _attack_out(me, "heavy", toward)
				if r < 0.5 and me.moves.has("medium"):
					if r < 0.28 and me.moves.has("fwd_m"):
						return _attack_out(me, "fwd_m", toward)
					return _attack_out(me, "medium", toward)
				if r < 0.62 and me.moves.has("low"):
					var o := _attack_out(me, "low", toward)
					return o
				if r < 0.65 + float(cfg["special"]) * 0.25:
					var ks := _find_role(me, roles, "strike")
					if ks == "":
						ks = _find_role(me, roles, "rush")
					if ks != "" and _can(me, roles[ks]["name"]):
						return _special_out(ks, toward)
				return _attack_out(me, "light", toward)
			out["x"] = toward
		"grab":
			if dist <= reach(me.moves["grab"]):
				_plan = "wait"
				return _attack_out(me, "grab", toward)
			out["x"] = toward
		"retreat":
			var ke := _find_role(me, roles, "evade")
			if ke != "" and _can(me, roles[ke]["name"]) and dist < normal_reach + 0.6 and rng.randf() < 0.25:
				_plan = "wait"
				return _special_out(ke, toward)
			out["x"] = -toward
		"wait":
			out["x"] = 0
	return out


func _find_role(me, roles: Dictionary, role: String) -> String:
	var found: Array = []
	for key in roles:
		if roles[key]["role"] == role:
			found.append(String(key))
	if found.is_empty():
		return ""
	if found.size() == 1:
		return found[0]
	# vários especiais com o mesmo papel (ex.: Rubrum e Verdun do Varhen): sorteia entre os que dá para pagar
	var ok: Array = []
	for k in found:
		if _can(me, roles[k]["name"]):
			ok.append(k)
	return ok[rng.randi() % ok.size()] if not ok.is_empty() else found[0]


func _special_out(key: String, toward: int) -> Dictionary:
	var o := {"x": 0, "up": false, "down": false, "special": true}
	if key == "fwd":
		o["x"] = toward
	elif key == "back":
		o["x"] = -toward
	elif key == "down":
		o["down"] = true
	return o


func _attack_out(me, name: String, toward: int) -> Dictionary:
	var o := {"x": 0, "up": false, "down": false}
	match name:
		"light": o["light"] = true
		"medium": o["medium"] = true
		"heavy": o["heavy"] = true
		"grab": o["grab"] = true
		"low":
			o["light"] = true
			o["down"] = true
		"sweep":
			o["heavy"] = true
			o["down"] = true
		"fwd_h":
			o["heavy"] = true
			o["x"] = toward
		"fwd_m":
			o["medium"] = true
			o["x"] = toward
		"low_m":
			o["medium"] = true
			o["down"] = true
		_:
			o["light"] = true
	return o
