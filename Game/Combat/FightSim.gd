extends RefCounted
## Simulação de uma luta 1v1. Sem dependência de cena: testável em headless.
## Inclui projéteis/zonas dos Kits e o sistema de cinemáticas de ultimate (dano roteirizado e determinístico).

const FighterLogic = preload("res://Game/Combat/FighterLogic.gd")

const ROUND_FRAMES := 99 * 60
const PUSH_W := 0.7
const MAX_DIST := 7.0

var f: Array = []
var frame := 0
var frames_left := ROUND_FRAMES
var winner := -1          ## -1 em andamento, 0/1 vencedor, 2 empate
var last_events: Array = []  ## eventos do último tick: {type, attacker, defender, damage, move, pos}
var projs: Array = []
var _pid := 0
var cine = null           ## null ou {id, att, def, frame, total, hits, end}


## ---- Duplas (Tag): um lutador de cada lado em campo (f[i]); o parceiro espera no banco (bench[i]).
## Vida separada, energia (meter) compartilhada: ao trocar, o que entra herda o medidor de quem saiu.
const TAG_COOLDOWN := 120    ## quadros até poder trocar de novo
const TAG_KO_DELAY := 55     ## quadros do K.O. visível antes do parceiro entrar
const TAG_IN_INV := 30       ## invulnerabilidade curta de quem entra
var bench: Array = [null, null]
var tag_cd: Array = [0, 0]
var ko_wait: Array = [0, 0]
## Assistência: o parceiro entra, faz o golpe de Game/Data/Assists.json e o titular volta.
const ASSIST_PATH := "res://Game/Data/Assists.json"
const ASSIST_CD := 150
const ASSIST_MAX := 90     ## quadros máximos do parceiro em campo
static var _assist_cfg: Dictionary = {}
var assist_t: Array = [-1, -1]   ## >= 0 enquanto o parceiro da assistência está em campo


static func assist_cost() -> float:
	_load_assists()
	return float(_assist_cfg.get("cost", 25))


static func assist_move_for(id: String) -> String:
	_load_assists()
	return String((_assist_cfg.get("moves", {}) as Dictionary).get(id, ""))


static func _load_assists() -> void:
	if _assist_cfg.is_empty() and FileAccess.file_exists(ASSIST_PATH):
		var j = JSON.parse_string(FileAccess.get_file_as_string(ASSIST_PATH))
		if j is Dictionary:
			_assist_cfg = j


func _init(data_p1: Dictionary, data_p2: Dictionary) -> void:
	f = [FighterLogic.new(data_p1, -2.0, 1), FighterLogic.new(data_p2, 2.0, -1)]


## Define os parceiros (dicionário vazio = sem parceiro naquele lado).
func set_partners(d1: Dictionary, d2: Dictionary) -> void:
	for i in 2:
		var d: Dictionary = d1 if i == 0 else d2
		if d.is_empty():
			bench[i] = null
			continue
		var lg := FighterLogic.new(d, f[i].x, f[i].facing)
		lg.ult_seed = f[i].ult_seed + 50021
		bench[i] = lg


func has_partner(i: int) -> bool:
	return bench[i] != null


## Vida total do lado (em campo + banco), para decidir por tempo.
func team_hp(i: int) -> int:
	return maxi(0, f[i].hp) + (maxi(0, bench[i].hp) if bench[i] != null else 0)


func can_tag(i: int) -> bool:
	return bench[i] != null and bench[i].hp > 0 and tag_cd[i] <= 0 and f[i].hp > 0 and f[i].is_actionable() \
		and cine == null and winner == -1


## Troca quem está em campo. O que sai vai para o banco; o que entra herda posição, direção e energia.
func _swap(i: int, reason: String) -> void:
	var out = f[i]
	var inn = bench[i]
	inn.x = out.x
	inn.facing = out.facing
	inn.y = 0.0
	inn.vx = 0.0
	inn.vy = 0.0
	inn.meter = out.meter
	inn.charging = false
	inn.combo_hits = 0
	inn.stun_left = 0
	inn._set_state(FighterLogic.S.IDLE)
	inn.inv_left = TAG_IN_INV
	if out.hp > 0:
		out.vx = 0.0
		out.charging = false
		out.stun_left = 0
		out._set_state(FighterLogic.S.IDLE)
	f[i] = inn
	bench[i] = out
	tag_cd[i] = TAG_COOLDOWN
	ko_wait[i] = 0
	_ev("tag", i, 1 - i, 0, reason, inn.x, 0.0)


func can_assist(i: int) -> bool:
	return can_tag(i) and assist_t[i] < 0 and f[i].meter >= assist_cost() and assist_move_for(String(bench[i].data.get("id", ""))) != "" \
		and bench[i].moves.has(assist_move_for(String(bench[i].data.get("id", ""))))


func _assist(i: int) -> void:
	var mv := assist_move_for(String(bench[i].data.get("id", "")))
	_swap(i, "assist")
	f[i].meter = maxf(0.0, f[i].meter - assist_cost())
	f[i]._start_move(mv)
	assist_t[i] = 0


func _tag_step(inputs: Array) -> void:
	for i in 2:
		if tag_cd[i] > 0:
			tag_cd[i] -= 1
		if assist_t[i] >= 0:
			assist_t[i] += 1
			var p = f[i]
			var busy: bool = p.move_name != "" or p.state == FighterLogic.S.ATTACK
			var hurt: bool = p.state == FighterLogic.S.HITSTUN or p.hp <= 0 or p.state == FighterLogic.S.KO
			if hurt or cine != null:
				assist_t[i] = -1   # apanhou: fica em campo como uma troca normal
			elif (not busy and assist_t[i] > 4) or assist_t[i] > ASSIST_MAX:
				assist_t[i] = -1
				if bench[i] != null and bench[i].hp > 0 and cine == null:
					_swap(i, "assist_end")
					tag_cd[i] = ASSIST_CD
			continue
		if bench[i] == null or cine != null:
			continue
		if f[i].hp <= 0 and bench[i].hp > 0:
			ko_wait[i] += 1
			if ko_wait[i] >= TAG_KO_DELAY:
				_swap(i, "ko")
		elif bool(inputs[i].get("tag", false)) and bool(inputs[i].get("down", false)) and can_assist(i):
			_assist(i)
		elif bool(inputs[i].get("tag", false)) and can_tag(i):
			_swap(i, "manual")


var finisher_done := false


var arena_half: float = FighterLogic.STAGE_HALF   ## meia largura atual do palco
var arena_left := 0                                  ## quadros restantes do palco encolhido


func tick(inputs: Array) -> void:
	last_events = []
	if winner != -1 and cine == null:
		return
	frame += 1
	if cine != null:
		_tick_cine(inputs)
		return
	frames_left -= 1

	for i in 2:
		_update_facing(i)

	for i in 2:
		f[i].tick(inputs[i])
	_tag_step(inputs)

	_resolve_breakers()
	_spawn_projectiles()
	_tick_projectiles()
	_resolve_hits()
	_manto_release()
	_arena_step()
	_separate()
	_check_end()


## Quebra-combo: o defensor gasta medidor, sai do combo e empurra o atacante (que fica atordoado um instante).
func _resolve_breakers() -> void:
	for i in 2:
		var d = f[i]
		if not d.breaker_req:
			continue
		d.breaker_req = false
		if d.state != FighterLogic.S.HITSTUN or d.meter < FighterLogic.BREAKER_COST or d.breaker_used:
			continue
		var a = f[1 - i]
		d.meter -= FighterLogic.BREAKER_COST
		d.breaker_used = true
		d._end_combo()
		d.breaker_used = true
		d.kd = false
		d.vx = 0.0
		d.inv_left = 14
		d.knock_vx = -float(d.facing) * 0.1
		if d.y > 0.0:
			d.vy = 0.0
			d._set_state(FighterLogic.S.JUMP)
		else:
			d._set_state(FighterLogic.S.IDLE)
		if a.hp > 0 and a.state not in [FighterLogic.S.CINE, FighterLogic.S.KO]:
			a.force_stun(16, "broken")
			a.knock_vx = float(d.facing) * 0.1
		_ev("breaker", i, 1 - i, 0, "breaker", d.x, d.y + 1.2)


## Fim do Manto de Dores: a onda devolve o dano guardado (+base). Só pega quem estiver a até 3.5 de distância.
func _manto_release() -> void:
	for i in 2:
		var a = f[i]
		if not a.manto_pending or a.manto_left > 0:
			continue
		a.manto_pending = false
		var d = f[1 - i]
		var dmg: int = mini(60 + a.manto_store, 420)
		var hit: bool = absf(d.x - a.x) <= 3.5 and d.hp > 0 and d.state != FighterLogic.S.DOWN
		if hit:
			d.hp = maxi(0, d.hp - dmg)
			d._end_combo()
			d.knock_vx = float(a.facing) * 0.5
			d._set_state(FighterLogic.S.HITSTUN if d.hp > 0 else FighterLogic.S.KO)
			if d.hp > 0:
				d.last_hit_name = "heavy"
				d.kd = true
				d.stun_left = FighterLogic.KD_STUN_KEEP + 8
		_ev("manto_release", i, 1 - i, dmg if hit else 0, "manto", d.x, 1.2)
		a.manto_store = 0


## Asas de Mubarak (Dan): o chão encolhe por um tempo (os dois são empurrados para dentro; paredes mais perto).
func _arena_step() -> void:
	if arena_left > 0:
		arena_left -= 1
		if arena_left == 0:
			arena_half = FighterLogic.STAGE_HALF
	for fi in f:
		var ex: float = absf(fi.x) - arena_half
		if ex > 0.0:
			fi.x -= signf(fi.x) * minf(ex, 0.12)      # empurrado para dentro aos poucos, sem teletransporte


func _update_facing(i: int) -> void:
	var a = f[i]
	var o = f[1 - i]
	if a.is_actionable() and a.is_grounded():
		var d: float = o.x - a.x
		if absf(d) > 0.01:
			a.facing = 1 if d > 0.0 else -1


func _overlaps(a, d, mv: Dictionary) -> bool:
	var dx: float = (d.x - a.x) * a.facing
	if dx < -FighterLogic.HALF_W:
		return false
	if dx - FighterLogic.HALF_W > float(mv["range"]):
		return false
	if mv.get("height", "mid") == "low" and d.y > 0.3:
		return false
	if mv.get("height", "mid") == "grab" and (d.y > 0.0 or (not d.is_actionable() and not _grab_counterable(d) and not _grab_techable(d))):
		return false
	if absf(a.y - d.y) > float(mv.get("reach_y", 1.2)):
		return false
	return true


## "Vindheed quebra-correntes" (Trinity): a postura pode ser agarrada de propósito (o agarrão entra e vira contra-ataque).
## Defensor que apertou AGARRAR a tempo (a janela de escape vale mesmo durante o próprio agarrão dele).
func _grab_techable(d) -> bool:
	return d.tech_left > 0 and d.state == FighterLogic.S.ATTACK and str(d.move.get("height", "")) == "grab"


func _grab_counterable(d) -> bool:
	if d.state != FighterLogic.S.ATTACK or not bool(d.move.get("counter_vs_grab", false)) or not d.move.has("counter_cine"):
		return false
	return d.move_frame >= int(d.move["counter_cine"][0]) and d.move_frame <= int(d.move["counter_cine"][1])


func _scale_for(combo_hits: int) -> float:
	# escala por golpe do combo: os 2 primeiros valem cheio, depois cai até 30% (combos longos continuam compensando, sem infinito)
	const CURVE := [1.0, 1.0, 0.9, 0.8, 0.7, 0.6, 0.5, 0.45, 0.4, 0.35]
	return CURVE[mini(combo_hits, CURVE.size() - 1)] if combo_hits < CURVE.size() else 0.3


func _ev(type: String, att: int, defn: int, dmg: int, mv: String, x: float, y: float) -> void:
	last_events.append({"type": type, "attacker": att, "defender": defn, "damage": dmg, "move": mv, "pos": [x, y]})


func _resolve_hits() -> void:
	var pending: Array = []
	for i in 2:
		var a = f[i]
		var d = f[1 - i]
		if a.is_active() and not a.move_has_hit and _overlaps(a, d, a.move):
			pending.append(i)
	if pending.size() == 2 and _clash(pending):
		return
	for i in pending:
		var a = f[i]
		var d = f[1 - i]
		if a.state != FighterLogic.S.ATTACK or a.move.is_empty():
			continue  # foi atingido por outro golpe neste mesmo quadro
		if _perfect_dodge(i):
			continue
		if a.move.has("cinematic"):
			if d.state in [FighterLogic.S.KO, FighterLogic.S.CINE]:
				continue
			a.move_has_hit = true
			if d.state == FighterLogic.S.ATTACK and bool(d.move.get("counter_vs_ult", false)) and d.move.has("counter_cine") \
					and d.move_frame >= int(d.move["counter_cine"][0]) and d.move_frame <= int(d.move["counter_cine"][1]) and d.moves[d.move_name].has("cinematic_counter"):
				# "Resposta ao estalo" (Trinity): ela leu a ultimate do rival; a cena dele é cancelada (o medidor já foi gasto) e a dela começa
				_ev("ult_cancel", i, 1 - i, 0, a.move_name, a.x, 1.2)
				_start_cine(1 - i, d.moves[d.move_name]["cinematic_counter"], 0)
				return
			_start_cine(i, a.move["cinematic"])
			return
		var hp_before: int = d.hp
		var res: String = d.receive_hit(a.move, a.facing, _scale_for(d.combo_hits) * a.awake_mult("dmg_mult") * a.form_mult("dmg_mult") * a.dmg_out_mult * (1.0 + PERFECT_BONUS if a.perfect_left > 0 else 1.0), a.move_name)
		a.move_has_hit = true
		_bond_echo(i, res, hp_before - d.hp)
		var hx: float = d.x - a.facing * 0.2
		var hy: float = d.y + 1.1
		match res:
			"parry":
				a.force_stun(26, "parried")
				_ev("parry", 1 - i, i, 0, a.move_name, hx, hy)
				var rp: String = String(d.move.get("riposte", ""))
				if rp != "" and d.moves.has(rp):
					d._start_move(rp)
					if bool(d.moves[rp].get("cross", false)):   # Sinal da Pérola: Caesar (pantera) passa por baixo e reaparece atrás do atacante
						d.x = a.x - float(a.facing) * 0.7
						d.facing = -d.facing
				continue
			"spectral":
				# Esquiva Espectral: some em fumaça esmeralda e reaparece atrás do atacante; o golpe passa em falso
				_ev("spectral", 1 - i, i, 0, a.move_name, d.x, 1.1)
				d.x = clampf(a.x - float(a.facing) * 0.75, -FighterLogic.STAGE_HALF + 0.3, FighterLogic.STAGE_HALF - 0.3)
				d.facing = -d.facing
				a.force_stun(14, "parried")
				if d.awake_left > 0 and bool(d.data["awakening"].get("auto_specters", false)):
					_cover_specters(1 - i)
				_ev("spectral_in", 1 - i, i, 0, a.move_name, d.x, 1.1)
				continue
			"absorb", "armor":
				_ev(res, i, 1 - i, hp_before - d.hp, a.move_name, hx, hy)
				a.meter = minf(100.0, a.meter + float(a.move.get("meter", 0)))
				continue
			"tech":
				a.force_stun(20, "teched")
				a.knock_vx = -float(a.facing) * 0.09
				d.move = {}
				d.move_name = ""
				d.vx = 0.0
				d.knock_vx = float(a.facing) * 0.09
				d._set_state(FighterLogic.S.IDLE)
				_ev("tech", 1 - i, i, 0, a.move_name, (a.x + d.x) * 0.5, 1.2)
				continue
			"counter_ult":
				if d.moves[d.move_name].has("cinematic_counter"):
					_start_cine(1 - i, d.moves[d.move_name]["cinematic_counter"], int(a.move.get("damage", 0)))
				return
			"":
				continue
		a.meter = minf(100.0, a.meter + float(a.move.get("meter", 0)))
		_ev(res, i, 1 - i, hp_before - d.hp, a.move_name, hx, hy)
		if res == "hit":
			_wall_splat(i)
			if a.lifesteal > 0.0 and a.hp > 0:
				a.hp = mini(a.max_hp, a.hp + int(round(float(hp_before - d.hp) * a.lifesteal)))
			if float(a.move.get("drain", 0.0)) > 0.0 and a.hp > 0:   # golpe que drena vida (Assalto Vital do Varhen)
				a.hp = mini(a.max_hp, a.hp + int(round(float(hp_before - d.hp) * float(a.move["drain"]) * a.eleg_mult("drain_mult") * a.awake_mult("drain_mult"))))


# ------------------------------------------------------------------ esquiva perfeita e clash
const PERFECT_WINDOW := 9       ## quadros iniciais do dash em que o golpe é esquivado de forma perfeita
const PERFECT_BONUS := 0.25
const CLASH_MIN_DAMAGE := 80    ## só golpes poderosos (pesados) fazem clash; leves e médios seguem a regra normal de troca


## Dash nos primeiros quadros contra golpe de contato (não agarrão, não ultimate): o golpe passa, e quem esquivou ganha medidor e +25% de dano por um tempo.
func _perfect_dodge(i: int) -> bool:
	var a = f[i]
	var d = f[1 - i]
	if d.state != FighterLogic.S.DASH or d.dash_frame > d.perfect_win or d.perfect_cd > 0:
		return false
	if a.move.has("cinematic") or str(a.move.get("height", "mid")) == "grab" or bool(a.move.get("unblockable", false)):
		return false
	a.move_has_hit = true
	d.perfect_left = FighterLogic.PERFECT_FRAMES
	d.perfect_cd = FighterLogic.PERFECT_CD
	d.meter = minf(100.0, d.meter + 12.0)
	_ev("perfect_dodge", 1 - i, i, 0, a.move_name, d.x, 1.1)
	return true


## Dois golpes poderosos se encontrando no mesmo quadro: os dois recuam, sem dano. Duas ultimates ao mesmo tempo: cancelam-se.
func _clash(pending: Array) -> bool:
	var a0 = f[0]
	var a1 = f[1]
	if a0.state != FighterLogic.S.ATTACK or a1.state != FighterLogic.S.ATTACK or a0.move.is_empty() or a1.move.is_empty():
		return false
	var c0: bool = a0.move.has("cinematic")
	var c1: bool = a1.move.has("cinematic")
	if c0 != c1:
		return false
	if not c0 and (int(a0.move.get("damage", 0)) < CLASH_MIN_DAMAGE or int(a1.move.get("damage", 0)) < CLASH_MIN_DAMAGE):
		return false
	if str(a0.move.get("height", "mid")) == "grab" or str(a1.move.get("height", "mid")) == "grab":
		return false
	var mx: float = (a0.x + a1.x) * 0.5
	for i in 2:
		var a = f[i]
		a.move_has_hit = true
		var dirn: float = -float(a.facing)
		a.force_stun(44 if c0 else 24, "parried")
		a.knock_vx = dirn * (0.7 if c0 else 0.4)
		if not c0:
			a.meter = minf(100.0, a.meter + 8.0)
	_ev("ult_clash" if c0 else "clash", 0, 1, 0, a0.move_name + "|" + a1.move_name, mx, 1.2)
	return true


## PRENSA NA PAREDE: golpe forte que empurra o rival contra a borda do palco o esmaga na parede: dano extra e mais tempo de stun
## (uma vez por combo). O cenário reage (a apresentação trata o evento "wall_splat").
const WALL_MIN_DAMAGE := 70
const WALL_MARGIN := 0.2
const WALL_BONUS_DMG := 35
const WALL_BONUS_STUN := 14


func _wall_splat(i: int) -> void:
	var a = f[i]
	var d = f[1 - i]
	if d.hp <= 0 or d.wall_used or int(a.move.get("damage", 0)) < WALL_MIN_DAMAGE:
		return
	if absf(d.x) < arena_half - WALL_MARGIN or signf(d.x) != float(a.facing):
		return
	d.wall_used = true
	d.hp = maxi(1, d.hp - WALL_BONUS_DMG)
	d.stun_left += WALL_BONUS_STUN
	d.knock_vx = 0.0
	a.meter = minf(100.0, a.meter + 6.0)
	_ev("wall_splat", i, 1 - i, WALL_BONUS_DMG, a.move_name, d.x, 1.2)


# ------------------------------------------------------------------ projéteis
func _spawn_projectiles() -> void:
	for i in 2:
		var a = f[i]
		if a.awake_left > 0 and a.state == FighterLogic.S.ATTACK and a.move_name == "sp_passo" and a.move_frame == 3 \
				and bool(a.data["awakening"].get("auto_specters", false)):
			_cover_specters(i)
		if a.state != FighterLogic.S.ATTACK or a.move.is_empty() or not a.move.has("spawn"):
			continue
		for sp in a.move["spawn"]:
			if int(sp["frame"]) == a.move_frame:
				var mv: Dictionary = (sp["move"] as Dictionary).duplicate()
				var vx: float = float(sp.get("vx", 0.0))
				_pid += 1
				projs.append({
					"id": _pid, "owner": i, "dir": a.facing, "x": a.x + a.facing * float(sp.get("x", 0.6)), "y": a.y + float(sp.get("y", 1.1)),
					"vx": vx * a.facing, "vy": float(sp.get("vy", 0.0)), "life": int(sp.get("life", 60)),
					"hits": int(sp.get("hits", 1)), "cd": 0, "age": 0, "rate": int(sp.get("rate", 20)),
					"kind": String(sp.get("kind", "orb")), "radius": float(sp.get("radius", 0.3)), "ry": float(sp.get("ry", 0.7)),
					"name": String(sp.get("name", a.move_name)), "move": mv,
				})
				_ev("spawn", i, 1 - i, 0, String(sp.get("kind", "orb")), a.x + a.facing * float(sp.get("x", 0.6)), a.y + float(sp.get("y", 1.1)))
				# Despertar (Varhen): feitiços elementais saem em projétil duplo
				if a.awake_left > 0 and bool(a.data["awakening"].get("double_proj", false)) and String(sp.get("kind", "")) in ["rubrum_lance", "verdun_wave"]:
					var tw: Dictionary = (projs[projs.size() - 1] as Dictionary).duplicate(true)
					_pid += 1
					tw["id"] = _pid
					tw["y"] = float(tw["y"]) + 0.42
					tw["vx"] = float(tw["vx"]) * 0.92
					tw["move"]["damage"] = int(round(float(tw["move"].get("damage", 0)) * 0.7))
					projs.append(tw)


## Despertar (Varhen): os Guerreiros Espectrais surgem sozinhos para cobrir a esquiva.
func _cover_specters(i: int) -> void:
	var a = f[i]
	if not a.moves.has("sp_espectros"):
		return
	for sp in a.moves["sp_espectros"].get("spawn", []):
		_pid += 1
		projs.append({
			"id": _pid, "owner": i, "dir": a.facing, "x": a.x + a.facing * float(sp.get("x", 0.6)), "y": a.y + float(sp.get("y", 1.1)),
			"vx": 0.0, "vy": 0.0, "life": int(sp.get("life", 60)) - 20, "hits": 2, "cd": 0, "age": 0, "rate": int(sp.get("rate", 20)),
			"kind": String(sp.get("kind", "specters")), "radius": float(sp.get("radius", 0.5)), "ry": float(sp.get("ry", 0.6)),
			"name": String(sp.get("name", "sp_espectros_proj")), "move": (sp["move"] as Dictionary).duplicate(),
		})
		_ev("spawn", i, 1 - i, 0, String(sp.get("kind", "specters")), a.x + a.facing * float(sp.get("x", 0.6)), a.y + float(sp.get("y", 1.1)))


func _tick_projectiles() -> void:
	var keep: Array = []
	for p in projs:
		p["age"] += 1
		p["life"] -= 1
		p["x"] += p["vx"]
		p["y"] += p["vy"]
		if p["cd"] > 0:
			p["cd"] -= 1
		var d = f[1 - int(p["owner"])]
		var alive: bool = p["life"] > 0 and p["hits"] > 0 and absf(float(p["x"])) < FighterLogic.STAGE_HALF + 4.0
		if alive and p["cd"] == 0 and d.state != FighterLogic.S.CINE:
			var mid_y: float = d.y + (0.6 if d.crouching else 1.0)
			if absf(float(p["x"]) - d.x) <= FighterLogic.HALF_W + float(p["radius"]) and absf(float(p["y"]) - mid_y) <= float(p["ry"]):
				var hp_before: int = d.hp
				var res: String = d.receive_hit(p["move"], int(p["dir"]), _scale_for(d.combo_hits) * f[int(p["owner"])].awake_mult("dmg_mult") * f[int(p["owner"])].dmg_out_mult, String(p["name"]), true)
				if res != "":
					p["hits"] -= 1
					p["cd"] = int(p["rate"])
					_bond_echo(int(p["owner"]), res, hp_before - d.hp)
					var o = f[int(p["owner"])]
					if res == "hit" or res == "block":
						o.meter = minf(100.0, o.meter + float(p["move"].get("meter", 0)))
					if res == "hit":
						o.eleg_gain()
						if p["move"].has("burn"):   # queimadura do Fulgor Rubrum reforçado
							d.dot_left = int(p["move"]["burn"]["frames"])
							d.dot_amt = int(p["move"]["burn"]["amt"])
					_ev(res, int(p["owner"]), 1 - int(p["owner"]), hp_before - d.hp, String(p["name"]), float(p["x"]), float(p["y"]))
					if res == "counter_ult":
						# Escudo de Vento (Dan): o contra-ataque também pega projéteis, e a força do projétil volta somada ao golpe final
						var cd = f[1 - int(p["owner"])]
						if cd.moves.has(cd.move_name) and cd.moves[cd.move_name].has("cinematic_counter"):
							_start_cine(1 - int(p["owner"]), cd.moves[cd.move_name]["cinematic_counter"], int(p["move"].get("damage", 0)))
						projs.clear()
						return
					if res == "absorb" or res == "parry":
						p["hits"] = 0
						if res == "absorb":
							var gain: Dictionary = d.move.get("absorb_gain", {})
							for gk in gain:
								if d.res.has(gk):
									d.res[gk] = minf(d.res_max[gk], d.res[gk] + float(gain[gk]))
		if p["hits"] > 0 and p["life"] > 0 and alive:
			keep.append(p)
		else:
			_ev("proj_end", int(p["owner"]), 1 - int(p["owner"]), 0, String(p["kind"]), float(p["x"]), float(p["y"]))
	projs = keep


# ------------------------------------------------------------------ cinemática de ultimate
## Finalização (Brutality/Fatality): só após o K.O. decisivo, com o vencedor vivo. Reusa a máquina de cinemática; dano 0.
func begin_finisher(att: int, move_id: String) -> bool:
	var a = f[att]
	if cine != null or finisher_done or winner != att or f[1 - att].hp > 0 or a.hp <= 0:
		return false
	if not a.moves.has(move_id) or not a.moves[move_id].get("finisher", false):
		return false
	finisher_done = true
	_start_cine(att, a.moves[move_id]["cinematic"])
	cine["finisher"] = true
	return true


func _set_choice(ch: int) -> void:
	cine["choice"] = ch
	var key := str(ch)
	if cine.has("truth"):
		key = "1" if ch == int(cine["truth"]) else "2"
		cine["right"] = ch == int(cine["truth"])
	cine["hits"] = cine["branches"][key]
	if cine.get("branch_end", {}).has(key):
		cine["end"] = cine["branch_end"][key]
	_ev("ult_choice", int(cine["att"]), int(cine["def"]), ch, String(cine["id"]), f[int(cine["att"])].x, 1.0)


## VÍNCULO (Penélope): quem está ligado e acerta o oponente sofre 60% do dano que causou (nunca letal).
func _bond_echo(att: int, res: String, dealt: int) -> void:
	var a = f[att]
	if res != "hit" or dealt <= 0 or a.bond <= 0:
		return
	var back := int(round(float(dealt) * 0.6))
	a.hp = maxi(1, a.hp - back)
	_ev("bond_echo", 1 - att, att, back, "bond", a.x, a.y + 1.2)


func _start_cine(att: int, c: Dictionary, trig_dmg := 0) -> void:
	var a = f[att]
	var d = f[1 - att]
	if c.has("gap"):
		d.x = clampf(a.x + a.facing * float(c["gap"]), -FighterLogic.STAGE_HALF, FighterLogic.STAGE_HALF)
	d.facing = -a.facing
	a.move = {}
	a.move_name = ""
	d.move = {}
	d.move_name = ""
	for fl in [a, d]:
		fl.vx = 0.0
		fl.vy = 0.0
		fl.knock_vx = 0.0
		fl.y = 0.0
		fl.crouching = false
		fl._set_state(FighterLogic.S.CINE)
	a.cine_role = "attacker"
	d.cine_role = "victim"
	projs.clear()
	cine = {"id": String(c["id"]), "att": att, "def": 1 - att, "frame": 0, "total": int(c["frames"]),
		"hits": c.get("hits", []), "end": c.get("end", {})}
	if c.has("branches"):
		# ultimate com ESCOLHA do jogador no meio da cena: o atacante aperta forma A (1) ou forma B (2) na janela
		cine["branches"] = c["branches"]
		cine["choice_win"] = c.get("choice_win", [0, 0])
		cine["branch_end"] = c.get("branch_end", {})   # final alternativo por ramo (ex.: agarrado = sem queda)
		cine["choice_by"] = String(c.get("choice_by", "att"))   # "def": quem decide é o alvo (ex.: agarrar o Dan invisível)
		cine["silent"] = bool(c.get("silent", false))             # sem a legenda de escolha do Caesar
		cine["choice"] = 0
		if c.has("mash"):
			cine["mash"] = int(c["mash"]); cine["mash_n"] = 0; cine["mash_held"] = false
		if bool(c.get("truth", false)):
			# "Todas as coroas" (Lena): um dos dois pontos da rede é o certo (brilha mais); ramo 1 = acertou, 2 = errou
			cine["truth"] = 1 + (int(a.hp) / 5 + int(d.hp) / 3) % 2
	if c.has("backlash"):
		# "Não consegue me tocar" (Razor): durante a cena o alvo pode atacar, mas o golpe para no ar e VOLTA como dano nele
		cine["backlash"] = c["backlash"]
		cine["bl_n"] = 0
		cine["bl_cd"] = 0
	if c.has("sacrifice"):
		# "Eu não vou fugir mais" (Caesar): ele se joga na frente e RECEBE parte do golpe (nunca letal); a devolução vem no reflexo
		a.hp = maxi(1, a.hp - int(round(float(trig_dmg) * float(c["sacrifice"].get("mult", 0.5)))))
	if c.has("read"):
		# "Você apenas executa" (Heth): lê a rotina do rival; o golpe final cresce com a repetição do golpe que ele mais usou
		var cnt := {}
		var best := 0
		for mn in f[1 - att].move_hist:
			cnt[mn] = int(cnt.get(mn, 0)) + 1
			best = maxi(best, int(cnt[mn]))
		cine["read_n"] = best
		cine["read_bonus"] = best * int(c["read"].get("per", 30))
	if c.has("reflect"):
		# "Reflexo" (Dan, Escudo de Vento): o dano do golpe/projétil que disparou o contra-ataque volta somado ao golpe final
		cine["reflect_dmg"] = int(round(float(trig_dmg) * float(c["reflect"].get("mult", 2.0))))
	if c.has("blood"):
		# "Material do corpo" (Trinity): paga HP para lançar (nunca letal); quanto menos vida, mais forte cada golpe
		cine["blood"] = c["blood"]
		a.hp = maxi(1, a.hp - int(c["blood"].get("cost", 0)))
	_ev("ult_start", att, 1 - att, 0, String(c["id"]), a.x, 1.2)


func _tick_cine(inputs: Array = []) -> void:
	cine["frame"] += 1
	var a = f[int(cine["att"])]
	var d = f[int(cine["def"])]
	if cine.has("branches") and int(cine["choice"]) == 0:
		var win: Array = cine["choice_win"]
		var fr: int = int(cine["frame"])
		if fr >= int(win[0]) and fr <= int(win[1]):
			var who: int = int(cine["def"]) if String(cine.get("choice_by", "att")) == "def" else int(cine["att"])
			var inp: Dictionary = inputs[who] if inputs.size() > who else {}
			if String(cine.get("choice_by", "att")) == "def" and cine.has("mash"):
				# "Esfera negra" (Marie): o alvo precisa FUGIR (apertar botões repetidamente) antes da explosão
				var pressed := false
				for bt in ["light", "medium", "heavy", "grab", "special", "up"]:
					if bool(inp.get(bt, false)): pressed = true
				if pressed and not bool(cine["mash_held"]):
					cine["mash_n"] = int(cine["mash_n"]) + 1
				cine["mash_held"] = pressed
				if int(cine["mash_n"]) >= int(cine["mash"]):
					_set_choice(2)   # fugiu a tempo
			elif String(cine.get("choice_by", "att")) == "def":
				for bt in ["light", "medium", "heavy", "grab", "special"]:
					if bool(inp.get(bt, false)):
						_set_choice(2)   # o alvo reagiu a tempo
						break
			elif bool(inp.get("form_a", false)):
				_set_choice(1)
			elif bool(inp.get("form_b", false)):
				_set_choice(2)
		if int(cine["choice"]) == 0 and fr >= int(win[1]):
			_set_choice(1 if String(cine.get("choice_by", "att")) == "def" else 1 + (int(a.hp) + int(d.hp)) % 2)   # sem escolha (ou CPU): determinístico
	if cine.has("backlash"):
		var bl: Dictionary = cine["backlash"]
		cine["bl_cd"] = maxi(0, int(cine["bl_cd"]) - 1)
		var bw: Array = bl["win"]
		var bfr: int = int(cine["frame"])
		if bfr >= int(bw[0]) and bfr <= int(bw[1]) and int(cine["bl_n"]) < int(bl["max"]) and int(cine["bl_cd"]) == 0:
			var binp: Dictionary = inputs[int(cine["def"])] if inputs.size() > int(cine["def"]) else {}
			for bt in ["light", "medium", "heavy", "grab", "special"]:
				if bool(binp.get(bt, false)):
					cine["bl_n"] = int(cine["bl_n"]) + 1
					cine["bl_cd"] = int(bl.get("cd", 20))
					d.hp = maxi(0, d.hp - int(bl["dmg"]))
					_ev("ult_hit", int(cine["att"]), int(cine["def"]), int(bl["dmg"]), "backlash", d.x, 1.1)
					break
	for h in cine["hits"]:
		if int(h["f"]) == int(cine["frame"]):
			var dmg := int(h["dmg"])
			if cine.has("read_bonus") and String(h.get("fx", "")) == "final":
				dmg += int(cine["read_bonus"])
			if cine.has("reflect_dmg") and String(h.get("fx", "")) == "final":
				dmg += int(cine["reflect_dmg"])
			if cine.has("blood"):
				var miss := 1.0 - float(a.hp) / float(a.max_hp)
				dmg = int(round(float(dmg) * (1.0 + float(cine["blood"].get("scale", 1.0)) * miss)))
			if bool(h.get("defer", false)):
				# "Dois quadros de realidade" (Razor): luta fantasma sem dano; a conta é cobrada toda de uma vez no estalo
				cine["debt"] = int(cine.get("debt", 0)) + dmg
				_ev("ult_hit", int(cine["att"]), int(cine["def"]), 0, String(h.get("fx", "")), d.x, 1.1)
				continue
			if bool(h.get("collect", false)):
				dmg += int(cine.get("debt", 0))
				cine["debt"] = 0
			d.hp = maxi(0, d.hp - dmg)
			_ev("ult_hit", int(cine["att"]), int(cine["def"]), dmg, String(h.get("fx", "")), d.x, 1.1)
	if int(cine["frame"]) >= int(cine["total"]) and cine.get("finisher", false):
		a.cine_role = ""
		d.cine_role = ""
		a._set_state(FighterLogic.S.IDLE)
		d._set_state(FighterLogic.S.KO)
		_ev("ult_end", int(cine["att"]), int(cine["def"]), 0, String(cine["id"]), d.x, 1.0)
		cine = null
		return
	if int(cine["frame"]) >= int(cine["total"]):
		var en: Dictionary = cine["end"]
		a.cine_role = ""
		d.cine_role = ""
		a._set_state(FighterLogic.S.IDLE)
		d.knock_vx = float(a.facing) * float(en.get("knock", 0.15))
		d._end_combo()
		if en.has("arena"):
			arena_half = float(en["arena"].get("half", 3.5))      # "o chão encolhe"
			arena_left = int(en["arena"].get("frames", 600))
			_ev("arena", int(cine["att"]), int(cine["def"]), 0, String(cine["id"]), d.x, 1.0)
		if en.has("manto"):
			a.manto_left = int(en["manto"]["frames"])
			a.manto_store = 0
			a.manto_pending = true
			d.knock_vx = 0.0
			d._set_state(FighterLogic.S.IDLE)                          # o alvo não sofre nada: a cena só abre o manto
			_ev("manto", int(cine["att"]), int(cine["def"]), 0, String(cine["id"]), a.x, 1.0)
			_ev("ult_end", int(cine["att"]), int(cine["def"]), 0, String(cine["id"]), d.x, 1.0)
			cine = null
			return
		if en.has("dot"):
			d.dot_left = int(en["dot"]["frames"])          # "adaga cravada" (Lena): sangramento depois da cena
			d.dot_amt = int(en["dot"]["amt"])
		if bool(en.get("drain", false)):
			d.meter = 0.0                                   # drena o medidor do rival; Trinity fica com parte
			a.meter = minf(100.0, a.meter + float(en.get("gain", 50.0)))
		if d.hp <= 0:
			d._set_state(FighterLogic.S.KO)
		else:
			d._set_state(FighterLogic.S.HITSTUN)
			d.stun_left = int(en.get("stun", 40))
			d.last_hit_name = "heavy"
			d.kd = bool(en.get("kd", true))
			if d.kd:
				d.stun_left = FighterLogic.KD_STUN_KEEP + 8
			if int(en.get("guard_break", 0)) > 0:
				d.guard_broken = int(en["guard_break"])
				_ev("guard_break", int(cine["att"]), int(cine["def"]), 0, String(cine["id"]), d.x, 1.0)
			if int(en.get("bond", 0)) > 0:
				d.bond = int(en["bond"])
				_ev("bond", int(cine["att"]), int(cine["def"]), 0, String(cine["id"]), d.x, 1.0)
			if int(en.get("break_special", 0)) > 0:
				d.specials_broken = int(en["break_special"])
				_ev("weapon_break", int(cine["att"]), int(cine["def"]), 0, String(cine["id"]), d.x, 1.0)
		# exaustão (Chi Desacelerado): quem usou cai de joelhos e leva um golpe de volta
		if int(en.get("exhaust", 0)) > 0 and a.hp > 0:
			a.hp = maxi(1, a.hp - int(en.get("exhaust_dmg", 0)))
			a._set_state(FighterLogic.S.HITSTUN)
			a.stun_left = int(en["exhaust"])
			a.last_hit_name = "light"
			a.kd = false
			a.knock_vx = -float(a.facing) * 0.25
			_ev("exhaust", int(cine["att"]), int(cine["def"]), int(en.get("exhaust_dmg", 0)), String(cine["id"]), a.x, 1.0)
		_ev("ult_end", int(cine["att"]), int(cine["def"]), 0, String(cine["id"]), d.x, 1.0)
		cine = null
		_check_end()


func _separate() -> void:
	var a = f[0]
	var b = f[1]
	if absf(a.y - b.y) > 0.6:
		return
	var dist: float = b.x - a.x
	if absf(dist) < PUSH_W:
		var push: float = (PUSH_W - absf(dist)) * 0.5
		var dir: float = 1.0 if dist >= 0.0 else -1.0
		a.x -= dir * push
		b.x += dir * push
		a.x = clampf(a.x, -FighterLogic.STAGE_HALF, FighterLogic.STAGE_HALF)
		b.x = clampf(b.x, -FighterLogic.STAGE_HALF, FighterLogic.STAGE_HALF)
	# distância máxima (mantém os dois dentro da tela)
	var gap: float = absf(b.x - a.x)
	if gap > MAX_DIST:
		var pull: float = (gap - MAX_DIST) * 0.5
		var d2: float = 1.0 if b.x >= a.x else -1.0
		a.x += d2 * pull
		b.x -= d2 * pull


func _check_end() -> void:
	var d0: bool = f[0].hp <= 0 and not (bench[0] != null and bench[0].hp > 0)
	var d1: bool = f[1].hp <= 0 and not (bench[1] != null and bench[1].hp > 0)
	if d0 and d1:
		winner = 2
	elif d0:
		winner = 1
	elif d1:
		winner = 0
	elif frames_left <= 0:
		if team_hp(0) > team_hp(1):
			winner = 0
		elif team_hp(1) > team_hp(0):
			winner = 1
		else:
			winner = 2
