extends SceneTree
## Captura o aviso de vida baixa. -- <dir>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
var dir := "/tmp"
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		f = FightScene.new()
		f.ids = ["trinity", "marie"]
		f.mode = "versus"
		f.cpu_cfg = [0, 0]
		f.arena_id = "cemetery"
		root.add_child(f)
	if n >= 300 and n < 470:
		f.sim.f[0].hp = 130; f.sim.f[1].hp = 800
	if n % 100 == 0: print("n=", n)
	if n in [440, 452]:
		root.get_texture().get_image().save_png("%s/low_%d.png" % [dir, n])
	return n > 470
