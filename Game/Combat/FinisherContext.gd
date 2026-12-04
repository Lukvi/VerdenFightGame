extends RefCounted
## Finalização contextual: lê a situação do K.O. decisivo (rival no canto, no ar ou no chão, vencedor com bônus de esquiva perfeita, sem dano,
## à beira da derrota) e decide qual das duas finalizações do personagem usar e quais selos mostrar. Só leitura: não toca a sim.
const EDGE_DIST := 0.9


static func analyze(sim, w: int) -> Dictionary:
	var win = sim.f[w]
	var los = sim.f[1 - w]
	var tags: Array = []
	var edge: bool = absf(los.x) >= sim.arena_half - EDGE_DIST
	if edge:
		tags.append("ENCURRALADO")
	if win.perfect_left > 0:
		tags.append("CONTRA-ATAQUE PERFEITO")
	if win.hp >= win.max_hp:
		tags.append("IMPECÁVEL")
	elif float(win.hp) / float(win.max_hp) < 0.15:
		tags.append("ÚLTIMO SUSPIRO")
	if los.y > 0.15:
		tags.append("NO AR")
	var pick := "neutral" if los.y > 0.15 else "down"
	return {"tags": tags, "pick": pick, "edge": edge}
