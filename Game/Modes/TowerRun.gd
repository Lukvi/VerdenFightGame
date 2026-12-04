extends RefCounted
## Modo Torre: lógica pura (sem cena). Uma sequência de 7 lutas contra os outros lutadores, dificuldade crescente.
## Dados em Game/Data/Tower.json. O App usa esta classe para decidir o próximo adversário, arena e nível da IA.
const DATA_PATH := "res://Game/Data/Tower.json"

var player := ""
var ladder: Array = []
var levels: Array = [0, 0, 1, 1, 1, 2, 2]
var ending := {"title": "", "text": ""}
var step := 0            ## índice da luta atual (0..ladder.size()-1)
var continues := 0
var finished := false
var arena_ids: Array = []


static func load_data() -> Dictionary:
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


static func create(player_id: String, arenas: Array, data := {}) -> RefCounted:
	var t = load("res://Game/Modes/TowerRun.gd").new()
	var d: Dictionary = data if not data.is_empty() else load_data()
	t.player = player_id
	var fd: Dictionary = d.get("fighters", {}).get(player_id, {})
	t.ladder = (fd.get("ladder", []) as Array).duplicate()
	t.ending = (fd.get("ending", t.ending) as Dictionary).duplicate()
	t.levels = (d.get("levels", t.levels) as Array).duplicate()
	t.arena_ids = arenas.duplicate()
	return t


func total() -> int:
	return ladder.size()


func opponent() -> String:
	return String(ladder[step]) if step < ladder.size() else ""


func ai_level() -> int:
	return int(levels[mini(step, levels.size() - 1)]) if not levels.is_empty() else 1


func arena() -> String:
	if arena_ids.is_empty():
		return "cemetery"
	return String(arena_ids[(step * 3 + player.length()) % arena_ids.size()])


func is_last() -> bool:
	return step == ladder.size() - 1


## Resultado da luta atual. Vitória avança; derrota repete a mesma luta (conta um continue).
func report(player_won: bool) -> String:
	if player_won:
		if is_last():
			finished = true
			return "ending"
		step += 1
		return "next"
	continues += 1
	return "retry"
