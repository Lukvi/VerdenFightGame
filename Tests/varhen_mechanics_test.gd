extends SceneTree
## Varhen: Elegância Arcana (projéteis enchem, cheia dobra drenagem/regeneração, ser atingido reduz) e drenagem do Assalto Vital.
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
var ok := 0
var bad := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)
func _inp(grab := false) -> Dictionary:
	return {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": grab}
func _init() -> void:
	var sim = FightSim.new(CharacterDB.load_character("varhen"), CharacterDB.load_character("dan"))
	var v = sim.f[0]
	check(v.eleg_mult("drain_mult") == 1.0, "sem Elegância: multiplicador 1")
	for i in 3: v.eleg_gain()
	check(v.eleg_left == 0 and v.elegance == 75.0, "3 acertos = 75, ainda inativa")
	v.eleg_gain()
	check(v.eleg_left > 0 and v.eleg_just, "4º acerto ativa a Elegância")
	check(v.eleg_mult("drain_mult") == 2.0 and v.eleg_mult("regen_mult") == 2.0, "ativa: dreno e regeneração dobram")
	var before: float = v.eleg_left
	sim.tick([_inp(), _inp()])
	check(v.eleg_left == before - 1 and not v.eleg_just, "contagem regressiva")
	v.eleg_left = 1
	sim.tick([_inp(), _inp()])
	check(v.eleg_left == 0 and v.eleg_mult("drain_mult") == 1.0, "acabou: volta ao normal")
	check(sim.f[1].eleg_mult("drain_mult") == 1.0, "outros lutadores não têm Elegância")
	# Assalto Vital drena
	var sim2 = FightSim.new(CharacterDB.load_character("varhen"), CharacterDB.load_character("dan"))
	var a = sim2.f[0]
	var d = sim2.f[1]
	a.x = -0.4; d.x = 0.4; a.hp = 500
	var gained := false
	for i in 90:
		sim2.tick([_inp(i == 2), _inp()])
		if a.hp > 500:
			gained = true
			break
	check(gained, "Assalto Vital devolve vida (hp %d, dan %d/%d)" % [a.hp, d.hp, d.max_hp])
	check(d.hp < d.max_hp, "Assalto Vital causa dano")
	print("varhen_mechanics_test: ok=%d bad=%d" % [ok, bad])
	quit(1 if bad > 0 else 0)
