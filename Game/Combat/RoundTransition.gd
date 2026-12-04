extends RefCounted
## Transição física entre rounds: com a simulação congelada (round decidido), o derrotado se levanta e os dois lutadores
## CAMINHAM de verdade até suas posições iniciais (estados GETUP/WALK/IDLE reais, mesma velocidade de caminhada do jogo),
## sem teletransporte e sem se cruzar; depois fazem a preparação e o próximo round começa. Não toca em vida, placar,
## combos nem estatísticas. Cada lutador tem ritmo próprio (Game/Data/RoundReset.json).
const FighterLogic = preload("res://Game/Combat/FighterLogic.gd")
const FILE := "res://Game/Data/RoundReset.json"
const SPAWN := 2.0            ## posição inicial de cada lado (igual ao FightSim)
const MIN_GAP := 0.95         ## distância mínima entre os dois durante a caminhada
const HOLD_DOWN := 12         ## quadros extras no chão antes de se levantar (além do tempo do K.O.)
const HOLD_STAND := 14
const READY_WAIT := 12
const MAX_FRAMES := 900
static var _cfg := {}

var sim
var winner := -1
var phase := "hold"           ## hold | getup | walk | ready | prep | done
var t := 0
var total := 0
var down := [false, false]
var targets := [-SPAWN, SPAWN]
var swapped := false          ## o lutador 0 estava à direita: os lados se mantêm no próximo round (sem cruzar)
var got_up := [false, false]
var arrived := [false, false]
var start_at := [0, 0]
var cfg: Array = [{}, {}]
var prep_clip := ["", ""]


static func data() -> Dictionary:
	if _cfg.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if j is Dictionary:
			_cfg = j.get("chars", {})
	return _cfg


static func profile(cid: String) -> Dictionary:
	var d: Dictionary = data().get(cid, {})
	var base := {"getup_delay": 20, "getup_frames": 60, "tired_pause": 10, "win_pause": 10, "walk_mult": 1.0, "win_walk_mult": 1.0, "prep": "intro_0", "prep_frames": 50}
	for k in d:
		base[k] = d[k]
	return base


func _init(sim_, winner_: int, ids: Array) -> void:
	sim = sim_
	winner = winner_
	var left := 0 if sim.f[0].x <= sim.f[1].x else 1
	swapped = left == 1
	targets[left] = -SPAWN
	targets[1 - left] = SPAWN
	for i in 2:
		var fl = sim.f[i]
		down[i] = fl.state == FighterLogic.S.KO or fl.state == FighterLogic.S.DOWN or fl.hp <= 0
		cfg[i] = profile(String(ids[i]))
		got_up[i] = not down[i]
		fl.vx = 0.0
		fl.y = 0.0
	phase = "hold"
	t = 0


func _loser_wait() -> int:
	return HOLD_DOWN if (down[0] or down[1]) else HOLD_STAND


## Avança um quadro. Retorna true quando a transição terminou.
func tick() -> bool:
	t += 1
	total += 1
	if total > MAX_FRAMES:
		_force_end()
		return true
	match phase:
		"hold":
			if t >= _loser_wait():
				phase = "getup"
				t = 0
		"getup":
			var all := true
			for i in 2:
				if not got_up[i]:
					_getup_step(i)
					all = all and got_up[i]
			if all:
				phase = "walk"
				t = 0
				for i in 2:
					start_at[i] = int(cfg[i]["win_pause"]) if i == winner else int(cfg[i]["tired_pause"])
		"walk":
			for i in 2:
				if not arrived[i] and t >= start_at[i]:
					_walk_step(i)
				elif arrived[i]:
					_face(i)
			if arrived[0] and arrived[1]:
				phase = "ready"
				t = 0
		"ready":
			for i in 2:
				_face(i)
			if t >= READY_WAIT:
				phase = "prep"
				t = 0
				for i in 2:
					prep_clip[i] = String(cfg[i]["prep"])
		"prep":
			var need := maxi(int(cfg[0]["prep_frames"]), int(cfg[1]["prep_frames"]))
			if t >= need:
				phase = "done"
				return true
		_:
			return true
	return false


func _face(i: int) -> void:
	var fl = sim.f[i]
	var o = sim.f[1 - i]
	if absf(o.x - fl.x) > 0.01:
		fl.facing = 1 if o.x > fl.x else -1


func _getup_step(i: int) -> void:
	var fl = sim.f[i]
	var delay := int(cfg[i]["getup_delay"])
	if t < delay:
		return
	var k := t - delay
	var len := maxi(1, int(cfg[i]["getup_frames"]))
	if fl.state != FighterLogic.S.GETUP:
		fl._set_state(FighterLogic.S.GETUP)
	fl.state_frame = int(clampf(float(k) / float(len), 0.0, 0.999) * float(FighterLogic.GETUP_FRAMES))
	if k >= len:
		fl._set_state(FighterLogic.S.IDLE)
		got_up[i] = true


func _walk_step(i: int) -> void:
	var fl = sim.f[i]
	var o = sim.f[1 - i]
	_face(i)
	var dx: float = targets[i] - fl.x
	var mult := float(cfg[i]["win_walk_mult"]) if i == winner else float(cfg[i]["walk_mult"])
	var spd: float = float(fl.data["walk_speed"]) * mult
	if absf(dx) <= spd:
		fl.x = targets[i]
		fl.vx = 0.0
		if fl.state != FighterLogic.S.IDLE:
			fl._set_state(FighterLogic.S.IDLE)
		arrived[i] = true
		return
	var dir := 1.0 if dx > 0.0 else -1.0
	var nx: float = fl.x + dir * spd
	# nunca se aproxima do outro além da distância mínima (sem cruzar nem encostar); espera o outro se afastar
	if absf(nx - o.x) < MIN_GAP and absf(nx - o.x) < absf(fl.x - o.x):
		fl.vx = 0.0
		if fl.state != FighterLogic.S.IDLE:
			fl._set_state(FighterLogic.S.IDLE)
		return
	fl.x = nx
	fl.vx = dir * spd
	if fl.state != FighterLogic.S.WALK:
		fl._set_state(FighterLogic.S.WALK)


func _force_end() -> void:
	for i in 2:
		var fl = sim.f[i]
		fl.x = targets[i]
		fl.vx = 0.0
		fl._set_state(FighterLogic.S.IDLE)
	phase = "done"
