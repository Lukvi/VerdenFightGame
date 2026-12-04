extends SceneTree
## Captura todas as telas do menu. godot --path . -s Tests/menu_shots.gd -- <dir> [telas separadas por vírgula]
const MenuScene = preload("res://Game/UI/MenuScene.gd")
var m
var n := 0
var dir := "/tmp"
var screens := ["main", "modes", "select", "arena", "versus", "gallery", "options", "controls"]
var si := -1
var wait := 0
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		if a.size() > 1: screens = a[1].split(",")
		m = MenuScene.new(); root.add_child(m)
	if n < 60: return false
	wait += 1
	if si >= 0 and wait == 70:
		root.get_texture().get_image().save_png("%s/m_%s.png" % [dir, screens[si]])
	if si < 0 or wait > 70:
		si += 1
		wait = 0
		if si >= screens.size(): return true
		if si > 0 or screens[0] != "main":
			if screens[si] == "select": m.mode = "cpu"
			m.go(screens[si])
	return false
