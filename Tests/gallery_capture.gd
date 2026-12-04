extends SceneTree
## Captura cada animação de cada personagem pelo mesmo caminho do jogo (ShowFighter = CharacterModel + AnimLibrary). Uso: -- <pasta> [clipes separados por vírgula]
const MenuScene = preload("res://Game/UI/MenuScene.gd")
var m
var n := 0
var out := "/tmp/claude-0/gal"
var jobs: Array = []
var ji := 0
var clips: Array = []

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	m = MenuScene.new()
	root.add_child(m)
	clips = MenuScene.CLIP_LIST
	if a.size() > 1: clips = Array(a[1].split(","))
	for c in 2:
		for k in clips:
			jobs.append([c, k])

func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 5:
		m.screen = "gallery"
		m.ui.visible = false
	if n > 5:
		var step := (n - 5) % 30
		if step == 1 and ji < jobs.size():
			var j = jobs[ji]
			m.cur = j[0]
			m.gal_clip = MenuScene.CLIP_LIST.find(j[1])
			m.gal_freeze = true
			m.gal_prog = float(OS.get_environment("PROG") if OS.get_environment("PROG") != "" else "0.6")
			m.gal_spin = float(OS.get_environment("SPIN") if OS.get_environment("SPIN") != "" else "0")
		if step == 25 and ji < jobs.size():
			var j = jobs[ji]
			root.get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, m.roster[j[0]]["id"], j[1]])
			ji += 1
	return ji >= jobs.size()
