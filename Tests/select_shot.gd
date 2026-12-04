extends SceneTree
## Captura da seleção de personagem. Uso: -- <indice_roster> <pasta>
const MenuScene = preload("res://Game/UI/MenuScene.gd")
var n := 0
var m
var a: Array
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	m = MenuScene.new(); root.add_child(m)
func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 10: m.screen = "select"; m.mode = "cpu"; m.phase = 0; m.cur = int(a[0]); m.pick = [-1, -1]
	if n in [40, 70, 100]: root.get_viewport().get_texture().get_image().save_png("%s/sel_%d.png" % [a[1], n])
	return n > 105
