extends SceneTree
## Validação de reações do personagem <id> (p2) atacado por <atacante> (p1): hit leve, golpe pesado (queda/levantar),
## bloqueio em pé, KO e tela de vitória. Uso: -- <atacante> <id> <pasta>
var scene
var n := 0
var a: Array
const T0 := 140
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[2])
	scene = (load("res://Game/Core/Main.tscn") as PackedScene).instantiate()
	scene.ids = [a[0], a[1]]
	root.add_child(scene)
	scene.scripted = Callable(self, "_in")
func _in(prefix: String) -> Dictionary:
	var d := {"x": 0}
	var f := n - T0
	if prefix == "p1":
		if f in [4, 5, 6]: d["light"] = true                 # leve (p2 desprotegido)
		if f in [100, 101, 102]: d["heavy"] = true           # pesado -> queda
		if f in [300, 301, 302]: d["light"] = true           # leve contra bloqueio
		if f in [402, 403, 404, 430, 431, 432]: d["light"] = true  # derruba por KO
	else:
		if f >= 296 and f < 345: d["x"] = 1                  # segura trás = bloqueia
	return d
func _physics_process(_dt: float) -> bool:
	n += 1
	var f := n - T0
	if f == 0:
		scene.sim.f[0].x = -0.5; scene.sim.f[1].x = 0.5
		for fl in scene.sim.f: fl.hp = fl.max_hp
	if f in [280, 299, 401, 429]:
		scene.sim.f[0].x = -0.5; scene.sim.f[1].x = 0.5
	if f == 400:
		scene.sim.f[1].hp = 3.0
	if f in [402, 403, 404] : pass
	var shots := [8, 14, 22, 106, 112, 120, 135, 150, 165, 180, 304, 308, 312, 318, 408, 416, 424, 440, 470, 520, 600, 700]
	if f in shots:
		root.get_viewport().get_texture().get_image().save_png("%s/r_%03d.png" % [a[2], f])
	return f > 705
