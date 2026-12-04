extends SceneTree
## Capturas das telas da Torre: menu principal, cartão entre lutas e final. godot --path . -s Tests/tower_shots.gd -- <dir>
const TowerRun = preload("res://Game/Modes/TowerRun.gd")
const TowerCard = preload("res://Game/UI/TowerCard.gd")
const MenuScene = preload("res://Game/UI/MenuScene.gd")
var n := 0
var dir := "/tmp"
var m
var c
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		m = MenuScene.new(); root.add_child(m)
	if n == 90:
		root.get_texture().get_image().save_png(dir + "/t_menu.png")
		m.queue_free()
		var f := FileAccess.get_file_as_string("res://Game/Data/Roster.json")
		var ro := {}
		for r in JSON.parse_string(f)["fighters"]: ro[r["id"]] = r
		var t = TowerRun.create("trinity", ["cemetery"])
		t.step = 2; t.continues = 1
		c = TowerCard.new(); c.run = t; c.roster = ro; root.add_child(c)
	if n == 150:
		root.get_texture().get_image().save_png(dir + "/t_pre.png")
		c.run.step = 6
	if n == 160:
		root.get_texture().get_image().save_png(dir + "/t_final.png")
		c.kind = "ending"; c.tt = 0.0
	if n == 230:
		root.get_texture().get_image().save_png(dir + "/t_end.png")
		return true
	return false
