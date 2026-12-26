extends GdUnitTestSuite

## US-19: a tela de opções (T08), com eventos como os de um aparelho.

var _main: Main
var _ui: Interface
var _screen: OptionsScreen
var _path: String


func before_test() -> void:
	_path = Options.path
	# Uma pasta por processo: as partes da suíte dividem a `user://`.
	Options.path = "user://options_screen_%d.cfg" % OS.get_process_id()
	Options.current.load_file()
	Options.current.license = LicenseScreen.VERSION
	LastDevice.last_used = InputDevice.Kind.KEYBOARD
	LastDevice.last_pad = InputDevice.Kind.XBOX
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	_main = auto_free(load(path).instantiate())
	add_child(_main)
	NetworkTime.stop()
	_ui = _main.ui
	_ui.go(&"options")
	_screen = _ui.screen
	await _frames()


func after_test() -> void:
	DirAccess.remove_absolute(Options.path)
	Options.current.load_file()
	Options.path = _path
	Options.current.license = ""
	LastDevice.last_used = InputDevice.Kind.KEYBOARD


func test_opens_on_sound_with_focus_on_back_and_b_returns_to_the_menu() -> void:
	assert_str(_screen.tabs.value).is_equal("sound")
	assert_object(_focused()).is_same(_screen.back_button)
	await _tap(JOY_BUTTON_B)
	assert_str(_ui.screen_id).is_equal("menu")


## Da pausa para as opções e de volta, com a fase parada o tempo todo.
func test_from_the_pause_it_returns_to_the_pause() -> void:
	_main.play()
	PauseDialog.open(_ui)
	await _walk_to(func(button: Button) -> bool: return button.text == "MENU_OPTIONS")
	await _key(KEY_ENTER)
	assert_str(_ui.screen_id).is_equal("options")
	assert_bool(_main.arena.halted).is_true()
	await _key(KEY_ESCAPE)
	assert_str(_ui.screen_id).is_equal("hud")
	assert_object(_ui.dialog).is_instanceof(PauseDialog)
	assert_bool(_main.arena.halted).is_true()


func test_volume_applies_and_is_saved_at_once() -> void:
	(_named(&"volume_music") as HSlider).grab_focus()
	# No controle, o deslizante lê o estado do `Input`, e não só o evento.
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = JOY_BUTTON_DPAD_LEFT
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _frames()
	assert_float(Options.current.volume_music).is_equal_approx(0.9, 0.001)
	await _key(KEY_LEFT)
	var bus: int = AudioServer.get_bus_index(&"Music")
	assert_float(AudioServer.get_bus_volume_linear(bus)).is_equal_approx(0.8, 0.001)
	Options.current.load_file()
	assert_float(Options.current.volume_music).is_equal_approx(0.8, 0.001)


func test_every_choice_applies_and_persists() -> void:
	_screen.show_tab("game")
	var picks: Dictionary[StringName, int] = {
		&"text_scale": 2, &"reduce_motion": 0, &"fullscreen": 0, &"hold_grab": 1
	}
	for option: StringName in picks:
		(_named(option).get_child(picks[option]) as Button).pressed.emit()
	_screen.show_tab("sound")
	(_named(&"captions").get_child(1) as Button).pressed.emit()
	assert_int(_screen.back_button.get_theme_font_size(&"font_size")).is_greater(
		Interface.THEME.default_font_size
	)
	Options.current.load_file()
	assert_float(Options.current.text_scale).is_equal(1.5)
	assert_bool(Options.current.captions).is_false()
	for option: StringName in [&"reduce_motion", &"fullscreen", &"hold_grab"]:
		assert_bool(Options.current.get(option)).override_failure_message(option).is_true()


func test_releasing_the_button_that_opened_does_not_choose() -> void:
	_screen.show_tab("keyboard")
	_screen.keys[&"jump"].grab_focus()
	await _key(KEY_ENTER)
	assert_str(_screen.listening).is_equal(&"jump")
	await _key(KEY_J)
	assert_array(Controls.codes_of(&"jump", false)).contains_exactly(["key:%d" % KEY_J])
	assert_str(_screen.keys[&"jump"].text).is_equal("J")
	Options.current.load_file()
	assert_array(Controls.codes_of(&"jump", false)).contains_exactly(["key:%d" % KEY_J])


func test_while_listening_for_a_key_the_pad_does_not_choose_or_navigate() -> void:
	_screen.show_tab("keyboard")
	var row: Button = _screen.keys[&"jump"]
	row.grab_focus()
	_screen.listen(&"jump")
	await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_A)
	assert_object(_focused()).is_same(row)
	assert_str(_screen.listening).is_equal(&"jump")
	await _key(KEY_ESCAPE)
	assert_str(_screen.listening).is_empty()
	assert_str(_ui.screen_id).is_equal("options")


func test_arrow_keys_can_be_bound_and_a_held_one_does_not_move_focus() -> void:
	_screen.show_tab("keyboard")
	var row: Button = _screen.keys[&"up"]
	row.grab_focus()
	row.pressed.emit()
	_send(_key_event(KEY_DOWN, true))
	var echo: InputEventKey = _key_event(KEY_DOWN, true)
	echo.echo = true
	_send(echo)
	_send(_key_event(KEY_DOWN, false))
	await _frames()
	assert_object(_focused()).is_same(row)
	assert_array(Controls.codes_of(&"up", false)).contains_exactly(["key:%d" % KEY_DOWN])


func test_a_mouse_button_can_be_bound() -> void:
	_screen.show_tab("keyboard")
	_screen.listen(&"point")
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	_send(click)
	assert_array(Controls.codes_of(&"point", false)).contains_exactly(["mouse:2"])


func test_conflict_swaps_both_or_cancels() -> void:
	_screen.show_tab("keyboard")
	_screen.listen(&"jump")
	await _key(KEY_E)
	assert_str(_screen.conflict).is_equal(&"act")
	assert_str(_screen.keys[&"jump"].text).is_equal("E")
	assert_str(_screen.notice.label.key).is_equal("OPT_CONFLICT")
	assert_object(_focused()).is_same(_screen.swap_button)
	assert_bool(_screen.back_button.visible or _screen.restore_button.visible).is_false()
	await _key(KEY_ESCAPE)
	assert_str(_screen.conflict).is_empty()
	assert_str(_screen.keys[&"jump"].text).is_equal("INPUT_SPACE")
	_screen.listen(&"jump")
	await _key(KEY_E)
	await _key(KEY_ENTER)
	assert_str(_screen.keys[&"jump"].text).is_equal("E")
	assert_str(_screen.keys[&"act"].text).is_equal("INPUT_SPACE")
	Options.current.load_file()
	assert_array(Controls.codes_of(&"act", false)).contains_exactly(["key:%d" % KEY_SPACE])


func test_pad_rows_bind_buttons_including_b_and_start_cancels() -> void:
	_screen.show_tab("pad")
	assert_bool(_screen.keys.has(&"up")).is_false()
	_screen.keys[&"jump"].grab_focus()
	await _tap(JOY_BUTTON_A)
	assert_str(_screen.listening).is_equal(&"jump")
	await _tap(JOY_BUTTON_START)
	assert_str(_screen.listening).is_empty()
	assert_array(Controls.codes_of(&"jump", true)).contains_exactly(["button:0"])
	_screen.listen(&"jump")
	await _key(KEY_J)
	assert_str(_screen.listening).is_equal(&"jump")
	await _tap(JOY_BUTTON_B)
	assert_str(_screen.conflict).is_equal(&"skill")
	await _tap(JOY_BUTTON_A)
	assert_array(Controls.codes_of(&"jump", true)).contains_exactly(["button:1"])
	assert_array(Controls.codes_of(&"skill", true)).contains_exactly(["button:0"])
	assert_array(Controls.codes_of(&"jump", false)).contains_exactly(["key:%d" % KEY_SPACE])


## O ícone segue a marca do último controle, sem reabrir a tela.
func test_the_icons_follow_the_pad() -> void:
	_screen.show_tab("pad")
	var prompt: Prompt = _screen.keys[&"jump"].get_child(0).get_child(0)
	assert_str(prompt.icon).is_equal("xbox_a")
	LastDevice.last_pad = InputDevice.Kind.PLAYSTATION
	LastDevice.changed.emit(InputDevice.Kind.PLAYSTATION)
	assert_str(prompt.icon).is_equal("ps_cross")


func test_restore_only_touches_the_side_on_screen() -> void:
	Controls.assign(&"jump", false, ["key:%d" % KEY_J])
	Controls.assign(&"jump", true, ["button:3"])
	_screen.show_tab("keyboard")
	_screen.restore_button.pressed.emit()
	assert_array(Controls.codes_of(&"jump", false)).contains_exactly(["key:%d" % KEY_SPACE])
	assert_array(Controls.codes_of(&"jump", true)).contains_exactly(["button:3"])
	assert_str(_screen.notice.label.key).is_equal("OPT_RESTORED")


func test_everything_is_reachable_with_the_keyboard_and_with_the_pad() -> void:
	for pad: bool in [false, true]:
		for tab: Array in OptionsScreen.TABS:
			_screen.show_tab(tab[0])
			await _assert_all_reachable(pad, "%s controle=%s" % [tab[0], pad])


## O acordo da Epic pede a licença e os avisos ao alcance de quem joga.
func test_the_license_can_be_read_and_scrolled() -> void:
	_screen.show_tab("about")
	await _walk_to(func(button: Button) -> bool: return button.text == "OPT_READ_LICENSE")
	await _key(KEY_ENTER)
	var reader: ReadScreen = _ui.screen as ReadScreen
	assert_str(reader.text.text).contains("Versão da licença: " + LicenseScreen.VERSION)
	await _frames()
	Input.action_press(&"ui_down")
	reader._process(0.1)
	Input.action_release(&"ui_down")
	assert_float(reader.text.get_v_scroll_bar().value).is_greater(0.0)
	await _tap(JOY_BUTTON_B)
	assert_str((_ui.screen as OptionsScreen).tabs.value).is_equal("about")


func _named(option: StringName) -> Control:
	return _screen.find_child(option, true, false)


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func _frames() -> void:
	for step: int in 2:
		await get_tree().process_frame


func _send(event: InputEvent) -> void:
	get_viewport().push_input(event)


func _key_event(key: Key, pressed: bool) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	return event


func _key(key: Key) -> void:
	for pressed: bool in [true, false]:
		_send(_key_event(key, pressed))
	await _frames()


func _tap(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		_send(event)
	await _frames()


## Busca em largura pelas quatro direções, com eventos, a partir do foco atual.
func _explore(pad: bool) -> Dictionary[Control, Array]:
	await _frames()
	var paths: Dictionary[Control, Array] = {_focused(): []}
	var queue: Array[Control] = [_focused()]
	while not queue.is_empty():
		var from: Control = queue.pop_front()
		for direction: int in 4:
			# No controle deslizante esquerda e direita mudam o valor.
			if from is Slider and direction >= 2:
				continue
			from.grab_focus()
			await _step(pad, direction)
			var to: Control = _focused()
			if not paths.has(to):
				paths[to] = paths[from] + [direction]
				queue.append(to)
	return paths


func _step(pad: bool, direction: int) -> void:
	if pad:
		await _tap((JOY_BUTTON_DPAD_UP + direction) as JoyButton)
	else:
		await _key([KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT][direction])


func _assert_all_reachable(pad: bool, where: String) -> void:
	_screen.back_button.grab_focus()
	var reached: Dictionary[Control, Array] = await _explore(pad)
	for found: Node in _screen.find_children("*", "Control", true, false):
		var control: Control = found
		if control.focus_mode != Control.FOCUS_ALL or not control.is_visible_in_tree():
			continue
		if control is ScrollBar:
			continue
		var shown: String = control.text if control is Button else str(control.name)
		assert_bool(reached.has(control)).override_failure_message(where + ": " + shown).is_true()


## Vai até o botão só com as setas, a partir de onde o foco está.
func _walk_to(wanted: Callable) -> void:
	await _frames()
	var start: Control = _focused()
	var paths: Dictionary[Control, Array] = await _explore(false)
	for target: Control in paths:
		if target is Button and wanted.call(target):
			start.grab_focus()
			for direction: int in paths[target]:
				await _step(false, direction)
			assert_object(_focused()).is_same(target)
			return
	fail("botão não alcançado")
