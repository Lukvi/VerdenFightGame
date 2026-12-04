extends RefCounted
## Registra as ações de entrada. Remapeamento completo será feito no menu de Opções (Fase 6).

const MAP := {
	"p1_left": KEY_A, "p1_right": KEY_D, "p1_up": KEY_W, "p1_down": KEY_S,
	"p1_light": KEY_J, "p1_medium": KEY_K, "p1_heavy": KEY_L, "p1_grab": KEY_I, "p1_special": KEY_U, "p1_ult": KEY_O, "p1_form_a": KEY_H, "p1_form_b": KEY_G, "p1_taunt": KEY_T,
	"p2_left": KEY_LEFT, "p2_right": KEY_RIGHT, "p2_up": KEY_UP, "p2_down": KEY_DOWN,
	"p2_light": KEY_COMMA, "p2_medium": KEY_PERIOD, "p2_heavy": KEY_SLASH, "p2_grab": KEY_SEMICOLON, "p2_special": KEY_APOSTROPHE, "p2_ult": KEY_BRACKETRIGHT, "p2_form_a": KEY_MINUS, "p2_form_b": KEY_EQUAL, "p2_taunt": KEY_BACKSLASH,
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
## Botões: A=especial, X=leve, Y=média, RB=pesada, B=agarrão, LB=ultimate. (Mapeamento ainda não testado em hardware real.)
const PAD_NAV := {
	"nav_up": [JOY_BUTTON_DPAD_UP], "nav_down": [JOY_BUTTON_DPAD_DOWN], "nav_left": [JOY_BUTTON_DPAD_LEFT], "nav_right": [JOY_BUTTON_DPAD_RIGHT],
	"nav_ok": [JOY_BUTTON_A, JOY_BUTTON_START], "nav_back": [JOY_BUTTON_B], "nav_alt": [JOY_BUTTON_Y], "pause": [JOY_BUTTON_START],
}
const PAD_AXES := {
	"nav_up": [JOY_AXIS_LEFT_Y, -1.0], "nav_down": [JOY_AXIS_LEFT_Y, 1.0], "nav_left": [JOY_AXIS_LEFT_X, -1.0], "nav_right": [JOY_AXIS_LEFT_X, 1.0],
	"p1_up": [JOY_AXIS_LEFT_Y, -1.0], "p1_down": [JOY_AXIS_LEFT_Y, 1.0], "p1_left": [JOY_AXIS_LEFT_X, -1.0], "p1_right": [JOY_AXIS_LEFT_X, 1.0],
}
const PAD_FIGHT := {
	"p1_up": JOY_BUTTON_DPAD_UP, "p1_down": JOY_BUTTON_DPAD_DOWN, "p1_left": JOY_BUTTON_DPAD_LEFT, "p1_right": JOY_BUTTON_DPAD_RIGHT,
	"p1_light": JOY_BUTTON_X, "p1_medium": JOY_BUTTON_Y, "p1_heavy": JOY_BUTTON_RIGHT_SHOULDER, "p1_grab": JOY_BUTTON_B,
	"p1_special": JOY_BUTTON_A, "p1_ult": JOY_BUTTON_LEFT_SHOULDER,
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
	}
