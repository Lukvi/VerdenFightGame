extends SceneTree
## Capturas reais de todas as telas do menu reformulado. Uso: -- <pasta> [tela1,tela2,...]
## Rodar com --fixed-fps 10 (cada frame avança 0.1 s: animações de entrada terminam em ~20 frames).
const MenuScene = preload("res://Game/UI/MenuScene.gd")
var out := "/tmp/claude-0/mr"
var wanted: PackedStringArray = []
var m
var n := 0
var step := 0
var jobs: Array = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	if a.size() > 1:
		wanted = a[1].split(",")
	DirAccess.make_dir_recursive_absolute(out)
	var cf := ConfigFile.new()
	cf.set_value("meta", "welcomed", true)
	cf.save("user://verden.cfg")
	m = MenuScene.new()
	root.add_child(m)
	for s in ["main", "main_sel", "modes", "select", "select2", "arena", "arena_train", "versus", "gal0", "gal1", "gal2", "gal3", "opt0", "opt1", "opt2", "opt3", "opt4"]:
		if wanted.is_empty() or s in wanted:
			jobs.append(s)


func _setup(s: String) -> void:
	m.trans = 0.0
	m.pending = ""
	m.mode = "versus"
	match s:
		"main":
			m.screen = "main"; m.idx["main"] = 0
		"main_sel":
			m.screen = "main"; m.idx["main"] = 3
		"modes":
			m.screen = "modes"; m.modes_cur = 0
		"select":
			m.screen = "select"; m.mode = "cpu"; m.phase = 0; m.cur = 5; m.pick = [-1, -1]
		"select2":
			m.screen = "select"; m.mode = "versus"; m.phase = 1; m.cur = 7; m.pick = [4, -1]
		"arena":
			m.screen = "arena"; m.mode = "cpu"; m.pick = [4, 7]
		"arena_train":
			m.screen = "arena"; m.mode = "training"; m.pick = [0, 1]
		"versus":
			m.screen = "versus"; m.mode = "cpu"; m.pick = [5, 6]; m.cpu_level = 2
		"gal0":
			m.screen = "gallery"; m.gal_tab = 0; m.cur = 6
		"gal1":
			m.screen = "gallery"; m.gal_tab = 1; m.cur = 4; m.gal_clip = 3
		"gal2":
			m.screen = "gallery"; m.gal_tab = 2
		"gal3":
			m.screen = "gallery"; m.gal_tab = 3; m.art_cur = 1
		"opt0", "opt1", "opt2", "opt3", "opt4":
			m.screen = "options"; m.opt_tab = int(s.substr(3)); m.opt_row = 0
	var keep_pick = m.pick.duplicate()
	var keep_cur: int = m.cur
	var keep_phase: int = m.phase
	m._enter(m.screen)
	m.pick = keep_pick
	m.cur = keep_cur
	m.phase = keep_phase
	m.trans = 0.0


func _process(_dt: float) -> bool:
	if step >= jobs.size():
		return true
	if n == 0:
		_setup(jobs[step])
	n += 1
	if n == 24:
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, jobs[step]])
		print("SHOT ", jobs[step])
		step += 1
		n = 0
	return false
