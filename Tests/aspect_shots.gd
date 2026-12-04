extends SceneTree
## Captura menu (seleção) e luta em qualquer proporção. Uso: --resolution WxH -- <pasta> <tag>
## Valida que a janela inteira é usada sem distorção (HUD/menus centralizados, câmera preserva largura).
var n := 0
var a: Array
var scene
var m
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	if a.size() > 2 and a[2] == "menu":
		m = load("res://Game/UI/MenuScene.gd").new()
		root.add_child(m)
	else:
		scene = (load("res://Game/Core/Main.tscn") as PackedScene).instantiate()
		scene.ids = ["hethepheres", "dan"]
		root.add_child(scene)
func _physics_process(_dt: float) -> bool:
	n += 1
	if m == null:
		if n == 330: root.get_viewport().get_texture().get_image().save_png("%s/%s_fight.png" % [a[0], a[1]])
		return n > 332
	if n == 10: m.screen = "select"; m.mode = "cpu"; m.phase = 0; m.cur = 0; m.pick = [-1, -1]
	if n == 60: root.get_viewport().get_texture().get_image().save_png("%s/%s_menu.png" % [a[0], a[1]])
	return n > 62
