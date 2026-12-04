extends SceneTree
## Capturas reais do fluxo de telas. Uso: -- <cena> <pasta_saida>
## Cenas: menu (todas as telas do menu), fight (intro, pausa, resultado)
const MenuScene = preload("res://Game/UI/MenuScene.gd")
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var n := 0
var out := "/tmp/claude-0/flow"
var what := "menu"
var node: Node
var shots := {}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: what = a[0]
	if a.size() > 1: out = a[1]
	DirAccess.make_dir_recursive_absolute(out)
	if what == "menu":
		node = MenuScene.new()
		root.add_child(node)
	else:
		node = FightScene.new()
		node.show_intro = true
		node.cpu_cfg = [-1, 1]
		root.add_child(node)


func _physics_process(_dt: float) -> bool:
	n += 1
	if what == "menu":
		var m = node
		if n == 80: shot("1_main")
		if n == 81: m.idx["main"] = 1
		if n == 90: m.screen = "select"; m.mode = "cpu"; m.phase = 0; m.cur = 0; m.pick = [-1, -1]
		if n == 160: shot("2_select_p1")
		if n == 161: m.pick[0] = 0; m.phase = 1; m.cur = 1
		if n == 230: shot("3_select_p2")
		if n == 231: m.pick[1] = 1; m.screen = "arena"
		if n == 295: m.ui.visible = false
		if n == 299: shot("arena_preview"); m.ui.visible = true
		if n == 300: shot("4_arena")
		if n == 301: m.screen = "gallery"; m.cur = 1; m.gal_clip = 3
		if n == 380: shot("5_gallery")
		if n == 381: m.screen = "options"
		if n == 420: shot("6_options")
		if n == 421: m.screen = "controls"
		if n == 440: shot("7_controls")
		return n > 450
	var f = node
	if n == 10: f.intro_card = {}
	for k in [30, 100, 170, 195]:
		if n == k: shot("intro_%d" % k)
	if n == 260:
		f.pause_open = true
	if n == 270: shot("pause")
	if n == 271:
		f.pause_open = false
		f.wins = [1, 0]
		f.sim.f[1].hp = 0
	if n == 271 + 175 + 120: shot("ko_won_round")
	if n == 271 + 175 + 160: shot("result_a")
	if n == 271 + 175 + 260: shot("result_b")
	return n > 271 + 175 + 270


func shot(nm: String) -> void:
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, nm])
