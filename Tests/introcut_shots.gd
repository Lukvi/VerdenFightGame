extends SceneTree
## Capturas da intro cinematográfica da arena. godot -s Tests/arena_intro_shots.gd -- <dir> <arena_id>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
var dir := "/tmp"
var aid := "karamarraw"
const AT := [165, 220, 290, 340]
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		if a.size() > 1: aid = a[1]
		f = FightScene.new()
		f.ids = [OS.get_environment("IA") if OS.get_environment("IA") != "" else "trinity", OS.get_environment("IB") if OS.get_environment("IB") != "" else "dan"]; f.mode = "versus"; f.arena_id = aid; f.cpu_cfg = [-1, -1]; f.show_intro = true
		root.add_child(f)
	if n in AT:
		root.get_texture().get_image().save_png("%s/%s_cut_%d.png" % [dir, aid, AT.find(n)])
		if n == AT[-1]:
			return true
	return false
