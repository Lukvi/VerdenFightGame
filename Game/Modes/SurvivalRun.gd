extends RefCounted
## Modo Sobrevivência: lógica pura (sem cena). Lutas em sequência sem fim contra a CPU; uma vida só.
## A vida restante passa para a luta seguinte com uma recuperação parcial; a dificuldade sobe com as vitórias.
## [O] Modo original do jogo, sem canon associado.
const HEAL := 0.30        ## fração da vida máxima recuperada entre lutas
const MIN_START := 0.45   ## vida mínima ao começar a luta seguinte (evita luta já perdida)

var player := ""
var pool: Array = []      ## adversários possíveis (todos menos o jogador)
var arena_ids: Array = []
var seed := 1
var wins := 0
var carry := 1.0          ## fração de vida com que a próxima luta começa
var over := false
var queue: Array = []
var current := ""
var last_arena := ""


static func create(player_id: String, roster_ids: Array, arenas: Array, seed_p := 1) -> RefCounted:
	var s = load("res://Game/Modes/SurvivalRun.gd").new()
	s.player = player_id
	for id in roster_ids:
		if String(id) != player_id:
			s.pool.append(String(id))
	s.arena_ids = arenas.duplicate()
	s.seed = seed_p
	s._next()
	return s


func _refill() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919 + wins * 31 + 11
	var a := pool.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]; a[i] = a[j]; a[j] = t
	if not a.is_empty() and a[0] == current and a.size() > 1:   # não repete o mesmo adversário em seguida
		var t2 = a[0]; a[0] = a[a.size() - 1]; a[a.size() - 1] = t2
	queue = a


func _next() -> void:
	if queue.is_empty():
		_refill()
	current = String(queue.pop_front())


func opponent() -> String:
	return current


## 0 fácil, 1 normal, 2 difícil — sobe com as vitórias.
func ai_level() -> int:
	return 0 if wins < 2 else (1 if wins < 6 else 2)


func arena() -> String:
	if arena_ids.is_empty():
		return "cemetery"
	return String(arena_ids[(wins * 5 + seed + player.length()) % arena_ids.size()])


## Pontuação: vitórias pesam mais; é só para ordenar corridas (o recorde guardado é o número de vitórias).
func label() -> String:
	return "SEQUÊNCIA %d" % wins


## frac_left: vida restante do jogador ao fim da luta (0..1). Retorna "next" ou "over".
func report(player_won: bool, frac_left := 0.0) -> String:
	if not player_won:
		over = true
		return "over"
	wins += 1
	carry = clampf(maxf(frac_left + HEAL, MIN_START), 0.0, 1.0)
	_next()
	return "next"
