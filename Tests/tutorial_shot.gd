extends SceneTree
## Captura do tutorial (menu + cartão). godot --path . -s Tests/tutorial_shot.gd -- <dir>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
const MenuScene = preload("res://Game/UI/MenuScene.gd")
var f
var m
var n := 0
var dir := "/tmp"
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		m = MenuScene.new(); root.add_child(m)
	if n == 80:
		root.get_texture().get_image().save_png(dir + "/tu_menu.png")
		m.queue_free()
		f = FightScene.new()
		f.ids = ["dan", "hethepheres"]; f.mode = "training"; f.arena_id = "cemetery"; f.cpu_cfg = [-1, -1]; f.tutorial_on = true
		root.add_child(f)
	if n == 200:
		f.tutorial.idx = 3
		f.tutorial.progress = 1.0
	if n == 260:
		root.get_texture().get_image().save_png(dir + "/tu_card.png")
		return true
	return false
