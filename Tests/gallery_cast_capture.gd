extends SceneTree
## Galeria: todos os clipes de um personagem do roster. Uso: -- <id> <pasta>
const MenuScene = preload("res://Game/UI/MenuScene.gd")
var n := 0
var m
var a: Array
var ci := 0
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	m = MenuScene.new(); root.add_child(m)
func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 30:
		m.screen = "gallery"; m.gal_freeze = true; m.gal_spin = 0.0
		for i in m.roster.size():
			if m.roster[i]["id"] == a[0]: m.cur = i
	if n >= 40 and (n - 40) % 12 == 0:
		ci = (n - 40) / 12
		if ci >= m.CLIP_LIST.size(): return true
		m.gal_clip = ci; m.gal_prog = 0.5
	if n >= 40 and (n - 40) % 12 == 8:
		var ci2 := (n - 40) / 12
		root.get_viewport().get_texture().get_image().save_png("%s/g_%02d_%s.png" % [a[1], ci2, m.CLIP_LIST[ci2]])
	return false
