extends SceneTree
## Fluxo real: App → menu → (carregamento) → luta com intro. Uso: -- <p1> <p2> <pasta> [passo]
var app
var n := 0
var a: Array
var step := 40
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[2])
	if a.size() > 3: step = int(a[3])
	app = (load("res://Game/Core/App.tscn") as PackedScene).instantiate()
	root.add_child(app)
func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 20:
		app.cur.start_fight.emit({"ids": [a[0], a[1]], "mode": "versus", "arena": "cemetery", "cpu": [-1, -1], "pick": [0, 1], "ui_mode": "versus"})
	if n > 30 and (n - 30) % step == 0:
		root.get_viewport().get_texture().get_image().save_png("%s/s_%04d.png" % [a[2], n])
		var fs = app.cur
		if fs != null and "intro" in fs:
			print("LOGI ", n, " intro=", fs.intro, " var=", fs.views[0].clip, "/", fs.views[1].clip)
	return n > 400
