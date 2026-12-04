extends SceneTree
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const TrainingInfo = preload("res://Game/UI/TrainingInfo.gd")
var ok := 0
var bad := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)
func _inp(light := false, x := 0) -> Dictionary:
	return {"x": x, "up": false, "down": false, "light": light, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false}
func _init() -> void:
	var sim = FightSim.new(CharacterDB.load_character("dan"), CharacterDB.load_character("hethepheres"))
	sim.f[0].x = -0.5; sim.f[1].x = 0.5
	var ti = TrainingInfo.new()
	for i in 200:
		var inp := _inp(i == 5)
		sim.tick([inp, _inp()])
		ti.feed(sim, inp, sim.last_events)
	check(not ti.last.is_empty(), "mediu um golpe")
	check(ti.last.get("startup", 0) > 0 and ti.last.get("total", 0) >= ti.last.get("startup", 0), "frame data lida do golpe")
	check(ti.last.get("adv") != null, "vantagem medida (%s)" % str(ti.last.get("adv")))
	check(ti.last.get("kind") in ["hit", "block"], "tipo do contato")
	check(ti.hist.size() >= 2 and String(ti.hist[ti.hist.size() - 1]["dir"]) != "", "histórico de comandos")
	var found := false
	for h in ti.hist:
		if String(h["btn"]) == "L": found = true
	check(found, "botão L aparece no histórico")
	check(TrainingInfo.dir_glyph(1, false, true) == "↓→" and TrainingInfo.dir_glyph(0, false, false) == "·", "glifos de direção")
	print("TREINO INFO: %d passaram, %d falharam (adv=%s golpe=%s)" % [ok, bad, str(ti.last.get("adv")), str(ti.last.get("name"))])
	quit(1 if bad > 0 else 0)
