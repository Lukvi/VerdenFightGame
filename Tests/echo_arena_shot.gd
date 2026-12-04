extends SceneTree
## Captura da arena Câmara de Areia (intacta e com a parede rompida). godot --path . -s Tests/echo_arena_shot.gd -- <dir>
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
		f.ids = ["marie", "trinity"]; f.mode = "training"; f.arena_id = "camara_areia"; f.cpu_cfg = [-1, -1]; f.show_intro = false
		root.add_child(f)
	if n == 90:
		root.get_texture().get_image().save_png(dir + "/ea_intacta.png")
		f.arena.break_wall(0.5)
	if n == 150:
		root.get_texture().get_image().save_png(dir + "/ea_rompida.png")
		return true
	return false
