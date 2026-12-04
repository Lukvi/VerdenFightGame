extends SceneTree
## Percorre o jogo real (App) com ações de teclado injetadas: menu → seleção → arena → luta (CPU) → pausa → menu.
var n := 0
var out := "/tmp/claude-0/flow_app"
var app: Node
var plan := {}
var log: Array = []


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	app = load("res://Game/Core/App.tscn").instantiate()
	root.add_child(app)
	plan = {
		60: "nav_ok",      # JOGAR
		120: "nav_ok",     # P1 = Trinity
		180: "nav_right", 200: "nav_ok",   # P2 = Dan
		260: "nav_ok",     # arena -> luta
		700: "pause",      # pausa durante a luta
		730: "nav_down", 740: "nav_down", 750: "nav_down", 760: "nav_ok",   # Voltar ao menu
	}


func _physics_process(_dt: float) -> bool:
	n += 1
	if plan.has(n):
		var e := InputEventAction.new()
		e.action = plan[n]
		e.pressed = true
		Input.parse_input_event(e)
		var r := InputEventAction.new()
		r.action = plan[n]
		r.pressed = false
		Input.parse_input_event(r)
	for k in [50, 110, 170, 250, 300, 560, 705, 800]:
		if n == k:
			root.get_viewport().get_texture().get_image().save_png("%s/f%d.png" % [out, k])
			print("n=%d cena=%s" % [n, app.cur.get_script().resource_path.get_file()])
	return n > 820
