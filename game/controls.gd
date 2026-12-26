class_name Controls
extends RefCounted

## Teclas e botões padrão da seção 5 do GDD. Só entram aqui as ações que o jogo já
## usa; a troca de teclas vem com as opções (US-19).

## Qualquer controle: o número que o sistema dá a cada um varia.
const ANY_GAMEPAD: int = -1
const KEYS: Dictionary[StringName, Key] = {
	&"left": KEY_A,
	&"right": KEY_D,
	&"up": KEY_W,
	&"down": KEY_S,
	&"jump": KEY_SPACE,
	&"act": KEY_E,
	&"skill": KEY_CTRL,
	&"push": KEY_F,
}
const BUTTONS: Dictionary[StringName, JoyButton] = {
	&"jump": JOY_BUTTON_A,
	&"act": JOY_BUTTON_X,
	&"skill": JOY_BUTTON_B,
	&"push": JOY_BUTTON_Y,
}
const STICK: Dictionary[StringName, Array] = {
	&"left": [JOY_AXIS_LEFT_X, -1.0],
	&"right": [JOY_AXIS_LEFT_X, 1.0],
	&"up": [JOY_AXIS_LEFT_Y, -1.0],
	&"down": [JOY_AXIS_LEFT_Y, 1.0],
}


static func register() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		var key: InputEventKey = InputEventKey.new()
		# Tecla física: WASD fica no mesmo lugar em qualquer teclado.
		key.physical_keycode = KEYS[action]
		InputMap.action_add_event(action, key)
		if BUTTONS.has(action):
			var button: InputEventJoypadButton = InputEventJoypadButton.new()
			button.device = ANY_GAMEPAD
			button.button_index = BUTTONS[action]
			InputMap.action_add_event(action, button)
		if STICK.has(action):
			var stick: InputEventJoypadMotion = InputEventJoypadMotion.new()
			stick.device = ANY_GAMEPAD
			stick.axis = STICK[action][0]
			stick.axis_value = STICK[action][1]
			InputMap.action_add_event(action, stick)
