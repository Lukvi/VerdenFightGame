extends SceneTree
## Captura do painel de treino. godot --path . -s Tests/training_shot.gd -- <arquivo.png>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		f = FightScene.new()
		f.ids = ["dan", "hethepheres"]
		f.mode = "training"
		f.arena_id = "cemetery"
		f.cpu_cfg = [-1, -1]
		f.scripted = func(prefix: String):
			var d := {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false}
			if prefix == "p1":
				d["x"] = 1 if f.sim.f[1].x - f.sim.f[0].x > 1.0 else 0
				d["light"] = (n % 20) == 0
			return d
		root.add_child(f)
	if n == 420:
		var a := OS.get_cmdline_user_args()
		root.get_texture().get_image().save_png(a[0] if a.size() > 0 else "/tmp/tr.png")
		return true
	return false
