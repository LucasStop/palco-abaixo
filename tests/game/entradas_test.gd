extends GdUnitTestSuite

## Teclado e controle chegam iguais aos comandos do personagem.

var input: PlayerInput


func before_test() -> void:
	input = auto_free(PlayerInput.new())
	add_child(input)


func after_test() -> void:
	PlayerInput.blocked = false
	Options.current.hold_grab = false
	for action: StringName in Controls.KEYS:
		Input.action_release(action)


func test_keyboard_moves_and_jumps() -> void:
	_key(KEY_D, true)
	_key(KEY_SPACE, true)
	input.gather()
	assert_vector(input.move).is_equal_approx(Vector2.RIGHT, Vector2.ONE * 0.01)
	assert_bool(input.jump).is_true()
	_key(KEY_D, false)
	_key(KEY_SPACE, false)
	input.gather()
	assert_vector(input.move).is_equal(Vector2.ZERO)
	assert_bool(input.jump).is_false()


func test_gamepad_moves_and_jumps() -> void:
	_stick(JOY_AXIS_LEFT_Y, -1.0)
	_button(JOY_BUTTON_A, true)
	input.gather()
	assert_vector(input.move).is_equal_approx(Vector2.UP, Vector2.ONE * 0.01)
	assert_bool(input.jump).is_true()
	_stick(JOY_AXIS_LEFT_Y, 0.0)
	_button(JOY_BUTTON_A, false)


func test_stick_at_rest_does_not_walk() -> void:
	_stick(JOY_AXIS_LEFT_X, 0.1)
	input.gather()
	assert_vector(input.move).is_equal(Vector2.ZERO)


func test_grab_on_keyboard_and_gamepad() -> void:
	_key(KEY_E, true)
	input.gather()
	assert_bool(input.act).is_true()
	_key(KEY_E, false)
	_button(JOY_BUTTON_X, true)
	input.gather()
	assert_bool(input.act).is_true()
	_button(JOY_BUTTON_X, false)
	input.gather()
	assert_bool(input.act).is_false()


func test_push_on_keyboard_and_gamepad() -> void:
	_key(KEY_F, true)
	input.gather()
	assert_bool(input.push).is_true()
	_key(KEY_F, false)
	_button(JOY_BUTTON_Y, true)
	input.gather()
	assert_bool(input.push).is_true()
	_button(JOY_BUTTON_Y, false)
	input.gather()
	assert_bool(input.push).is_false()


func test_skill_on_keyboard_and_gamepad() -> void:
	_key(KEY_CTRL, true)
	input.gather()
	assert_bool(input.skill).is_true()
	_key(KEY_CTRL, false)
	_button(JOY_BUTTON_B, true)
	input.gather()
	assert_bool(input.skill).is_true()
	_button(JOY_BUTTON_B, false)
	input.gather()
	assert_bool(input.skill).is_false()


## A tela é mais rápida que a rede: um toque curto não pode sumir entre dois passos.
func test_short_tap_is_not_lost() -> void:
	_key(KEY_SPACE, true)
	input._process(0.0)
	_key(KEY_SPACE, false)
	input.gather()
	assert_bool(input.jump).is_true()
	input.gather()
	assert_bool(input.jump).is_false()


func test_a_menu_on_top_stops_the_character() -> void:
	_key(KEY_D, true)
	_key(KEY_E, true)
	PlayerInput.blocked = true
	input._process(0.0)
	input.gather()
	assert_vector(input.move).is_equal(Vector2.ZERO)
	assert_bool(input.act).is_false()
	# O botão que fechou o menu só volta a valer depois de solto.
	PlayerInput.blocked = false
	input.gather()
	assert_vector(input.move).is_equal_approx(Vector2.RIGHT, Vector2.ONE * 0.01)
	assert_bool(input.act).is_false()
	_key(KEY_E, false)
	input._process(0.0)
	_key(KEY_E, true)
	input.gather()
	assert_bool(input.act).is_true()
	_key(KEY_D, false)
	_key(KEY_E, false)


## Cada `true` precisa vir depois de um `false`: é a borda que vale como toque.
func test_hold_and_release_sends_one_tap_each() -> void:
	Options.current.hold_grab = true
	var loaded: Array[bool] = [false]
	input.is_loaded = func() -> bool: return loaded[0]
	_key(KEY_E, true)
	assert_array(_acts(3)).is_equal([true, false, false])
	loaded[0] = true
	_key(KEY_E, false)
	assert_array(_acts(3)).is_equal([true, false, false])
	loaded[0] = false
	_key(KEY_E, true)
	assert_array(_acts(2)).is_equal([true, false])
	_key(KEY_E, false)
	assert_array(_acts(2)).is_equal([false, false])


func _acts(ticks: int) -> Array[bool]:
	var seen: Array[bool] = []
	for _tick: int in ticks:
		input.gather()
		seen.append(input.act)
	return seen


func _key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	_send(event)


func _button(code: JoyButton, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = code
	event.pressed = pressed
	_send(event)


func _stick(axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	_send(event)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
