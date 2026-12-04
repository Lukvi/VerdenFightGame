extends SceneTree
## Captura real: provocação com legenda, reação (ult) e resultado com linha de derrota. -- <dir> <0 provocação | 1 ult | 2 resultado> <p1> <p2>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f = null
var n := 0
var dir := "/tmp"
var stage := 0
var NEUTRAL := {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false, "form_a": false, "form_b": false}
func shot(k: String) -> void:
	root.get_texture().get_image().save_png("%s/ps_%s.png" % [dir, k]); print("shot ", k)
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		stage = int(a[1]) if a.size() > 1 else 0
		f = FightScene.new()
		f.ids = [a[2] if a.size() > 2 else "marie", a[3] if a.size() > 3 else "trinity"]
		f.mode = "versus"; f.arena_id = "cemetery"; f.cpu_cfg = [-1, -1]
		f.scripted = func(_p): return NEUTRAL
		f.show_intro = false
		root.add_child(f)
		return false
	if n == 20:
		f.intro = 0
		if stage == 0:
			Input.action_press("p1_taunt")
		elif stage == 1:
			f.sim.f[0].meter = 100000
			f._say(0, "ult", true)
		elif stage == 2:
			f.wins = [1, 0]; f.sim.winner = 0; f.sim.f[1].hp = 0; f._end_round()
	if n == 22 and stage == 0:
		Input.action_release("p1_taunt")
	if n == 45:
		shot("taunt" if stage == 0 else ("ult" if stage == 1 else "result")); return true
	return false
