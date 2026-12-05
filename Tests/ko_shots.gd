extends SceneTree
## Capturas do momento de KO (câmera lenta + aproximação). godot -s Tests/ko_shots.gd -- <dir>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
var ko_at := -1
var dir := "/tmp"
const REL := [4, 14, 30, 60, 100, 160]
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		f = FightScene.new()
		f.ids = ["trinity", "dan"]; f.mode = "versus"; f.arena_id = "cemetery"; f.cpu_cfg = [-1, -1]; f.show_intro = false
		root.add_child(f)
	if n == 90:
		f.sim.f[1].hp = 0
	if ko_at < 0 and f != null and f.sim != null and f.sim.winner != -1:
		ko_at = n
		print("KO no quadro ", n, " ko_played ", f.ko_played, " slow ", f.slow_left)
	if ko_at >= 0 and (n - ko_at) in REL:
		root.get_texture().get_image().save_png("%s/ko_%d.png" % [dir, REL.find(n - ko_at)])
	return ko_at >= 0 and n - ko_at > REL[-1]
