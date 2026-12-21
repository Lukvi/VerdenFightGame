extends RefCounted
## Registra as ações de entrada e aplica o remapeamento de teclas salvo pelo jogador (user://keys.cfg).

const MAP := {
	"p1_left": KEY_A, "p1_right": KEY_D, "p1_up": KEY_W, "p1_down": KEY_S,
	"p1_light": KEY_J, "p1_medium": KEY_K, "p1_heavy": KEY_L, "p1_grab": KEY_I, "p1_special": KEY_U, "p1_ult": KEY_O, "p1_form_a": KEY_H, "p1_form_b": KEY_G, "p1_taunt": KEY_T, "p1_charge": KEY_R, "p1_tag": KEY_P,
	"p2_left": KEY_LEFT, "p2_right": KEY_RIGHT, "p2_up": KEY_UP, "p2_down": KEY_DOWN,
	"p2_light": KEY_COMMA, "p2_medium": KEY_PERIOD, "p2_heavy": KEY_SLASH, "p2_grab": KEY_SEMICOLON, "p2_special": KEY_APOSTROPHE, "p2_ult": KEY_BRACKETRIGHT, "p2_form_a": KEY_MINUS, "p2_form_b": KEY_EQUAL, "p2_taunt": KEY_BACKSLASH, "p2_charge": KEY_BRACKETLEFT, "p2_tag": KEY_0,
	"train_panel": KEY_F9,
	"train_info": KEY_F10,
}

## Navegação de menus: várias teclas por ação.
const NAV := {
	"nav_up": [KEY_UP, KEY_W], "nav_down": [KEY_DOWN, KEY_S], "nav_left": [KEY_LEFT, KEY_A], "nav_right": [KEY_RIGHT, KEY_D],
	"nav_ok": [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_J], "nav_back": [KEY_ESCAPE, KEY_BACKSPACE],
	"nav_alt": [KEY_TAB, KEY_K], "pause": [KEY_ESCAPE],
}

## Controle (gamepad): D-pad/analógico esquerdo navegam; A confirma, B volta. Na luta, o controle 1 comanda o Jogador 1.
## Botões: A=especial, X=leve, Y=média, RB=pesada, B=agarrão, LB=ultimate, RT=recarregar energia, LT=trocar de parceiro (duplas), R3/L3=Forma A/B do Caesar. (Mapeamento ainda não testado em hardware real.)
const PAD_NAV := {
	"nav_up": [JOY_BUTTON_DPAD_UP], "nav_down": [JOY_BUTTON_DPAD_DOWN], "nav_left": [JOY_BUTTON_DPAD_LEFT], "nav_right": [JOY_BUTTON_DPAD_RIGHT],
	"nav_ok": [JOY_BUTTON_A, JOY_BUTTON_START], "nav_back": [JOY_BUTTON_B], "nav_alt": [JOY_BUTTON_Y], "pause": [JOY_BUTTON_START],
}
const PAD_AXES := {
	"nav_up": [JOY_AXIS_LEFT_Y, -1.0], "nav_down": [JOY_AXIS_LEFT_Y, 1.0], "nav_left": [JOY_AXIS_LEFT_X, -1.0], "nav_right": [JOY_AXIS_LEFT_X, 1.0],
	"p1_charge": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "p1_tag": [JOY_AXIS_TRIGGER_LEFT, 1.0], "p1_up": [JOY_AXIS_LEFT_Y, -1.0], "p1_down": [JOY_AXIS_LEFT_Y, 1.0], "p1_left": [JOY_AXIS_LEFT_X, -1.0], "p1_right": [JOY_AXIS_LEFT_X, 1.0],
}
const PAD_FIGHT := {
	"p1_up": JOY_BUTTON_DPAD_UP, "p1_down": JOY_BUTTON_DPAD_DOWN, "p1_left": JOY_BUTTON_DPAD_LEFT, "p1_right": JOY_BUTTON_DPAD_RIGHT,
	"p1_light": JOY_BUTTON_X, "p1_medium": JOY_BUTTON_Y, "p1_heavy": JOY_BUTTON_RIGHT_SHOULDER, "p1_grab": JOY_BUTTON_B,
	"p1_special": JOY_BUTTON_A, "p1_ult": JOY_BUTTON_LEFT_SHOULDER,
	"p1_form_a": JOY_BUTTON_RIGHT_STICK, "p1_form_b": JOY_BUTTON_LEFT_STICK,
}


static func _pad_events() -> void:
	for action in PAD_NAV:
		for b in PAD_NAV[action]:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			InputMap.action_add_event(action, e)
	for action in PAD_AXES:
		var a := InputEventJoypadMotion.new()
		a.axis = PAD_AXES[action][0]
		a.axis_value = PAD_AXES[action][1]
		InputMap.action_add_event(action, a)
	for action in PAD_FIGHT:
		var e := InputEventJoypadButton.new()
		e.button_index = PAD_FIGHT[action]
		InputMap.action_add_event(action, e)


## Ações que o jogador pode remapear, na ordem mostrada em Opções > Controles.
const BINDABLE := [["left", "Mover para a esquerda"], ["right", "Mover para a direita"], ["up", "Pular"], ["down", "Agachar"],
	["light", "Golpe leve"], ["medium", "Golpe médio"], ["heavy", "Golpe pesado"], ["grab", "Agarrão"],
	["special", "Especial"], ["ult", "Ultimate"], ["charge", "Recarregar energia"], ["tag", "Trocar de parceiro (duplas)"], ["form_a", "Forma A (Caesar)"], ["form_b", "Forma B (Caesar)"]]
const KEYS_PATH := "user://keys.cfg"


## Tecla atual da ação (a primeira tecla do InputMap; o padrão se não houver).
static func get_key(action: String) -> int:
	if InputMap.has_action(action):
		for e in InputMap.action_get_events(action):
			if e is InputEventKey:
				return (e as InputEventKey).physical_keycode
	return int(MAP.get(action, KEY_NONE))


static func _set_key(action: String, code: int) -> void:
	if not InputMap.has_action(action):
		return
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			InputMap.action_erase_event(action, e)
	var ne := InputEventKey.new()
	ne.physical_keycode = code
	InputMap.action_add_event(action, ne)


## Atribui a tecla; se outra ação de luta já usa essa tecla, as duas trocam de tecla (nunca fica tecla duplicada).
static func rebind(action: String, code: int) -> void:
	var old := get_key(action)
	for pfx in ["p1_", "p2_"]:
		for b in BINDABLE:
			var other: String = pfx + String(b[0])
			if other != action and get_key(other) == code:
				_set_key(other, old)
	_set_key(action, code)
	save_keys()


static func save_keys() -> void:
	var cfg := ConfigFile.new()
	for pfx in ["p1_", "p2_"]:
		for b in BINDABLE:
			var a: String = pfx + String(b[0])
			if get_key(a) != int(MAP.get(a, KEY_NONE)):
				cfg.set_value("keys", a, get_key(a))
	cfg.save(KEYS_PATH)


static func load_keys() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(KEYS_PATH) != OK:
		return
	for a in cfg.get_section_keys("keys"):
		if MAP.has(a):
			_set_key(a, int(cfg.get_value("keys", a, MAP[a])))


static func reset_keys() -> void:
	for pfx in ["p1_", "p2_"]:
		for b in BINDABLE:
			var a: String = pfx + String(b[0])
			if MAP.has(a):
				_set_key(a, int(MAP[a]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(KEYS_PATH))


static func key_label(code: int) -> String:
	var t := OS.get_keycode_string(code)
	return t.replace("Apostrophe", "'").replace("BracketRight", "]").replace("BracketLeft", "[").replace("Semicolon", ";").replace("Comma", ",").replace("Period", ".").replace("Slash", "/").replace("Minus", "-").replace("Equal", "=")


# ------------------------------------------------------------ remapeamento do controle (Jogador 1)
## Ações de luta do P1 remapeáveis no controle. Movimento fica no direcional/analógico, Start pausa.
const PAD_BINDABLE := ["light", "medium", "heavy", "grab", "special", "ult", "charge", "tag", "form_a", "form_b"]
const PAD_PATH := "user://pad.cfg"
const PAD_NAMES := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "BACK", 5: "GUIDE", 7: "L3", 8: "R3", 9: "LB", 10: "RB", 1004: "LT", 1005: "RT"}
## Códigos: 0..N = botão; 1000+eixo = gatilho analógico.
const PAD_RESERVED := [JOY_BUTTON_START, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]


static func pad_default(action: String) -> int:
	if PAD_FIGHT.has(action):
		return int(PAD_FIGHT[action])
	if PAD_AXES.has(action):
		return 1000 + int(PAD_AXES[action][0])
	return -1


static func pad_get(action: String) -> int:
	if InputMap.has_action(action):
		for e in InputMap.action_get_events(action):
			if e is InputEventJoypadButton:
				return int((e as InputEventJoypadButton).button_index)
			if e is InputEventJoypadMotion and int((e as InputEventJoypadMotion).axis) in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
				return 1000 + int((e as InputEventJoypadMotion).axis)
	return pad_default(action)


static func _pad_set(action: String, code: int) -> void:
	if not InputMap.has_action(action):
		return
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton or (e is InputEventJoypadMotion and int((e as InputEventJoypadMotion).axis) in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]):
			InputMap.action_erase_event(action, e)
	if code >= 1000:
		var m := InputEventJoypadMotion.new()
		m.axis = code - 1000
		m.axis_value = 1.0
		InputMap.action_add_event(action, m)
	elif code >= 0:
		var b := InputEventJoypadButton.new()
		b.button_index = code
		InputMap.action_add_event(action, b)


## Atribui o botão/gatilho; se outra ação do P1 já usa o mesmo, as duas trocam. Retorna false se o botão é reservado.
static func pad_rebind(action: String, code: int) -> bool:
	if code in PAD_RESERVED:
		return false
	var old := pad_get(action)
	for b in PAD_BINDABLE:
		var other := "p1_" + String(b)
		if other != action and pad_get(other) == code:
			_pad_set(other, old)
	_pad_set(action, code)
	save_pad()
	return true


static func pad_label(code: int) -> String:
	return String(PAD_NAMES.get(code, "BTN %d" % code)) if code >= 0 else "—"


static func save_pad() -> void:
	var cfg := ConfigFile.new()
	for b in PAD_BINDABLE:
		var a := "p1_" + String(b)
		if pad_get(a) != pad_default(a):
			cfg.set_value("pad", a, pad_get(a))
	cfg.save(PAD_PATH)


static func load_pad() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PAD_PATH) != OK:
		return
	for a in cfg.get_section_keys("pad"):
		if a.begins_with("p1_") and String(a).substr(3) in PAD_BINDABLE:
			_pad_set(a, int(cfg.get_value("pad", a, pad_default(a))))


static func reset_pad() -> void:
	for b in PAD_BINDABLE:
		var a := "p1_" + String(b)
		_pad_set(a, pad_default(a))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PAD_PATH))


static func setup() -> void:
	var fresh := not InputMap.has_action("nav_up")
	for action in NAV:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for k in NAV[action]:
				var e := InputEventKey.new()
				e.physical_keycode = k
				InputMap.action_add_event(action, e)
	for action in MAP:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var e := InputEventKey.new()
			e.physical_keycode = MAP[action]
			InputMap.action_add_event(action, e)
	if fresh:
		_pad_events()
		load_keys()
		load_pad()


static func read(prefix: String) -> Dictionary:
	var ax := 0
	if Input.is_action_pressed(prefix + "_left"): ax -= 1
	if Input.is_action_pressed(prefix + "_right"): ax += 1
	return {
		"x": ax,
		"up": Input.is_action_pressed(prefix + "_up"),
		"down": Input.is_action_pressed(prefix + "_down"),
		"light": Input.is_action_just_pressed(prefix + "_light"),
		"medium": Input.is_action_just_pressed(prefix + "_medium"),
		"heavy": Input.is_action_just_pressed(prefix + "_heavy"),
		"special": Input.is_action_just_pressed(prefix + "_special"),
		"ult": Input.is_action_just_pressed(prefix + "_ult"),
		"grab": Input.is_action_just_pressed(prefix + "_grab"),
		"form_a": Input.is_action_just_pressed(prefix + "_form_a"),
		"form_b": Input.is_action_just_pressed(prefix + "_form_b"),
		"charge": Input.is_action_pressed(prefix + "_charge"),
		"tag": Input.is_action_just_pressed(prefix + "_tag"),
	}
