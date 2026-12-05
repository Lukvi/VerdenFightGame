extends SceneTree
## Capturas do close de vitória. godot -s Tests/victory_shots.gd -- <dir> [vencedor] [derrotado]
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
var r0 := -1
var dir := "/tmp"
const REL := [20, 70, 125, 160, 230]
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		f = FightScene.new()
		f.ids = [a[1] if a.size() > 1 else "trinity", a[2] if a.size() > 2 else "dan"]; f.mode = "versus"; f.arena_id = "cemetery"; f.cpu_cfg = [-1, -1]; f.show_intro = false
		root.add_child(f)
	if n == 5:
		f.wins = [1, 0]
	if n == 90:
		f.sim.f[1].hp = 0
	if r0 < 0 and f != null and not f.result.is_empty():
		r0 = n
		print("resultado no quadro ", n)
	if r0 >= 0 and (n - r0) in REL:
		root.get_texture().get_image().save_png("%s/vic_%d.png" % [dir, REL.find(n - r0)])
	if n > 1500: print("FALHA sem resultado"); return true
	return r0 >= 0 and n - r0 > REL[-1]
