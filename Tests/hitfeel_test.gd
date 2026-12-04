extends SceneTree
const HitFeel = preload("res://Game/Combat/HitFeel.gd")
var ok := 0
var bad := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)
func _init() -> void:
	check(HitFeel.tier("light", 28) == 0, "leve = nível 0")
	check(HitFeel.tier("medium", 45) == 1, "médio = nível 1")
	check(HitFeel.tier("heavy", 50) == 2, "heavy sobe para 2 mesmo com pouco dano")
	check(HitFeel.tier("sp_x", 95) == 3, "dano ≥ 90 = nível 3")
	check(HitFeel.tier("air_h", 20) == 2 and HitFeel.tier("sweep", 20) == 2, "spike e rasteira nível ≥ 2")
	var prev := -1
	for t in 4:
		var dmg: int = [20, 40, 70, 100][t]
		var p: Dictionary = HitFeel.params("hit", "x", dmg)
		check(p["tier"] == t, "tier %d" % t)
		check(int(p["hitstop"]) > prev, "hitstop cresce com a força (%d)" % t)
		prev = int(p["hitstop"])
	check(HitFeel.params("block", "heavy", 80)["shake"] == 0.0 and HitFeel.params("block", "heavy", 80)["hitstop"] == 3, "bloqueio não treme")
	check(HitFeel.params("parry", "light", 10)["hitstop"] == 10, "parry mantém hitstop 10")
	check(HitFeel.params("hit", "light", 20, 7)["tier"] == 1, "combo longo sobe o nível")
	check(HitFeel.params("hit", "sp_x", 100, 9)["tier"] == 3, "nível não passa de 3")
	check(HitFeel.params("armor", "sp_x", 100)["tier"] == 2, "armadura limitada a 2")
	print("HIT FEEL: %d passaram, %d falharam" % [ok, bad])
	quit(1 if bad > 0 else 0)
