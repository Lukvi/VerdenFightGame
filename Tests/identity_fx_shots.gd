extends SceneTree
## Captura impactos de Caesar, Razor e Penélope (CPU x CPU contra Dan, câmera de luta). godot --path . -s Tests/identity_fx_shots.gd -- <dir> <id>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
var shots := 0
var dir := "/tmp"
var who := "caesar"
var mine_n := 0
var last_shot := 0
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		if a.size() > 1: who = a[1]
		f = FightScene.new()
		f.ids = [who, "dan"]
		f.mode = "versus"
		f.arena_id = "cemetery"
		f.cpu_cfg = [2, 2]
		root.add_child(f)
	if f != null and n > 200 and shots < 5:
		for e in f.sim.last_events:
			if e.get("type", "") in ["hit", "heavy"] and int(e.get("attacker", -1)) == 0:
				mine_n = n
		if mine_n > 0 and n - mine_n == 3 and n - last_shot > 20:
			root.get_texture().get_image().save_png("%s/id_%s_%d.png" % [dir, who, shots])
			shots += 1
			last_shot = n
	if n > 2400 or shots >= 5:
		print("capturas: %d" % shots)
		return true
	return false
