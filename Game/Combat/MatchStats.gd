extends RefCounted
## Conta o que aconteceu na partida (por lutador) a partir dos eventos da sim, para perfil, conquistas e pontuação do desafio.
var n := [{}, {}]
var frames := 0
var rounds := [0, 0]


func _init() -> void:
	for i in 2:
		n[i] = {"perfect_dodge": 0, "clash": 0, "ult_clash": 0, "wall_splat": 0, "ults": 0, "finishers": 0, "flawless_rounds": 0, "comebacks": 0, "damage": 0}


func tick() -> void:
	frames += 1


func event(ev: Dictionary) -> void:
	var t := String(ev["type"])
	var a := int(ev["attacker"])
	match t:
		"perfect_dodge", "wall_splat", "ult_start":
			n[a]["ults" if t == "ult_start" else t] += 1
		"clash", "ult_clash":
			for i in 2:
				n[i][t] += 1
	if t not in ["perfect_dodge", "clash", "ult_clash", "spawn", "parry", "absorb", "armor", "ult_start", "ult_choice", "ult_cancel", "bond"] and int(ev["damage"]) > 0 and a in [0, 1]:
		n[a]["damage"] += int(ev["damage"])


## Fim de round: winner 0/1 (ou 2 empate). hp/max do vencedor decidem impecável e virada.
func round_end(sim, winner: int, finisher: bool) -> void:
	if winner not in [0, 1]:
		return
	rounds[winner] += 1
	var w = sim.f[winner]
	if w.hp >= w.max_hp:
		n[winner]["flawless_rounds"] += 1
	elif w.hp > 0 and float(w.hp) / float(w.max_hp) < 0.15:
		n[winner]["comebacks"] += 1
	if finisher:
		n[winner]["finishers"] += 1


## Resumo do ponto de vista de um lutador (o jogador).
func summary(me: int, max_combo: int) -> Dictionary:
	var s: Dictionary = (n[me] as Dictionary).duplicate()
	s["max_combo"] = max_combo
	s["rounds_won"] = rounds[me]
	s["rounds_lost"] = rounds[1 - me]
	s["frames"] = frames
	return s
