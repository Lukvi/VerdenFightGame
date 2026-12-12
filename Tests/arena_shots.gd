extends SceneTree
## Capturas de uma arena modular. godot --path . -s Tests/arena_shots.gd -- <dir> <arena_id> [evento]
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
var dir := "/tmp"
var aid := "karamarraw"
var variant := ""
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		if a.size() > 1: aid = a[1]
		if a.size() > 2: variant = a[2]
		f = FightScene.new()
		f.ids = ["varhen", "razor"] if aid == "selamento" else ["marie", "trinity"]; f.mode = "versus"; f.arena_id = aid; f.arena_variant = variant; f.cpu_cfg = [-1, -1]; f.show_intro = false
		root.add_child(f)
	if n == 38:
		_hide_ui(f)
	if n == 40:
		root.get_texture().get_image().save_png(dir + "/" + aid + ("_" + variant if variant != "" else "") + "_normal.png")
		var m = f.arena.module
		if aid == "muros_horror":
			m._start_flash()
			m.storm = 1.0
			m.hit_age = 0.2
		elif aid == "montainezz":
			m.snow_t = 1.5; m.vit_t = 3.2; m.next_vit = 99.0; m.rune_t = 1.8; m.proc_t = 6.0; m.procession.visible = true
		elif aid == "gron":
			m.glow_t = 1.8; m.wind_t = 1.5; m.mist_t = 5.0; m.mist_amt = 1.0; m._spark_burst(14, true); m.shut_t = 6.0
		elif aid == "yettus":
			m.storm = 0.8; m.storm_t = 5.0; m.next_collapse = 0.0; m.next_devil = 0.0; m.gust = 0.5
		elif aid == "rodi":
			m.dawn = 0.7; m.swing = 1.0; m.hood_t = 3.0; m.door_t = 1.7
			for hd in m.hooded: hd["n"].visible = true
			m.hooded[0]["n"].position.x = -6.8; m.hooded[1]["n"].position.x = 5.2; m.hooded[2]["n"].position.x = 7.4
			m._apply_dawn()
		elif aid == "camara_arenito":
			m.flare = 1.0; m.dust = 1.0
		elif aid == "praca_geerd":
			m.gust = 1.0; m.boost = 1.0
		elif aid == "selamento":
			m.pulse_t = 1.2; m.flash = 0.5; m.gust = 0.8
		elif aid == "karamarraw":
			m.gust = 0.5; m.wave = 0.45
	if n == 43:
		root.get_texture().get_image().save_png(dir + "/" + aid + ("_" + variant if variant != "" else "") + "_evento.png")
		return true
	return false

func _hide_ui(nd: Node) -> void:
	for c in nd.get_children():
		if c is CanvasLayer or (c is Control):
			c.visible = false
		else:
			_hide_ui(c)
