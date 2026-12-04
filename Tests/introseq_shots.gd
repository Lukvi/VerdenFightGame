extends SceneTree
## Captura real da coreografia de introdução do lutador em destaque. -- <dir> <p1> <p2> <variante>
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f = null
var n := 0
var dir := "/tmp"
var cid := "marie"
var NEUTRAL := {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false, "form_a": false, "form_b": false}
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		dir = a[0]
		cid = a[1]
		f = FightScene.new()
		f.ids = [a[1], a[2]]
		f.mode = "versus"; f.arena_id = "cemetery"; f.cpu_cfg = [-1, -1]
		f.scripted = func(_p): return NEUTRAL
		f.show_intro = true
		root.add_child(f)
		return false
	if n == 3:
		# pula o plano geral: o cartão do lutador 0 começa agora
		f.intro = f.intro_len - f.INTRO_ESTAB
		return false
	if f.intro_card.is_empty() or int(f.intro_card["side"]) != 0:
		return false
	var t: float = f.intro_card["t"]
	for k in [0.12, 0.36, 0.60, 0.84]:
		if t >= k and not has_meta("s%d" % int(k * 100)):
			set_meta("s%d" % int(k * 100), true)
			root.get_texture().get_image().save_png("%s/is_%s_%d.png" % [dir, cid, int(k * 100)]); print("shot ", k, " clip=", f.views[0].clip)
	return t > 0.86
