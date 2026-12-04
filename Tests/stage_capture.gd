extends SceneTree
## Captura cada cenário (Stage3D) com a câmera da luta. Uso: -- <pasta> [ids] [ult]  (ult = aplica on_ult antes)
const Stage3D = preload("res://Game/Arenas/Stage3D.gd")
var out := "/tmp/claude-0/stages"
var ids: Array = []
var ult := false
var cur: Node3D
var cam: Camera3D
var n := 0
var step := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		out = a[0]
	ids = Stage3D.THEMES.keys() if a.size() < 2 or a[1] == "all" else a[1].split(",")
	ult = a.size() > 2 and a[2] == "ult"
	DirAccess.make_dir_recursive_absolute(out)
	cam = Camera3D.new()
	cam.fov = 34
	root.add_child(cam)
	cam.position = Vector3(0, 1.55, 7.6)
	cam.look_at(Vector3(0, 1.3, 0), Vector3.UP)


func _process(_dt: float) -> bool:
	if step >= ids.size():
		return true
	if n == 0:
		cur = Stage3D.new()
		cur.setup(String(ids[step]))
		root.add_child(cur)
		cur.build()
		if ult:
			cur.on_ult(true)
		if "fight_t" in cur:
			cur.fight_t = 40.0
	cur.tick(0.1)
	n += 1
	if n == 12:
		cur.on_hit(0.0, true, 1)
	if n == 22:
		root.get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [out, ids[step], "_ult" if ult else ""])
		print("SHOT ", ids[step])
		cur.queue_free()
		step += 1
		n = 0
	return false
