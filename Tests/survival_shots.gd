extends SceneTree
## Capturas: cartões de Aventuras (5) e telas da Sobrevivência. godot --path . -s Tests/survival_shots.gd -- <dir>
const MenuScene = preload("res://Game/UI/MenuScene.gd")
const SurvivalCard = preload("res://Game/UI/SurvivalCard.gd")
const SurvivalRun = preload("res://Game/Modes/SurvivalRun.gd")
var n := 0
var dir := "/tmp"
var m
var c
func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, name])
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		m = MenuScene.new(); m.welcome = false; root.add_child(m)
	if n == 60:
		m.welcome = false; m.cards_cur = 2
		m.go("cards_adv")
	if n == 140:
		_shot("surv_cards")
		m.queue_free()
		var rd := {}
		var f := FileAccess.open("res://Game/Data/Roster.json", FileAccess.READ)
		var ids := []
		for r in JSON.parse_string(f.get_as_text())["fighters"]:
			rd[String(r["id"])] = r; ids.append(String(r["id"]))
		var run = SurvivalRun.create("marie", ids, ["cemetery"], 3)
		run.wins = 4; run.carry = 0.62
		c = SurvivalCard.new(); c.run = run; c.roster = rd; c.best = 7
		root.add_child(c)
	if n == 200:
		_shot("surv_pre")
		c.kind = "ending"; c.new_best = true
	if n == 260:
		_shot("surv_end")
		return true
	return false
