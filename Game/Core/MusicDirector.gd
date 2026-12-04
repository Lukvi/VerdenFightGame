extends RefCounted
## Música dinâmica: escolhe a trilha (situação > personagem > arena > padrão, ignorando arquivos ausentes) e a camada de intensidade
## (calma/tensa/clímax/ultimate) a partir do estado da luta. Sem trilhas extras, a intensidade atua no andamento e no volume da faixa atual.
const DATA_PATH := "res://Game/Data/Music.json"
const MUSIC_DIR := "res://Assets/Music/"
var cfg: Dictionary = {}
var level := "calm"


func _init() -> void:
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f != null:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			cfg = d


static func track_exists(name: String) -> bool:
	return name != "" and FileAccess.file_exists(MUSIC_DIR + name + ".mp3")


## Situação a partir da sim: "ult" (cena), "climax" (vida <20% ou <10s), "tense" (vida <45%), senão "calm".
func situation(sim) -> String:
	if sim.cine != null:
		return "ult"
	var low := 1.0
	for i in 2:
		low = minf(low, float(sim.f[i].hp) / float(sim.f[i].max_hp))
	if low < 0.20 or (sim.frames_left < 600 and sim.frames_left > 0):
		return "climax"
	if low < 0.45:
		return "tense"
	return "calm"


## Trilha: situação (se houver arquivo) > personagem > arena > padrão.
func track_for(arena_id: String, p1: String, sit: String, exists := Callable()) -> String:
	var ex: Callable = exists if exists.is_valid() else Callable(self, "_exists")
	var s: String = String(cfg.get("situations", {}).get(sit, ""))
	if s != "" and ex.call(s):
		return s
	var c: String = String(cfg.get("characters", {}).get(p1, ""))
	if c != "" and ex.call(c):
		return c
	var a: String = String(cfg.get("arenas", {}).get(arena_id, ""))
	if a != "" and ex.call(a):
		return a
	return String(cfg.get("default", "fight"))


func _exists(n: String) -> bool:
	return track_exists(n)


func layer(sit: String) -> Dictionary:
	return cfg.get("layers", {}).get(sit, {"pitch": 1.0, "db": 0.0})
