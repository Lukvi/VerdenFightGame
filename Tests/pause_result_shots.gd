extends SceneTree
## Captura pausa e tela de resultado. godot ... -s Tests/pause_result_shots.gd -- <dir>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
var dir := "/tmp"
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		f = FightScene.new()
		f.ids = ["trinity", "marie"]
		f.mode = "versus"
		f.arena_id = "cemetery"
		f.cpu_cfg = [2, 2]
		root.add_child(f)
	if n == 400:
		f.pause_open = true
	if n == 430:
		root.get_texture().get_image().save_png("%s/pause.png" % dir)
		f.pause_sub = true
	if n == 460:
		root.get_texture().get_image().save_png("%s/pause_audio.png" % dir)
		f.pause_open = false; f.pause_sub = false
	if n > 430 and f.result.is_empty() and n % 60 == 0:
		f.sim.f[1].hp = 0
	if not f.result.is_empty() and float(f.result["t"]) > 300.0:
		root.get_texture().get_image().save_png("%s/result.png" % dir)
		return true
	if n > 4000: return true
	return false
