extends SceneTree
## Captura real das formas do Caesar em luta. Uso: -- <oponente> <pasta>   (P1 = Caesar)
var scene
var n := 0
var a: Array
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[1])
	scene = (load("res://Game/Core/Main.tscn") as PackedScene).instantiate()
	scene.ids = ["caesar", a[0]]
	root.add_child(scene)
	scene.scripted = Callable(self, "_in")
func _in(prefix: String) -> Dictionary:
	var d := {"x": 0}
	if prefix != "p1": return d
	if n == 150: d["form_a"] = true                      # -> Pantera
	if n >= 160 and n < 190: d["x"] = 1                  # corre
	if n == 195 or n == 235: d["light"] = true
	if n == 245: d["heavy"] = true
	if n == 270: d["form_b"] = true                      # -> Ave (direto)
	if n == 300: d["up"] = true
	if n >= 330 and n <= 332: d["special"] = true        # Vendaval
	if n == 380: d["form_b"] = true                      # volta humano
	return d
func _physics_process(_dt: float) -> bool:
	n += 1
	if n == 140:
		scene.sim.f[0].x = -1.4; scene.sim.f[1].x = 1.4
		scene.sim.f[0].meter = 100.0
	if n in [158, 175, 200, 240, 252, 285, 305, 340, 375, 400]:
		root.get_viewport().get_texture().get_image().save_png("%s/ff_%03d.png" % [a[1], n])
	return n > 405
