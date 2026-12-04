extends SceneTree
## Captura de tela para verificação visual: xvfb-run -a godot --path . --rendering-driver opengl3 -s Tests/screenshot.gd -- <saida.png>
var main
var n := 0
var out := "/tmp/claude-0/shot.png"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	main = load(OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "res://Game/Core/Main.tscn").instantiate()
	root.add_child(main)

func _press(a: String) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = true
	Input.parse_input_event(e)

func _process(_d: float) -> bool:
	n += 1
	if n == 3 and OS.get_environment("NOHUD") != "":
		for c in main.get_children():
			if c is CanvasLayer: c.visible = false
	if n == 125:
		main.sim.f[0].x = -0.7
		main.sim.f[1].x = 0.7
	if n == 131: _press("p1_light")
	if n == 141: _press("p1_heavy")
	if n == 150:
		root.get_viewport().get_texture().get_image().save_png(out)
		quit(0)
	return false
