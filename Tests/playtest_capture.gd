extends SceneTree
## Partida roteirizada (entradas simuladas) com capturas: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s Tests/playtest_capture.gd -- <pasta>
var main
var n := 0
var out := "/tmp/claude-0/play"
## quadro -> [acao, pressionado]
var script_ := {}
var shots := {}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://Game/Core/Main.tscn").instantiate()
	root.add_child(main)
	# P1 anda, ataca; P2 bloqueia, é atingido, pula, etc.
	for f in range(125, 150): _hold(f, "p1_right")
	_tap(152, "p1_light"); _tap(165, "p1_heavy")
	_tap(200, "p2_light")
	for f in range(240, 250): _hold(f, "p2_left")
	_tap(244, "p1_light")
	_tap(300, "p1_up"); _tap(310, "p1_light")
	_tap(360, "p1_grab")
	for f in range(400, 520, 1):
		if f % 20 == 0: _tap(f, "p1_light")
		if f % 30 == 0: _tap(f, "p1_heavy")
	shots = {146: "walk", 158: "light", 172: "heavy", 204: "p2_light", 246: "block", 306: "jump", 312: "air", 364: "grab", 600: "ko", 700: "win"}


func _hold(f: int, act: String) -> void:
	script_[f] = script_.get(f, []) + [[act, true]]


func _tap(f: int, act: String) -> void:
	script_[f] = script_.get(f, []) + [[act, true]]
	script_[f + 3] = script_.get(f + 3, []) + [[act, false]]


func _process(_d: float) -> bool:
	n += 1
	if script_.has(n):
		for e in script_[n]:
			var ev := InputEventAction.new()
			ev.action = e[0]
			ev.pressed = e[1]
			Input.parse_input_event(ev)
	if n == 245:
		pass
	if shots.has(n):
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shots[n]])
	if n > 700:
		quit(0)
	return false
