extends SceneTree
## Partidas completas CPU x CPU (várias duplas): cada round termina em transição física e o seguinte começa correto; a partida acaba.
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
const PAIRS := [["marie", "razor"], ["dan", "caesar"], ["lena", "hethepheres"], ["penelope", "trinity"]]
var ok := 0
var bad := 0
var f = null
var n := 0
var pi := 0
var single := true
var prev_ph := "-"
var rounds_seen := 0
var last_round := 0
var started_ok := 0
var rt_frames := 0
var t_cap := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)
func _spawn() -> void:
	f = FightScene.new()
	f.ids = PAIRS[pi]; f.mode = "versus"; f.arena_id = "yettus"; f.arena_variant = "noite"; f.cpu_cfg = [1, 1]
	f.show_intro = false
	root.add_child(f)
	last_round = 1
	rounds_seen = 0
	started_ok = 0
	rt_frames = 0
	t_cap = 0
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		Engine.time_scale = 12.0
		var a := OS.get_cmdline_user_args()
		pi = int(a[0]) if a.size() > 0 else 0
		_spawn()
		return false
	if f == null:
		return false
	t_cap += 1
	var ph: String = f.rt.phase if f.rt != null else "-"
	if ph != prev_ph:
		print("age=%d round=%d rt=%s winner=%d wins=%s" % [f.age, f.round_no, ph, f.sim.winner, str(f.wins)])
		prev_ph = ph
	if f.rt != null:
		rt_frames += 1
	if f.round_no != last_round and f.rt == null and f.intro > 0:
		last_round = f.round_no
		rounds_seen += 1
		if absf(f.sim.f[0].x + 2.0) < 0.01 and absf(f.sim.f[1].x - 2.0) < 0.01 and f.sim.winner == -1:
			started_ok += 1
	if f.match_over or f.age > 30000:
		check(f.match_over, "%s x %s: a partida terminou" % [PAIRS[pi][0], PAIRS[pi][1]])
		check(rounds_seen >= 1 and started_ok == rounds_seen, "%s x %s: %d rounds seguintes começaram nas posições corretas (%d)" % [PAIRS[pi][0], PAIRS[pi][1], rounds_seen, started_ok])
		check(rounds_seen == 0 or rt_frames > 100, "transição durou o suficiente (%d quadros)" % rt_frames)
		check(f.wins[0] >= 2 or f.wins[1] >= 2, "placar final válido %s" % str(f.wins))
		print("diag: cine=%s slow=%d hs=%d round=%d wins=%s rt=%s intro=%d winner=%d after=%d fin=%d" % [str(f.sim.cine != null), f.slow_left, f.hitstop, f.round_no, str(f.wins), f.rt.phase if f.rt != null else "-", f.intro, f.sim.winner, f.after, f.fin_wait])
		print("round_match_test[%d]: %d ok, %d falhas" % [pi, ok, bad])
		quit(1 if bad > 0 else 0)
		return true
	return false
