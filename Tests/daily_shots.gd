extends SceneTree
## Captura real: partida do desafio diário (modificadores) e cartão de resultado. -- <dir> <0 toast | 1 resultado>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f = null
var n := 0
var dir := "/tmp"
var stage := 0
var NEUTRAL := {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false, "form_a": false, "form_b": false}
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		stage = int(a[1]) if a.size() > 1 else 0
		f = FightScene.new()
		f.ids = ["marie", "penelope"]; f.mode = "versus"; f.arena_id = "cemetery"; f.cpu_cfg = [-1, -1]
		f.mutator_ids = ["glass", "vampire"]
		f.daily = {"date": "2026-11-22", "cpu_level": 2}
		f.scripted = func(_p): return NEUTRAL
		root.add_child(f)
		return false
	if stage == 0 and n == 20:
		root.get_texture().get_image().save_png("%s/dl_toast.png" % dir); print("shot toast")
		return true
	if stage == 1:
		if n == 5:
			f.wins = [1, 0]
			f.sim.winner = 0
			f.sim.f[1].hp = 0
			f._end_round()
		if n == 90:
			root.get_texture().get_image().save_png("%s/dl_result.png" % dir); print("shot result")
			return true
	return false
