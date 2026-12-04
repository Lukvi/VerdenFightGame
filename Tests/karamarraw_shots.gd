extends SceneTree
## Capturas de Karamarraw: normal, rajada de areia e onda. godot --path . -s Tests/karamarraw_shots.gd -- <dir> [intro]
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
		f.ids = ["marie", "trinity"]; f.mode = "versus"; f.arena_id = "karamarraw"; f.cpu_cfg = [-1, -1]; f.show_intro = false
		root.add_child(f)
	if n == 40:
		root.get_texture().get_image().save_png(dir + "/kar_normal.png")
		f.arena.module.gust = 0.5
		f.arena.module.wave = 0.45
		f.arena.module.gust_next = 99.0
	if n == 46:
		root.get_texture().get_image().save_png(dir + "/kar_eventos.png")
		return true
	return false
