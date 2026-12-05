extends SceneTree
## Captura momentos de impacto (hitstop com soco de câmera) numa luta CPU x CPU. godot --path . -s Tests/hitfeel_capture.gd -- <dir>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
var shots := 0
var dir := "/tmp"
var maxp := 0.0
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		f = FightScene.new()
		f.ids = ["trinity", "hethepheres"]
		f.mode = "versus"
		f.arena_id = "cemetery"
		f.cpu_cfg = [2, 2]
		root.add_child(f)
	if f != null and n > 150:
		maxp = maxf(maxp, f.cam_punch)
		if shots < 4 and f.hitstop >= 3 and f.hitstop % 3 == 0 and n % 5 == 0:
			root.get_texture().get_image().save_png("%s/hf_%d.png" % [dir, shots])
			shots += 1
	if n > 1300:
		print("cam_punch máximo: %.2f  capturas: %d" % [maxp, shots])
		return true
	return false
