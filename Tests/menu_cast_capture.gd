extends SceneTree
## Captura da seleção de personagens para cada id do roster. Uso: -- <pasta>
const MenuScene = preload("res://Game/UI/MenuScene.gd")
var n := 0
var m
var out := "/tmp/claude-0/castsel"
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	m = MenuScene.new(); root.add_child(m)
func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 40:
		m.screen = "select"; m.mode = "cpu"; m.phase = 0; m.cur = 0; m.pick = [-1, -1]
	for i in m.roster.size():
		if n == 100 + i * 60:
			m.cur = i
		if n == 150 + i * 60:
			root.get_viewport().get_texture().get_image().save_png("%s/sel_%s.png" % [out, m.roster[i]["id"]])
	return n > 150 + m.roster.size() * 60
