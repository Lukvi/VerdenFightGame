extends SceneTree
## Personalidade: falas por personagem/evento, estrutura de dublagem, provocação, legendas e linhas de derrota na cena.
const Voice = preload("res://Game/Core/Voice.gd")
const FightScene = preload("res://Game/Combat/FightScene3D.gd")
const IDS := ["trinity", "dan", "marie", "lena", "hethepheres", "caesar", "razor", "penelope"]
const EVS := ["taunt", "low_hp", "ult", "dodge", "combo", "round_win"]
var ok := 0
var bad := 0
var f = null
var n := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1; print("  FAIL ", m)
func _process(_d: float) -> bool:
	n += 1
	if n == 1:
		for id in IDS:
			for e in EVS:
				check(Voice.count(id, e) >= 2, "%s/%s tem >=2 falas" % [id, e])
		var a := Voice.pick("marie", "taunt", 5)
		var b := Voice.pick("marie", "taunt", 5)
		check(a == b and String(a["text"]) != "", "pick determinístico")
		check(Voice.pick("marie", "taunt", 0)["text"] != Voice.pick("marie", "taunt", 1)["text"], "seeds diferentes dão falas diferentes")
		check(Voice.pick("zzz", "taunt", 0).is_empty(), "personagem desconhecido -> vazio")
		check(Voice.stream_for("marie", "taunt", 0) == null, "sem arquivo de dublagem -> null (só legenda)")
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Game/Data/Personality.json"))
		check(raw.get("provenance", "") == "A", "proveniência [A] declarada")
		f = FightScene.new()
		f.ids = ["marie", "trinity"]; f.mode = "versus"; f.arena_id = "cemetery"; f.cpu_cfg = [-1, -1]
		f.scripted = func(_p): return {"x": 0, "up": false, "down": false, "light": false, "medium": false, "heavy": false, "special": false, "ult": false, "grab": false, "form_a": false, "form_b": false}
		f.show_intro = false
		root.add_child(f)
		return false
	if n == 30:
		f.intro = 0
		f._say(0, "taunt", true)
		check(not f.subtitle.is_empty() and f.subtitle["name"] == "MARIE", "legenda criada")
		var t0: int = f.subtitle["t"]
		f._personality_step()
		check(f.subtitle["t"] == t0 - 1, "legenda conta regressiva")
		for i in 400: f._personality_step()
		check(f.subtitle.is_empty(), "legenda some")
		f.text_level = 0
		f._say(0, "taunt", true)
		check(f.subtitle.is_empty(), "texto mínimo: sem legenda")
		f.text_level = 1
		# provocação por entrada
		f.sim.f[0].state = f.sim.f[0].S.IDLE
		Input.action_press("p1_taunt")
		return false
	if n >= 31 and n < 40 and f.taunt_cd[0] == 0:
		f._personality_step()   # a própria cena também roda o passo; o just_pressed vale por um quadro
		return false
	if n == 40:
		check(f.taunt_cd[0] > 0 and f.taunt_t[0] > 0, "provocação iniciada pela tecla")
		check(not f.subtitle.is_empty(), "provocação mostra legenda")
		Input.action_release("p1_taunt")
		var hp0: int = f.sim.f[0].hp
		check(f.taunt_cd[0] > 0, "provocação tem intervalo")
		f.sim.f[0].state = f.sim.f[0].S.ATTACK
		f._personality_step()
		check(f.taunt_t[0] == 0, "atacar cancela a provocação")
		# derrota na tela de resultado
		f.wins = [1, 0]
		f.sim.winner = 0
		f._end_round()
		check(f.result.get("lose_name", "") == "Trinity" and String(f.result.get("lose_line", "")) != "", "linha de derrota do perdedor")
		print("personality_test: %d ok, %d falhas" % [ok, bad])
		quit(1 if bad > 0 else 0)
	return false
