extends RefCounted
## Lógica pura de um lutador (sem nós, sem renderização).
## Toda a simulação é determinística e roda em ticks de 1/60 s,
## o que permite testes automatizados e, no futuro, rollback/replay.

## DASH foi acrescentado ao final para não alterar os valores dos estados existentes.
## RUN (corrida) está reservado para uma implementação futura; ver Documentation/Movimentacao.md.
enum S { IDLE, WALK, JUMP, CROUCH, ATTACK, BLOCK, HITSTUN, BLOCKSTUN, KO, DASH, CINE, DOWN, GETUP }

## Queda/levantamento: golpes pesados, agarrões e fim de ultimate derrubam. O tempo total no chão é fixo (nunca prende o jogador).
const DOWN_FRAMES := 14
const GETUP_FRAMES := 24
const GETUP_VULN := 8      ## últimos quadros do levantar são vulneráveis (oki: golpe no tempo certo pega quem levanta)
const JUGGLE_LIMIT := 4
## Defesa avançada (apresentada no treino e no tutorial): escape de agarrão, quebra-combo e opções ao levantar.
const TECH_WINDOW := 10       ## quadros em que apertar AGARRAR antes do contato escapa do agarrão
const BREAKER_COST := 50.0    ## medidor para o quebra-combo (frente + forte durante o combo, uma vez por combo)
const BREAKER_MIN_HITS := 2
const CHARGE_RATE := 0.5      ## energia por quadro ao recarregar (cerca de 3,3 s do vazio ao cheio)
const CHARGE_EXPOSED := 1.25  ## dano extra recebido enquanto recarrega (carga exposta)
const WAKE_COST := 25.0       ## golpe de despertar (forte ao levantar, invulnerável até ficar ativo)
const EX_COST := 25.0         ## especial reforçado (especial + médio juntos): +30% dano, +4 hitstun, +3 blockstun
const ROLL_SPEED := 0.05      ## rolar para trás ao levantar (segurar para trás)
const KD_STUN_KEEP := 4  # quadros de hitstun antes de cair (o resto do hitstun vira queda)
var kd := false
var tech_left := 0          ## janela de escape de agarrão (quadros restantes)
var inv_left := 0           ## invulnerabilidade curta (quebra-combo, golpe de despertar)
var breaker_used := false   ## um quebra-combo por combo
var breaker_req := false    ## a simulação consome: o jogador pediu o quebra-combo neste quadro
var elegance := 0.0         ## Elegância Arcana (Varhen): enche com feitiços à distância que acertam; cheia, acelera a regeneração e dobra a drenagem
var eleg_left := 0
var eleg_just := false
var spectral_cd := 0       ## Esquiva Espectral (Varhen): recarga
var purge_just := false    ## Purificação Arcana acabou de limpar efeitos negativos (evento visual)
var ex_just := false        ## apresentação: o especial reforçado começou neste quadro
var wake_just := false      ## apresentação: golpe de despertar começou neste quadro

const DASH_WINDOW := 12  ## quadros para o segundo toque (toque duplo)
## Valores padrão; cada personagem pode sobrescrever em data["dash"].
const DEFAULT_DASH := {
	"forward": {"active": 14, "recovery": 4, "speed": 0.09},
	"back": {"active": 12, "recovery": 6, "speed": 0.075},
}

const GRAVITY := 0.011
const HALF_W := 0.35
const BUFFER_FRAMES := 5
const KNOCK_DECAY := 0.85
const STAGE_HALF := 7.0

var data: Dictionary
var moves: Dictionary

var x := 0.0
var y := 0.0
var vx := 0.0
var vy := 0.0
var knock_vx := 0.0
var facing := 1

var state: int = S.IDLE
var state_frame := 0
var hp := 1000
var max_hp := 1000
var meter := 0.0
var crouching := false
var held_back := false
var charging := false        ## recarregando energia neste quadro (parado no chão, vulnerável)
var charge_frames := 0       ## quadros seguidos de recarga (alimenta o efeito)

var move_name := ""
var move: Dictionary = {}
var move_frame := 0
var move_has_hit := false
var move_was_blocked := false

var stun_left := 0
var combo_hits := 0
var move_hist: Array = []     ## últimos golpes usados (Heth lê a rotina do rival na ultimate)
var manto_left := 0           ## Manto de Dores (Penélope): quadros restantes; absorve todo dano e libera onda ao fim
var manto_store := 0          ## dano absorvido
var manto_pending := false
var dot_left := 0             ## sangramento restante (quadros); dano a cada 30 quadros, nunca letal
var dot_amt := 0
var combo_damage := 0        ## dano total do combo atual (para o HUD)
var juggle_hits := 0         ## golpes sofridos no ar neste combo (limite anti-combo infinito)
var form := 0              # formas (Caesar): 0 humano, 1 Pantera Dourada, 2 Ave Dourada; troca MANUAL por comando
var form_cd := 0
var base_moves: Dictionary
var form_specials: Dictionary = {}
var form_just := false
var awake_left := 0      # despertar por vida baixa (dados: "awakening"); frames restantes
var awake_used := false
var awake_just := false  # true só no tick em que despertou (apresentação)

var res := {}                ## recursos próprios do kit (água, vapor...), ver data["resources"]
var res_max := {}
var res_regen := {}
var parried_by := -1
var ult_seed := 1
var ult_last := ""
var ult_count := 0
var ult_force := ""          ## só treino: força uma ultimate específica
var air_actions := 0         ## normais aéreos usados neste pulo (limite 2)
var bond := 0                ## quadros restantes de VÍNCULO (Penélope): o que ela sofre, este lutador sofre também (60%)
var lifesteal := 0.0         ## Modificador Sede de Sangue: fração do dano causado que volta como vida
var perfect_win := 9         ## janela (quadros) da esquiva perfeita
var wall_used := false       ## Prensa na parede: já usada neste combo
var perfect_left := 0        ## Esquiva Perfeita: quadros restantes do bônus (+25% de dano)
var perfect_cd := 0          ## recarga para não encadear esquivas perfeitas
const PERFECT_FRAMES := 150
const PERFECT_CD := 70
var dmg_out_mult := 1.0      ## multiplicador do dano que este lutador causa (Ecos: espada partida); 1.0 = sem efeito
var specials_broken := 0     ## quadros restantes sem poder usar golpes especiais (arma rachada por Marie: Quebra de verdade)
var guard_broken := 0        ## quadros restantes sem poder defender (Runa da Fúria quebra a guarda de verdade)
var cine_role := ""          ## "attacker" | "victim" durante cinemática de ultimate
var _buf := {"light": 0, "medium": 0, "heavy": 0, "grab": 0, "special": 0, "ult": 0}

var dash_kind := ""          ## "forward" | "back" | ""
var dash_frame := 0
var last_hit_name := ""      ## nome do golpe que atingiu por último (para animação de dano)
var _dash_dir := 0           ## pedido de dash em buffer
var _dash_move_dir := 0      ## direção do dash em execução
var _dash_buf := 0
var _tap_dir := 0
var _tap_timer := 0
var _prev_ax := 0


func _init(character_data: Dictionary, start_x: float, start_facing: int) -> void:
	data = character_data
	moves = data["moves"]
	base_moves = moves
	max_hp = int(data.get("max_hp", 1000))
	hp = max_hp
	x = start_x
	facing = start_facing
	var rd: Dictionary = data.get("resources", {})
	for k in rd:
		res_max[k] = float(rd[k].get("max", 100))
		res[k] = float(rd[k].get("start", rd[k].get("max", 100)))
		res_regen[k] = float(rd[k].get("regen", 0.0))


func is_grounded() -> bool:
	return y <= 0.0 and vy == 0.0


func is_actionable() -> bool:
	return state in [S.IDLE, S.WALK, S.CROUCH, S.BLOCK]


func is_active() -> bool:
	if state != S.ATTACK or move.get("no_hit", false):
		return false
	var st: int = move["startup"]
	return move_frame > st and move_frame <= st + int(move["active"])


## Troca de forma (manual, a qualquer momento em que o lutador possa agir ou esteja no ar; pequeno recarga anti-spam).
func set_form(nf: int) -> void:
	if nf == form:
		return
	form = nf
	form_cd = 40
	form_just = true
	var fd: Dictionary = data.get("forms", {}).get(str(nf), {})
	moves = base_moves.duplicate()
	form_specials = {}
	if not fd.is_empty():
		var rm: Dictionary = fd.get("move_map", {})
		for k in rm:
			if base_moves.has(rm[k]):
				moves[k] = base_moves[rm[k]]
		form_specials = fd.get("specials", {})


func form_mult(key: String) -> float:
	if form == 0:
		return 1.0
	return float(data.get("forms", {}).get(str(form), {}).get(key, 1.0))


func eleg_mult(key: String) -> float:
	return float(data.get("elegance", {}).get(key, 1.0)) if eleg_left > 0 else 1.0


## Chamado pela simulação quando um projétil do lutador acerta. Só existe para quem tem "elegance" nos dados.
func eleg_gain() -> void:
	if not data.has("elegance") or eleg_left > 0:
		return
	elegance = minf(100.0, elegance + float(data["elegance"].get("gain", 20.0)))
	if elegance >= 100.0:
		eleg_left = int(data["elegance"].get("frames", 420))
		eleg_just = true


func awake_mult(key: String) -> float:
	return float(data["awakening"].get(key, 1.0)) if awake_left > 0 else 1.0


func tick(inp: Dictionary) -> void:
	state_frame += 1
	awake_just = false
	wake_just = false
	eleg_just = false
	if eleg_left > 0:
		eleg_left -= 1
		elegance = 100.0 * float(eleg_left) / float(data["elegance"].get("frames", 420))
	ex_just = false
	if tech_left > 0:
		tech_left -= 1
	if inp.get("grab", false):
		tech_left = TECH_WINDOW
	if inv_left > 0:
		inv_left -= 1
	form_just = false
	if form_cd > 0:
		form_cd -= 1
	if perfect_left > 0:
		perfect_left -= 1
	if perfect_cd > 0:
		perfect_cd -= 1
	if spectral_cd > 0:
		spectral_cd -= 1
	purge_just = false
	if manto_left > 0:
		manto_left -= 1
	if guard_broken > 0:
		guard_broken -= 1
	if specials_broken > 0:
		specials_broken -= 1
	if bond > 0:
		bond -= 1
	if dot_left > 0:
		dot_left -= 1
		if dot_left % 30 == 0 and hp > 1:
			hp = maxi(1, hp - dot_amt)
	if data.has("forms") and form_cd == 0 and state in [S.IDLE, S.WALK, S.CROUCH, S.BLOCK, S.JUMP]:
		if bool(inp.get("form_a", false)):
			set_form(0 if form == 1 else 1)
		elif bool(inp.get("form_b", false)):
			set_form(0 if form == 2 else 2)
	if data.has("awakening"):
		if awake_left > 0:
			awake_left -= 1
		elif not awake_used and hp > 0 and float(hp) <= float(data["awakening"].get("hp_frac", 0.3)) * float(max_hp) and state != S.CINE:
			awake_used = true
			awake_left = int(data["awakening"].get("frames", 1200))
			awake_just = true
	for b in ["light", "medium", "heavy", "grab", "special", "ult"]:
		if inp.get(b, false): _buf[b] = BUFFER_FRAMES
	for k in res:
		res[k] = minf(res_max[k], res[k] + res_regen[k] * eleg_mult("regen_mult"))

	var ax: int = int(inp.get("x", 0))
	var was_charging := charging
	charging = false
	if not was_charging:
		charge_frames = 0
	held_back = ax != 0 and ax == -facing
	_read_dash_input(inp, ax)

	match state:
		S.IDLE, S.WALK, S.CROUCH, S.BLOCK:
			_tick_actionable(inp, ax)
		S.JUMP:
			_tick_air(inp)
		S.ATTACK:
			_tick_attack(inp)
		S.HITSTUN, S.BLOCKSTUN:
			if state == S.HITSTUN and ax == facing and inp.get("heavy", false) and combo_hits >= BREAKER_MIN_HITS \
					and not breaker_used and meter >= BREAKER_COST and hp > 0:
				breaker_req = true
			_tick_stun()
		S.DASH:
			_tick_dash()
		S.DOWN:
			if state_frame >= DOWN_FRAMES:
				_set_state(S.GETUP)
				if held_back:
					knock_vx = -float(facing) * ROLL_SPEED   # rolar para trás ao levantar
		S.GETUP:
			if _buf["heavy"] > 0 and meter >= WAKE_COST and moves.has("heavy") and state_frame >= 2:
				meter -= WAKE_COST
				inv_left = maxi(6, int(moves["heavy"]["startup"]) - 1)
				_consume("heavy")
				_start_move("heavy")
				wake_just = true
			elif state_frame >= GETUP_FRAMES:
				_end_combo()
				crouching = false
				_set_state(S.IDLE)
		S.KO, S.CINE:
			pass

	_apply_physics()
	_prev_ax = ax

	for k in _buf:
		if _buf[k] > 0:
			_buf[k] -= 1
	if _dash_buf > 0:
		_dash_buf -= 1
		if _dash_buf == 0:
			_dash_dir = 0
	if _tap_timer > 0:
		_tap_timer -= 1


## Nome do especial para a direção segurada (kits definem data["specials"]).
func _special_for(ax: int, crouch: bool) -> String:
	var sp: Dictionary = form_specials if not form_specials.is_empty() else data.get("specials", {})
	var key := "neutral"
	if crouch:
		key = "down"
	elif ax != 0 and ax == facing:
		key = "fwd"
	elif ax != 0:
		key = "back"
	if is_grounded():
		return String(sp.get(key, sp.get("neutral", "")))
	return String(sp.get("air_" + key, sp.get("air", "")))


## Comando único de ultimate: sorteia uma das 3 ultimates do kit (probabilidade igual,
## sem repetir a anterior quando há outras opções). Determinístico (LCG próprio por lutador).
func ult_pool() -> Array:
	var u: Dictionary = data.get("ults", {})
	var out := []
	for k in ["neutral", "fwd", "down"]:
		var n := String(u.get(k, ""))
		if n != "" and not out.has(n):
			out.append(n)
	return out


func _ult_rand() -> int:
	ult_seed = (ult_seed * 1103515245 + 12345) & 0x7fffffff
	return ult_seed >> 8


func pick_ult() -> String:
	if ult_force != "" and moves.has(ult_force):
		return ult_force
	var pool := ult_pool()
	var cand := []
	for n in pool:
		if n != ult_last and can_pay(moves[n]):
			cand.append(n)
	if cand.is_empty():
		for n in pool:
			if can_pay(moves[n]):
				cand.append(n)
	if cand.is_empty():
		return ""
	return String(cand[_ult_rand() % cand.size()])


func can_pay(mv: Dictionary) -> bool:
	var cost: Dictionary = mv.get("cost", {})
	for k in cost:
		if k == "meter":
			if meter < float(cost[k]):
				return false
		elif float(res.get(k, 0.0)) < float(cost[k]):
			return false
	return true


func _pay(mv: Dictionary) -> void:
	var cost: Dictionary = mv.get("cost", {})
	for k in cost:
		if k == "meter":
			meter -= float(cost[k])
		else:
			res[k] = float(res[k]) - float(cost[k])


## Especial reforçado: especial + médio no mesmo instante, com 25 de medidor, num especial que causa dano (direto ou por projétil).
func _try_ex() -> void:
	if _buf["medium"] <= 0 or meter < EX_COST or move.is_empty():
		return
	var has_proj := move.has("spawn")
	if int(move.get("damage", 0)) <= 0 and not has_proj:
		return
	meter -= EX_COST
	_consume("medium")
	move = move.duplicate(true)
	move["ex"] = true
	_boost(move)
	if has_proj:
		for sp in move["spawn"]:
			if sp is Dictionary and sp.has("move"):
				_boost(sp["move"])
				if sp["move"].has("ex_burn"):
					sp["move"]["burn"] = sp["move"]["ex_burn"]
	ex_just = true


static func _boost(m: Dictionary) -> void:
	if int(m.get("damage", 0)) > 0:
		m["damage"] = int(round(float(m["damage"]) * 1.3))
	if int(m.get("hitstun", 0)) > 0:
		m["hitstun"] = int(m["hitstun"]) + 4
		m["blockstun"] = int(m.get("blockstun", 0)) + 3


## Efeitos negativos que a Purificação Arcana consegue expulsar.
func has_negative() -> bool:
	return dot_left > 0 or specials_broken > 0 or guard_broken > 0


func purge() -> void:
	dot_left = 0
	specials_broken = 0
	guard_broken = 0
	purge_just = true


func _try_start(name: String) -> bool:
	if not moves.has(name) or not can_pay(moves[name]):
		return false
	_pay(moves[name])
	_start_move(name)
	return true


func force_stun(frames: int, hit_name := "parried") -> void:
	last_hit_name = hit_name
	move = {}
	move_name = ""
	vx = 0.0
	stun_left = frames
	_set_state(S.HITSTUN)


func _set_state(s: int) -> void:
	if s != state:
		state = s
		state_frame = 0


func _consume(button: String) -> bool:
	if _buf[button] > 0:
		_buf[button] = 0
		return true
	return false


func _tick_actionable(inp: Dictionary, ax: int) -> void:
	crouching = bool(inp.get("down", false))
	vx = 0.0

	if _buf["ult"] > 0:
		var un := pick_ult()
		if un != "" and _try_start(un):
			ult_last = un
			ult_count += 1
			_consume("ult")
			return
		_consume("ult")
	if _buf["special"] > 0 and _buf["grab"] > 0 and moves.has("purge") and has_negative() and _try_start("purge"):
		_consume("special")
		_consume("grab")
		return
	if _buf["special"] > 0:
		var sp := _special_for(ax, crouching)
		if specials_broken > 0:
			sp = ""
		if sp != "" and _try_start(sp):
			_consume("special")
			_try_ex()
			return
		_consume("special")
	if _buf["grab"] > 0 and not crouching:
		_consume("grab")
		_start_move("grab")
		return
	if _buf["heavy"] > 0:
		_consume("heavy")
		_start_move(_ground_heavy(ax))
		return
	if _buf["medium"] > 0 and moves.has("medium"):
		_consume("medium")
		_start_move(_ground_medium(ax))
		return
	if _buf["light"] > 0:
		_consume("light")
		_start_move("low" if crouching else "light")
		return

	if _dash_dir != 0 and not crouching:
		var d := _dash_dir
		_dash_dir = 0
		_dash_buf = 0
		_start_dash(d)
		return

	if bool(inp.get("charge", false)) and not crouching and ax == 0 and not bool(inp.get("up", false)) and meter < 100.0 and hp > 0:
		charging = true
		charge_frames += 1
		meter = minf(100.0, meter + CHARGE_RATE)
		_set_state(S.IDLE)
		return

	if bool(inp.get("up", false)) and not crouching:
		vy = float(data["jump_vy"]) * form_mult("jump_mult")
		vx = float(ax) * float(data["jump_vx"]) * form_mult("walk_mult")
		y = 0.001
		_set_state(S.JUMP)
		return

	if crouching:
		_set_state(S.BLOCK if (held_back and guard_broken <= 0) else S.CROUCH)
		return

	if ax != 0:
		var spd: float = float(data["walk_speed"]) * awake_mult("walk_mult") * form_mult("walk_mult")
		if held_back and guard_broken <= 0:
			spd *= 0.8
			_set_state(S.BLOCK)
		else:
			_set_state(S.WALK)
		vx = float(ax) * spd
	else:
		_set_state(S.IDLE)


## Toque duplo na direção (ou comando explícito inp["dash"] = -1/+1, absoluto).
func _read_dash_input(inp: Dictionary, ax: int) -> void:
	var req := int(inp.get("dash", 0))
	if ax == 0 and _prev_ax != 0:
		_tap_dir = _prev_ax
		_tap_timer = DASH_WINDOW
	elif ax != 0 and _prev_ax == 0 and _tap_timer > 0 and _tap_dir == ax:
		req = ax
		_tap_timer = 0
	if req != 0:
		_dash_dir = req
		_dash_buf = BUFFER_FRAMES


func _dash_params(kind: String) -> Dictionary:
	var custom: Dictionary = data.get("dash", {})
	return custom.get(kind, DEFAULT_DASH[kind])


func _start_dash(dir: int) -> void:
	dash_kind = "forward" if dir == facing else "back"
	dash_frame = 0
	_dash_move_dir = dir
	crouching = false
	_set_state(S.DASH)
	vx = float(dir) * float(_dash_params(dash_kind)["speed"])


func _tick_dash() -> void:
	dash_frame += 1
	var p := _dash_params(dash_kind)
	var act := int(p["active"])
	if dash_frame <= act:
		vx = float(_dash_move_dir) * float(p["speed"])
	else:
		vx = 0.0
	if dash_frame >= act + int(p["recovery"]):
		dash_kind = ""
		_dash_move_dir = 0
		vx = 0.0
		_set_state(S.IDLE)


func _tick_air(inp: Dictionary) -> void:
	if _buf["special"] > 0:
		var sp := _special_for(int(inp.get("x", 0)), false)
		if sp != "" and _try_start(sp):
			_consume("special")
			_try_ex()
			return
	# normais aéreos: leve, médio (diagonal) e pesado (mergulho/pique). No máximo 2 por pulo (sem spam).
	if air_actions < 2:
		if _buf["heavy"] > 0 and moves.has("air_h"):
			_consume("heavy")
			air_actions += 1
			_start_move("air_h")
			return
		if _buf["medium"] > 0 and moves.has("air_m"):
			_consume("medium")
			air_actions += 1
			_start_move("air_m")
			return
	if _buf["light"] > 0 and moves.has("air"):
		_consume("light")
		_start_move("air")


## Normais direcionais de solo: agachado+pesado = rasteira (derruba); frente+pesado = lançador (abre combos aéreos).
func _ground_heavy(ax: int) -> String:
	if crouching and moves.has("sweep"):
		return "sweep"
	if ax != 0 and ax == facing and moves.has("fwd_h"):
		return "fwd_h"
	return "heavy"


## agachado+médio = baixo médio; frente+médio = avanço (supera defesa agachada: "overhead").
func _ground_medium(ax: int) -> String:
	if crouching and moves.has("low_m"):
		return "low_m"
	if ax != 0 and ax == facing and moves.has("fwd_m"):
		return "fwd_m"
	return "medium"


## Normais direcionais herdam a permissão de cancel da categoria (fwd_m/air_m -> medium; fwd_h/sweep/air_h -> heavy).
func _cancel_alias(t: String) -> String:
	match t:
		"fwd_m", "air_m": return "medium"
		"fwd_h", "sweep", "air_h": return "heavy"
	return t


func _is_air_move() -> bool:
	return move_name.begins_with("air") or bool(move.get("air_move", false))


func _start_move(name: String) -> void:
	if not name.begins_with("ult"):
		move_hist.append(name)
		if move_hist.size() > 8:
			move_hist.pop_front()
	move_name = name
	move = moves[name]
	move_frame = 0
	move_has_hit = false
	move_was_blocked = false
	if bool(move.get("purge", false)):
		purge()
	if not name.begins_with("air") and not move.get("air_move", false):
		vx = 0.0
	if move.has("v_set"):
		vx = float(facing) * float(move["v_set"][0])
		vy = float(move["v_set"][1])
		y = maxf(y, 0.001)
	_set_state(S.ATTACK)


func _tick_attack(inp: Dictionary) -> void:
	move_frame += 1
	var adv: Dictionary = move.get("adv", {})
	if not adv.is_empty() and is_grounded():
		vx = float(facing) * float(adv["vx"]) if (move_frame >= int(adv["from"]) and move_frame <= int(adv["to"])) else 0.0
	# Cancel em golpes que conectaram (hit ou block), a partir da fase ativa.
	if move_has_hit and move_frame > int(move["startup"]):
		var cancels: Array = move.get("cancels", [])
		for b in ["ult", "special", "heavy", "medium", "light", "grab"]:
			if _buf[b] > 0:
				var target := ""
				match b:
					"light": target = "air" if not is_grounded() else ("low" if crouching else "light")
					"medium": target = ("air_m" if not is_grounded() else _ground_medium(int(inp.get("x", 0))))
					"heavy": target = ("air_h" if not is_grounded() else _ground_heavy(int(inp.get("x", 0))))
					"special": target = _special_for(int(inp.get("x", 0)) if move.get("dir_cancel", false) else 0, crouching)
					_: target = b
				var ok_cancel: bool = target in cancels or _cancel_alias(target) in cancels or (b == "special" and "special" in cancels)   # "special" nos dados = qualquer especial do kit
				if target != "" and ok_cancel and moves.has(target) and can_pay(moves[target]):
					_consume(b)
					_pay(moves[target])
					_start_move(target)
					return
	# Cancel em pulo (opt-in por golpe, "jump_cancel"): conectou + cima => pula e segue com aéreos (combos aéreos)
	if move_has_hit and move.get("jump_cancel", false) and is_grounded() and bool(inp.get("up", false)) and move_frame > int(move["startup"]):
		move = {}
		move_name = ""
		move_frame = 0
		vy = float(data["jump_vy"])
		vx = float(facing) * float(data["jump_vx"]) * 0.6
		y = 0.001
		_set_state(S.JUMP)
		return
	var total: int = int(move["startup"]) + int(move["active"]) + int(move["recovery"])
	if move_frame >= total:
		_end_move()


func _end_move() -> void:
	if (move.has("cinematic") or move.has("cinematic_counter")) and not move_has_hit:
		meter = minf(100.0, meter + 60.0)   # ultimate no vazio devolve 60% do medidor
	move = {}
	move_name = ""
	move_frame = 0
	if is_grounded():
		_set_state(S.IDLE)
	else:
		_set_state(S.JUMP)


func _end_combo() -> void:
	combo_hits = 0
	wall_used = false
	combo_damage = 0
	juggle_hits = 0
	breaker_used = false


func _tick_stun() -> void:
	stun_left -= 1
	if stun_left <= 0 and is_grounded():
		_end_combo()
		crouching = false
		if kd and state == S.HITSTUN:
			kd = false
			_set_state(S.DOWN)
		else:
			_set_state(S.IDLE)


func _apply_physics() -> void:
	x += vx + knock_vx
	knock_vx *= KNOCK_DECAY
	if absf(knock_vx) < 0.001:
		knock_vx = 0.0
	if y > 0.0 or vy != 0.0:
		vy -= GRAVITY * form_mult("gravity_mult")
		y += vy
		if y <= 0.0 and vy < 0.0:
			y = 0.0
			vy = 0.0
			vx = 0.0
			air_actions = 0
			if state == S.JUMP:
				_set_state(S.IDLE)
			elif state == S.ATTACK and _is_air_move():
				_end_move()
	x = clampf(x, -STAGE_HALF, STAGE_HALF)


## Chamado pelo FightSim. Retorna "hit", "block", "parry", "armor", "absorb", "counter_ult" ou "" (nada).
func receive_hit(atk_move: Dictionary, attacker_facing: int, scale: float, atk_name := "", from_proj := false) -> String:
	if eleg_left <= 0 and elegance > 0.0:
		elegance = maxf(0.0, elegance - 25.0)   # ser atingido quebra a compostura
	if manto_left > 0 and not atk_move.has("cinematic"):
		# Manto de Dores: o dano é absorvido (guardado) e volta em onda de choque; sem stun nem empurrão
		manto_store += int(round(float(atk_move["damage"]) * scale))
		meter = minf(100.0, meter + 3.0)
		return "armor"
	if state == S.DOWN or (state == S.GETUP and state_frame < GETUP_FRAMES - GETUP_VULN) or inv_left > 0:
		return ""  # caído/levantando (ou invulnerável por quebra-combo/despertar): sem ações; duração fixa
	if str(atk_move.get("height", "")) == "grab" and tech_left > 0 and not from_proj \
			and (state in [S.IDLE, S.WALK, S.CROUCH, S.BLOCK] or (state == S.ATTACK and str(move.get("height", "")) == "grab")):
		tech_left = 0
		return "tech"
	if from_proj and state == S.DASH and awake_left > 0 and bool(data["awakening"].get("armor_proj", false)):
		hp = maxi(1, hp - int(round(float(atk_move["damage"]) * scale * 0.3)))   # super armadura contra projéteis nos dashes (Pantera da Convicção)
		return "armor"
	if state == S.ATTACK and not move.is_empty():
		var mf := move_frame
		if move.has("invuln") and mf >= int(move["invuln"][0]) and mf <= int(move["invuln"][1]):
			return ""
		if move.has("counter_cine") and mf >= int(move["counter_cine"][0]) and mf <= int(move["counter_cine"][1]) and (not from_proj or bool(move.get("counter_proj", false))) and not atk_move.has("cinematic") and not bool(move.get("counter_vs_ult", false)) and (not bool(move.get("counter_vs_grab", false)) or str(atk_move.get("height", "")) == "grab"):
			return "counter_ult"
		if from_proj and move.has("absorb") and mf >= int(move["absorb"][0]) and mf <= int(move["absorb"][1]):
			meter = minf(100.0, meter + 6.0)
			return "absorb"
		if not from_proj and move.has("parry") and mf >= int(move["parry"][0]) and mf <= int(move["parry"][1]) and atk_move.get("height", "mid") != "grab":
			meter = minf(100.0, meter + 10.0)
			return "parry"
		if move.has("armor") and mf >= int(move["armor"][0]) and mf <= int(move["armor"][1]) and atk_move.get("height", "mid") != "grab":
			var ad := int(round(float(atk_move["damage"]) * scale * 0.4))
			hp = maxi(1, hp - ad)
			meter = minf(100.0, meter + float(atk_move.get("meter", 0)) * 0.5)
			return "armor"
	# Esquiva Espectral (Varhen): bloqueio no instante exato do golpe de contato; ele se desfaz em fumaça e reaparece atrás do atacante
	if data.has("spectral") and not from_proj and spectral_cd <= 0 and held_back and guard_broken <= 0 and is_grounded() \
			and state == S.BLOCK and state_frame <= int(data["spectral"].get("win", 8)) \
			and str(atk_move.get("height", "mid")) != "grab" and not atk_move.get("unblockable", false) and not atk_move.has("cinematic"):
		spectral_cd = int(data["spectral"].get("cd", 90))
		meter = minf(100.0, meter + float(data["spectral"].get("meter", 8.0)))
		return "spectral"
	var height: String = atk_move.get("height", "mid")
	var can_block: bool = held_back and guard_broken <= 0 and is_grounded() \
		and state in [S.IDLE, S.WALK, S.CROUCH, S.BLOCK, S.BLOCKSTUN] \
		and height != "grab" and not atk_move.get("unblockable", false)
	if can_block:
		if height == "low" and not crouching:
			can_block = false
		elif height == "overhead" and crouching:
			can_block = false
	if can_block:
		_set_state(S.BLOCKSTUN)
		stun_left = int(atk_move["blockstun"])
		knock_vx = float(attacker_facing) * float(atk_move["knockback"]) * 0.6
		vx = 0.0
		meter = minf(100.0, meter + float(atk_move.get("meter", 0)) * 0.5)
		var chip := int(round(float(atk_move["damage"]) * float(atk_move.get("chip", 0.0))))
		if chip > 0:
			hp = maxi(1, hp - chip)
		return "block"

	var in_air: bool = y > 0.0
	var jug: bool = in_air and juggle_hits >= JUGGLE_LIMIT   # combo no ar longo demais: dano reduzido e sem novo lançamento
	var dmg := int(round(float(atk_move["damage"]) * scale * (0.5 if jug else 1.0) * (CHARGE_EXPOSED if charging else 1.0)))
	hp = maxi(0, hp - dmg)
	combo_damage += dmg
	if in_air:
		juggle_hits += 1
	last_hit_name = atk_name
	dash_kind = ""
	combo_hits += 1
	move = {}
	move_name = ""
	vx = 0.0
	knock_vx = float(attacker_facing) * float(atk_move["knockback"])
	if atk_move.get("pull", false):
		knock_vx = -float(attacker_facing) * 0.1   # Marionete Licantropa: o soldado agarra por trás e puxa o rival para perto de Razor
	meter = minf(100.0, meter + float(atk_move.get("meter", 0)) * 0.5)
	if atk_move.has("launch") and not jug:
		vy = float(atk_move["launch"])
		y = maxf(y, 0.001)
	if hp <= 0:
		_set_state(S.KO)
		stun_left = 0
	else:
		_set_state(S.HITSTUN)
		stun_left = int(atk_move["hitstun"])
		kd = (atk_name == "heavy" or atk_name == "grab" or bool(atk_move.get("kd", false))) and not atk_move.has("launch") and stun_left > KD_STUN_KEEP + 8
		if kd:
			stun_left = KD_STUN_KEEP + maxi(0, stun_left - 22) / 2
		if bool(atk_move.get("spike", false)):
			if y > 0.0:
				vy = -0.16   # spike: esmaga o rival no chão
			kd = true
			stun_left = KD_STUN_KEEP + 12
	return "hit"
