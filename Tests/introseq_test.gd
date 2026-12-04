extends SceneTree
## Coreografia de intro/vitória: todos os clipes existem no MAP do personagem, tempos crescentes, seleção por tempo.
const IntroSeq = preload("res://Game/Characters/IntroSeq.gd")
const KinemIQ = preload("res://Game/Characters/KinemIQ.gd")
const IDS := ["trinity", "dan", "marie", "lena", "hethepheres", "caesar", "razor", "penelope"]
var ok := 0
var bad := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)
func _valid(cid: String, beats: Array, label: String) -> void:
	var last := -1.0
	for b in beats:
		var nm := String(b[0])
		check(nm == "win" or KinemIQ.MAP.get(cid, {}).has(nm), "%s %s: clipe '%s' existe" % [cid, label, nm])
		check(float(b[1]) > last, "%s %s: tempos crescentes" % [cid, label])
		last = float(b[1])
func _process(_d: float) -> bool:
	for id in IDS:
		var c: Dictionary = IntroSeq.data().get(id, {})
		check(c.has("intro") and (c["intro"] as Array).size() == 3, "%s tem 3 variantes de intro" % id)
		for v in 3:
			_valid(id, c["intro"][v], "intro%d" % v)
			check(float(c["intro"][v][(c["intro"][v] as Array).size() - 1][1]) >= 1.0, "%s intro%d cobre o cartão inteiro" % [id, v])
		_valid(id, c["win"], "win")
		check(IntroSeq.intro(id, 0, 0.0) != "" and IntroSeq.intro(id, 0, 1.0) != "", "%s intro resolve nas pontas" % id)
		check(IntroSeq.win(id, 0.0) != "" and IntroSeq.win(id, 50.0) == "win", "%s vitória termina na pose final" % id)
	check(IntroSeq.intro("trinity", 0, 0.1) == "idle" and IntroSeq.intro("trinity", 0, 0.3) == "intro_1", "seleção por tempo (trinity)")
	check(IntroSeq.intro("zzz", 0, 0.1) == "" and IntroSeq.win("zzz", 1.0) == "", "desconhecido -> vazio (fallback)")
	print("introseq_test: %d ok, %d falhas" % [ok, bad])
	quit(1 if bad > 0 else 0)
	return false
