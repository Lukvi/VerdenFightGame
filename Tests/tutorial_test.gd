extends SceneTree
## Tutorial: lições, detecção de progresso na simulação real e fluxo completo na cena (smoke).
const Tutorial = preload("res://Game/Modes/Tutorial.gd")
const TutorialPanel = preload("res://Game/UI/TutorialPanel.gd")
const FightSim = preload("res://Game/Combat/FightSim.gd")
const CharacterDB = preload("res://Game/Core/CharacterDB.gd")
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
var ok := 0
var bad := 0
var n := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)
func _inp(o := {}) -> Dictionary:
	var d := {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false}
	for k in o: d[k] = o[k]
	return d
func _process(_d: float) -> bool:
	n += 1
	if n == 3: _run()
	return false
func _advance(t, sim, p1: Dictionary, frames: int) -> void:
	for i in frames:
		sim.tick([p1, t.dummy_input(sim)])
		t.feed(sim, sim.last_events)
func _run() -> void:
	var moves: Dictionary = CharacterDB.load_character("dan").get("moves", {})
	var t = Tutorial.create(moves)
	check(t.lessons.size() >= 11, "lições carregadas (%d)" % t.lessons.size())
	var no_sweep: Dictionary = moves.duplicate(); no_sweep.erase("sweep")
	check(Tutorial.create(no_sweep).lessons.size() == t.lessons.size() - 1, "pula lição de golpe que o lutador não tem")
	var sim = FightSim.new(CharacterDB.load_character("dan"), CharacterDB.load_character("hethepheres"))
	sim.f[0].x = -3.0; sim.f[1].x = 3.0
	# 1 mover
	check(t.lesson()["id"] == "walk", "começa em mover")
	_advance(t, sim, _inp({"x": 1}), 220)
	check(t.done_t >= 0 or t.idx >= 1, "andar conclui a lição")
	_advance(t, sim, _inp(), 80)
	check(t.lesson()["id"] == "jump", "avança para pular")
	_advance(t, sim, _inp({"up": true}), 3)
	_advance(t, sim, _inp(), 60)
	_advance(t, sim, _inp(), 80)
	check(t.lesson()["id"] == "dash", "pular conclui; vem dash")
	# painel: textos com teclas reais
	check(TutorialPanel.fill("Aperte {light} e {forward}").find("[J]") >= 0 or TutorialPanel.fill("{light}") == "[?]", "teclas reais no texto")
	check(TutorialPanel.fill("{ult}").find("{") < 0, "sem marcadores sobrando")
	# todas as lições têm texto e meta
	for l in t.lessons:
		check(String(l["text"]) != "" and float(l["goal"]) > 0.0, "lição %s completa" % l["id"])
		check(TutorialPanel.fill(String(l["text"])).find("{") < 0, "lição %s: marcadores resolvidos" % l["id"])
	# progresso por eventos (hit leve, bloqueio, ult)
	var t2 = Tutorial.create(moves)
	var s2 = FightSim.new(CharacterDB.load_character("dan"), CharacterDB.load_character("hethepheres"))
	t2.idx = 3  # bloquear
	var evb := [{"type": "block", "attacker": 1, "defender": 0, "move": "light", "damage": 0, "pos": [0, 0]}]
	for i in 3: t2.feed(s2, evb)
	check(t2.done_t >= 0, "3 bloqueios concluem a lição de bloquear")
	for i in 80: t2.feed(s2, [])
	check(t2.lesson()["id"] == "light", "avança para golpe leve")
	var evh := [{"type": "hit", "attacker": 0, "defender": 1, "move": "light", "damage": 30, "pos": [0, 0]}]
	for i in 3: t2.feed(s2, evh)
	check(t2.done_t >= 0, "3 hits leves concluem")
	t2.idx = t2.lessons.size() - 1
	t2.progress = 0.0; t2.done_t = -1
	t2.feed(s2, [])
	check(s2.f[0].meter >= 100.0, "lição da ultimate enche o medidor")
	t2.feed(s2, [{"type": "ult_start", "attacker": 0, "defender": 1, "move": "x", "damage": 0, "pos": [0, 0]}])
	for i in 80: t2.feed(s2, [])
	check(t2.finished, "última lição conclui o tutorial")
	# smoke na cena
	var f = FightScene.new()
	f.ids = ["dan", "hethepheres"]; f.mode = "training"; f.arena_id = "cemetery"; f.cpu_cfg = [-1, -1]; f.tutorial_on = true
	root.add_child(f)
	for i in 200:
		await process_frame
	check(f.tutorial != null and f.tutorial._t > 50, "cena do tutorial roda (%d quadros)" % f.tutorial._t)
	print("TUTORIAL: %d passaram, %d falharam" % [ok, bad])
	quit(1 if bad > 0 else 0)
