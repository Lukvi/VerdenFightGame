extends SceneTree
## Close no corpo do lutador B com ferimentos aplicados (vida baixa). -- <dir> <idA> <idB> [hp%]
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
var dir := "/tmp"
var a: Array
var tgt := 1
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		a = OS.get_cmdline_user_args()
		dir = a[0]
		f = FightScene.new()
		f.ids = [a[1], a[2]]
		f.mode = "training"
		f.arena_id = "cemetery"
		root.add_child(f)
	if n == 100:
		var pct := float(a[3]) / 100.0 if a.size() > 3 else 0.35
		f.sim.f[tgt].hp = int(float(f.sim.f[tgt].max_hp) * pct)
		var w = f.views[tgt].wounds
		for fr in [0.9, 0.7, 0.62, 0.5, 0.45, 0.3, 0.7, 0.88, 0.5, 0.6, 0.35, 0.75]:
			w.hit(fr, 40 + (hash(str(fr)) % 70), fr < 0.7, true, "x")
	if n == 101:
		f.set_process(false)
	if n >= 101:
		_cam()
	if n in [110, 118]:
		root.get_texture().get_image().save_png("%s/wc_%s_%d.png" % [dir, a[2], n])
	return n > 120
func _cam() -> void:
	if f == null or n < 100: return
	var v = f.views[tgt]
	var p: Vector3 = v.global_position + Vector3(0, 1.05, 0)
	f.cam.fov = 28
	f.cam.global_position = p + Vector3(0.0, 0.1, 3.6)
	f.cam.look_at(p, Vector3.UP)
