extends SceneTree
## Remapeamento do controle (P1): troca, gatilhos, reservados, persistência e restauração.
const IS = preload("res://Game/Core/InputSetup.gd")
var ok := 0
var bad := 0
func check(c: bool, m: String) -> void:
	if c: ok += 1
	else:
		bad += 1
		print("FALHOU: ", m)
func _initialize() -> void:
	IS.setup()
	IS.reset_pad()
	check(IS.pad_get("p1_light") == JOY_BUTTON_X, "padrão leve = X")
	check(IS.pad_get("p1_charge") == 1000 + JOY_AXIS_TRIGGER_RIGHT, "padrão recarga = RT")
	check(IS.pad_label(IS.pad_get("p1_charge")) == "RT", "rótulo RT")
	check(IS.pad_rebind("p1_light", JOY_BUTTON_A), "religar leve -> A")
	check(IS.pad_get("p1_light") == JOY_BUTTON_A, "leve agora é A")
	check(IS.pad_get("p1_special") == JOY_BUTTON_X, "especial trocou para X (sem botão duplicado)")
	check(not IS.pad_rebind("p1_heavy", JOY_BUTTON_START), "Start é reservado")
	check(not IS.pad_rebind("p1_heavy", JOY_BUTTON_DPAD_UP), "direcional é reservado")
	check(IS.pad_get("p1_heavy") == JOY_BUTTON_RIGHT_SHOULDER, "pesada intacta após recusa")
	check(IS.pad_rebind("p1_charge", JOY_BUTTON_LEFT_SHOULDER), "recarga -> LB (botão)")
	check(IS.pad_get("p1_ult") == 1000 + JOY_AXIS_TRIGGER_RIGHT, "ult recebeu o gatilho RT na troca")
	var has_motion := false
	for e in InputMap.action_get_events("p1_charge"):
		if e is InputEventJoypadMotion and int(e.axis) == JOY_AXIS_TRIGGER_RIGHT:
			has_motion = true
	check(not has_motion, "recarga não mantém o gatilho antigo")
	# persistência
	for e in InputMap.action_get_events("p1_light"):
		pass
	var cfg := ConfigFile.new()
	check(cfg.load(IS.PAD_PATH) == OK, "arquivo pad.cfg salvo")
	IS._pad_set("p1_light", JOY_BUTTON_X)
	IS._pad_set("p1_special", JOY_BUTTON_A)
	IS._pad_set("p1_charge", 1000 + JOY_AXIS_TRIGGER_RIGHT)
	IS._pad_set("p1_ult", JOY_BUTTON_LEFT_SHOULDER)
	IS.load_pad()
	check(IS.pad_get("p1_light") == JOY_BUTTON_A, "load_pad restaura leve = A")
	check(IS.pad_get("p1_ult") == 1000 + JOY_AXIS_TRIGGER_RIGHT, "load_pad restaura ult = RT")
	IS.reset_pad()
	check(IS.pad_get("p1_light") == JOY_BUTTON_X and IS.pad_get("p1_special") == JOY_BUTTON_A and IS.pad_get("p1_ult") == JOY_BUTTON_LEFT_SHOULDER, "reset volta ao padrão")
	check(IS.pad_get("p1_charge") == 1000 + JOY_AXIS_TRIGGER_RIGHT and IS.pad_get("p1_tag") == 1000 + JOY_AXIS_TRIGGER_LEFT, "reset devolve gatilhos")
	check(not FileAccess.file_exists(IS.PAD_PATH), "reset apaga pad.cfg")
	check(IS.pad_get("p1_form_a") == JOY_BUTTON_RIGHT_STICK and IS.pad_get("p1_form_b") == JOY_BUTTON_LEFT_STICK, "formas do Caesar: R3/L3 por padrão")
	check(Input.is_action_pressed("p1_form_a") == false and InputMap.action_get_events("p1_form_a").size() >= 2, "p1_form_a tem tecla e botão")
	print("pad_remap_test: ok=%d bad=%d" % [ok, bad])
	quit(1 if bad > 0 else 0)
