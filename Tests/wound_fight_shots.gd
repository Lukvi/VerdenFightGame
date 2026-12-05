extends SceneTree
## Captura a luta CPU x CPU em momentos de impacto e com a vida baixa, para olhar os ferimentos. -- <dir> <idA> <idB>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
var shots := 0
var dir := "/tmp"
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		f = FightScene.new()
		f.ids = [a[1] if a.size() > 1 else "trinity", a[2] if a.size() > 2 else "marie"]
		f.mode = "versus"
		f.arena_id = "cemetery"
		f.cpu_cfg = [2, 2]
		root.add_child(f)
	if f != null and n > 120:
		var lo := minf(float(f.sim.f[0].hp) / float(f.sim.f[0].max_hp), float(f.sim.f[1].hp) / float(f.sim.f[1].max_hp))
		if shots < 8 and f.hitstop >= 5 and n % 5 == 0 and (lo < 0.9 or shots < 2):
			root.get_texture().get_image().save_png("%s/wf_%d_lo%d.png" % [dir, shots, int(lo * 100)])
			shots += 1
	if n > 1500 or shots >= 8:
		print("capturas: %d  hp min %.2f" % [shots, 0.0])
		return true
	return false
