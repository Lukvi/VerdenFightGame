extends SceneTree
## Captura a gradação de cor por arena. godot --path . -s Tests/arena_grade_shots.gd -- <dir> <id1,id2,...>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
var dir := "/tmp"
var ids := ["cemetery", "karamarraw", "palusfor", "gron"]
var i := 0
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		if a.size() > 1: ids = a[1].split(",")
	if n % 150 == 1:
		if f != null:
			root.get_texture().get_image().save_png("%s/grade_%s.png" % [dir, ids[i]])
			f.queue_free()
			i += 1
			if i >= ids.size():
				return true
		f = FightScene.new()
		f.ids = ["trinity", "dan"]
		f.mode = "versus"
		f.arena_id = ids[i]
		f.cpu_cfg = [-1, -1]
		root.add_child(f)
	return false
