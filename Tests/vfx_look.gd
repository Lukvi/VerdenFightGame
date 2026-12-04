extends SceneTree
## Vitrine de VFX externos sobre os personagens reais: -- <saida.png> <nome1,nome2,...>
## Cada item: kind:nome:cor  (ex.: slash:gold_1, flip:explosion)
const Vfx3D = preload("res://Game/VFX/Vfx3D.gd")
var n := 0
var a: Array
var v
func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.12, 0.1, 0.16); env.environment = e; root.add_child(env)
	v = Vfx3D.new(); root.add_child(v)
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 30; cam.look_at_from_position(Vector3(0, 1.2, 9), Vector3(0, 1.2, 0))
	var items: PackedStringArray = a[1].split(",")
	var cols := 6
	for i in items.size():
		var p := Vector3(-3.0 + (i % cols) * 1.2, 2.6 - (i / cols) * 1.3, 0)
		var kn := items[i].split(":")
		v.sprite(p, kn[0], kn[1], Color.WHITE, 1.1, 400, {"anim": kn[0] != "part" and kn[0] != "smoke", "add": kn[0] != "smoke", "fade": 0.0})
func _physics_process(_d: float) -> bool:
	n += 1
	v.tick()
	if n == 3 or n == 40:
		pass
	if n == 45:
		root.get_viewport().get_texture().get_image().save_png(a[0]); quit()
	return false
