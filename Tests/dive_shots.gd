extends SceneTree
## Captura da plongée de derrubada. godot -s Tests/dive_shots.gd -- <dir>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
const FighterLogic = preload("res://Game/Combat/FighterLogic.gd")
var f
var n := 0
var dir := "/tmp"
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		f = FightScene.new()
		f.ids = ["trinity", "dan"]; f.mode = "versus"; f.arena_id = "cemetery"; f.cpu_cfg = [-1, -1]; f.show_intro = false
		root.add_child(f)
	if n == 80:
		root.get_texture().get_image().save_png("%s/dive_0.png" % dir)
	if n == 90:
		f.sim.f[1]._set_state(FighterLogic.S.DOWN)
	if n == 100: root.get_texture().get_image().save_png("%s/dive_1.png" % dir)
	if n == 110:
		print("dive ", f.cam_dive); root.get_texture().get_image().save_png("%s/dive_2.png" % dir)
	return n > 112
