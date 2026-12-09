extends SceneTree
## Capturas do Varhen em luta (CPU x CPU contra Dan): projéteis (orb/verdun_wave/specters) e ultimates. -- <dir> [foe]
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var f
var n := 0
var dir := "/tmp"
var foe := "dan"
var seen := {}
var pend := []   # [quadro_alvo, nome]
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		var a := OS.get_cmdline_user_args()
		if a.size() > 0: dir = a[0]
		if a.size() > 1 and a[1] != "hud": foe = a[1]
		f = FightScene.new()
		f.ids = ["varhen", foe]
		f.mode = "versus"
		f.arena_id = "cemetery"
		f.cpu_cfg = [2, 2]
		f.show_intro = false
		root.add_child(f)
	if f != null and f.sim != null:
		f.sim.f[0].meter = 0.0
		if n == 40: f.sim.f[0].elegance = 60.0
		if n == 50: root.get_texture().get_image().save_png("%s/hud.png" % dir)
		f.sim.f[0].res["fulgor"] = 100.0
		var seq := ["ult_v1", "ult_v2", "ult_v3"]
		if n >= 90: f.sim.f[0].meter = 100.0
		if n >= 90 and (n - 90) % 520 == 0 and (n - 90) / 520 < seq.size():
			var a = f.sim.f[0]
			a.x = -2.5; a.facing = 1; f.sim.f[1].x = 2.2; f.sim.f[1].facing = -1
			a._start_move(seq[(n - 90) / 520])
		for e in f.sim.last_events:
			if int(e.get("attacker", -1)) != 0: continue
			var t := String(e.get("type", ""))
			var k := t + ":" + String(e.get("move", ""))
			if t == "spawn" and not seen.has(k):
				seen[k] = true; pend.append([n + 9, "proj_" + String(e.get("move", ""))])
			if t == "ult_start" and not seen.has(k):
				seen[k] = true
				for fr in [40, 120, 200, 280, 340]: pend.append([n + fr, "ult_%s_%d" % [String(e.get("move", "")), fr]])
		for p in pend.duplicate():
			if n >= p[0]:
				root.get_texture().get_image().save_png("%s/%s.png" % [dir, p[1]])
				pend.erase(p)
	if n > (1700 if not OS.get_cmdline_user_args().has("hud") else 60):
		print("capturas: ", seen.keys())
		return true
	return false
