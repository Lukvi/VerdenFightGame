extends SceneTree
## Partida CPU x CPU completa (até o fim da luta ou 5400 quadros) para cada lutador, contra um adversário rotativo. Falha se algum SCRIPT ERROR aparecer no log (verificado pelo script de shell) ou a luta não avançar.
## godot --headless --path . -s Tests/char_smoke_test.gd -- <id>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
var id := "trinity"
var foe := "dan"
var limit := 5400
var prev_hp := [0, 0]
var dealt := [0, 0]      ## dano causado por cada lado (soma das quedas de vida do adversário)
var best_combo := [0, 0]
var evc := {}
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: id = a[0]
		if a.size() > 1: foe = a[1]
		if a.size() > 2: limit = int(a[2])
		f = FightScene.new()
		f.ids = [id, foe]
		f.mode = "versus"
		f.arena_id = "cemetery"
		f.cpu_cfg = [2, 2]
		f.show_intro = false
		root.add_child(f)
	if f != null and f.sim != null:
		for ev in f.sim.last_events:
			var key := "%s:%d:%s" % [ev["type"], int(ev["attacker"]), String(ev["move"]).left(14)]
			evc[key] = int(evc.get(key, 0)) + 1
		for i in 2:
			var h: int = f.sim.f[i].hp
			if n > 2 and prev_hp[i] > 0 and h < prev_hp[i]:
				dealt[1 - i] += prev_hp[i] - h
			prev_hp[i] = h
			best_combo[1 - i] = maxi(best_combo[1 - i], int(f.sim.f[i].combo_damage))
	if n % 600 == 0 and OS.get_cmdline_user_args().size() < 4:
		print("  quadro %d  hp %d/%d  hitstop %d" % [n, f.sim.f[0].hp, f.sim.f[1].hp, f.hitstop])
	if (f != null and not f.result.is_empty()) or n > limit:
		print("AUDIT %s %s wins=%d-%d frames=%d dealt=%d-%d combo=%d-%d over=%s" % [id, foe, f.wins[0], f.wins[1], n, dealt[0], dealt[1], best_combo[0], best_combo[1], str(f.match_over)])
		if OS.get_cmdline_user_args().size() > 4:
			var ks: Array = evc.keys()
			ks.sort_custom(func(a, b): return int(evc[a]) > int(evc[b]))
			for k in ks.slice(0, 14):
				print("EV ", k, " ", evc[k])
		print("SMOKE %s x %s: %s em %d quadros, hp %d/%d" % [id, foe, "fim" if not f.result.is_empty() else "limite", n, f.sim.f[0].hp, f.sim.f[1].hp])
		return true
	return false
