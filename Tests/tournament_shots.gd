extends SceneTree
## Captura real das telas do Torneio (cartões da chave). -- <dir> <pre|out|end> <humans csv>
const TournamentCard = preload("res://Game/UI/TournamentCard.gd")
const Tournament = preload("res://Game/Modes/Tournament.gd")
const POOL := ["trinity", "dan", "marie", "lena", "hethepheres", "caesar", "razor", "penelope"]
var c = null
var n := 0
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		var kind := a[1]
		var hs: Array = String(a[2]).split(",")
		var t = Tournament.create(POOL, hs, 8, 1, 21)
		t.advance_cpu()
		var m: Dictionary = t.next_human_match()
		if kind == "pre" and not m.is_empty():
			pass
		elif kind == "pre":
			pass
		var rep := {}
		if kind == "out" or kind == "end":
			# o jogador perde a estreia; resto simulado
			var foe: String = String(m["b"]) if m["a"] == hs[0] else String(m["a"])
			t.report(m, foe, [0, 2] if m["a"] == hs[0] else [2, 0])
			t.next_round()
			if kind == "out":
				rep = {"hero": hs[0], "placement": t.placement(hs[0])}
			else:
				t.sim_rest()
				rep = {"hero": hs[0], "placement": t.placement(hs[0]), "xp": 30, "level_up": false, "unlocked": ["Competidor"]}
			m = {}
		c = TournamentCard.new()
		c.run = t
		c.roster = {}
		var f := FileAccess.open("res://Game/Data/Roster.json", FileAccess.READ)
		for r in JSON.parse_string(f.get_as_text())["fighters"]:
			c.roster[String(r["id"])] = r
		c.kind = kind
		c.report = rep
		c.cur_match = m
		root.add_child(c)
		return false
	if n == 100:
		root.get_texture().get_image().save_png("%s/tn_%s.png" % [OS.get_cmdline_user_args()[0], OS.get_cmdline_user_args()[1]]); print("shot")
		return true
	return false
