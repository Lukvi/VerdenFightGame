extends SceneTree
## Captura real da transição entre rounds (render completo). -- <dir> <vencedor> <derrotado>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
const FighterLogic = preload("res://Game/Combat/FighterLogic.gd")
var f = null
var n := 0
var dir := "/tmp"
var shots := {}
var NEUTRAL := {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false, "form_a": false, "form_b": false}
func _shot(k: String) -> void:
	if shots.has(k): return
	shots[k] = true
	root.get_texture().get_image().save_png("%s/rt_%s.png" % [dir, k]); print("shot ", k, " frame ", f.age)
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		dir = a[0]
		f = FightScene.new()
		f.ids = [a[1], a[2]]
		f.mode = "versus"; f.arena_id = "cemetery"; f.cpu_cfg = [-1, -1]
		f.scripted = func(_p): return NEUTRAL
		f.show_intro = false
		root.add_child(f)
		return false
	if n == 20:
		f.intro = 0
		f.sim.f[0].x = 0.5
		f.sim.f[1].x = 3.2
		f.sim.f[1].hp = 0
		f.sim.f[1]._set_state(FighterLogic.S.KO)
		f.sim.winner = 0
		f.after = f.END_FRAMES - 1
		return false
	if f.rt != null:
		var ph: String = f.rt.phase
		var t: int = f.rt.t
		if ph == "hold" and t == 6: _shot("1_hold")
		if ph == "getup" and t == int(f.rt.cfg[1]["getup_delay"]) + int(f.rt.cfg[1]["getup_frames"]) / 2: _shot("2_getup")
		if ph == "walk" and t == 55: _shot("3_walk")
		if ph == "prep" and t == 30: _shot("4_prep")
	if shots.size() >= 4 and f.rt == null:
		return true
	if n > 1200: return true
	return false
