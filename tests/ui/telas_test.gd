extends GdUnitTestSuite

## US-07, US-04, US-06 e US-19: da licença ao fim de fase, sozinho, só com o teclado
## ou só com o controle, sempre pelos botões.

const DELTA: float = 1.0 / 30.0

var _main: Main
var _pad: bool


func before_test() -> void:
	Options.current.license = LicenseScreen.VERSION
	HudScreen.learned.clear()


func after_test() -> void:
	Options.current.load_file()
	Options.current.license = ""


func _open(pad: bool) -> void:
	_pad = pad
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	_main = auto_free(load(path).instantiate())
	add_child(_main)
	# O teste anda o jogo à mão, sem esperar o relógio.
	NetworkTime.stop()


## Aperta e solta, como a pessoa faria, no aparelho deste teste.
func _press(key: Key, button: JoyButton) -> void:
	# O foco anda pela posição dos botões, que só existe depois de um quadro.
	await get_tree().process_frame
	for pressed: bool in [true, false]:
		if _pad:
			var push: InputEventJoypadButton = InputEventJoypadButton.new()
			push.device = 0
			push.button_index = button
			push.pressed = pressed
			get_viewport().push_input(push)
		else:
			var tap: InputEventKey = InputEventKey.new()
			tap.keycode = key
			tap.physical_keycode = key
			tap.pressed = pressed
			get_viewport().push_input(tap)


func _accept() -> void:
	await _press(KEY_ENTER, JOY_BUTTON_A)


func _back() -> void:
	await _press(KEY_ESCAPE, JOY_BUTTON_B)


func _pause() -> void:
	await _press(KEY_ESCAPE, JOY_BUTTON_START)


func _id() -> StringName:
	return _main.ui.screen_id


func _hud() -> HudScreen:
	return _main.ui.screen as HudScreen


func test_from_the_license_to_the_end_with_one_device(
	pad: bool, _test_parameters: Array = [[false], [true]]
) -> void:
	Options.current.license = ""
	_open(pad)
	assert_str(_id()).is_equal("license")
	assert_int(_main.arena.players.size()).is_zero()
	await _accept()
	assert_str(Options.current.license).is_equal(LicenseScreen.VERSION)
	assert_str(_id()).is_equal("menu")
	await _accept()
	assert_str(_id()).is_equal("map")
	# Escolher a cidade leva ao botão de jogar.
	await _accept()
	await _accept()
	assert_str(_id()).is_equal("pick")
	# De "Começar" até o cartão do Pedreiro, que fica logo acima.
	await _press(KEY_UP, JOY_BUTTON_DPAD_UP)
	await _accept()
	assert_int(_main.who).is_equal(Balance.Who.MASON)
	(_main.ui.screen as PickScreen).start_button.grab_focus()
	await _accept()
	assert_str(_id()).is_equal("before")
	# Uma página por vez; a última entra na fase.
	for page: int in CityStory.of(&"torres").before.size():
		await _accept()
	assert_str(_id()).is_equal("hud")
	assert_int(_main.arena.players[0].walker.who).is_equal(Balance.Who.MASON)
	_main.arena.stage.result = Stage.Result.LOST
	_main._process(Main.END_SECONDS)
	assert_str(_id()).is_equal("result")
	await _accept()
	assert_str(_id()).is_equal("hud")
	assert_int(_main.arena.stage.lives).is_equal(5)
	assert_int(_main.arena.stage.result).is_equal(Stage.Result.NONE)


func test_the_pause_stops_the_level_and_leaving_asks_first(
	pad: bool, _test_parameters: Array = [[false], [true]]
) -> void:
	_open(pad)
	_main.play()
	assert_bool(_main.arena.halted).is_false()
	await _pause()
	assert_bool(_main.arena.halted).is_true()
	assert_bool(PlayerInput.blocked).is_true()
	var before: Vector3 = _main.arena.players[0].walker.pos
	_main.arena.players[0]._rollback_tick(DELTA, 1, true)
	assert_vector(_main.arena.players[0].walker.pos).is_equal(before)
	await _back()
	assert_object(_main.ui.dialog).is_null()
	assert_bool(_main.arena.halted).is_false()
	await _pause()
	for step: int in 3:
		await _press(KEY_DOWN, JOY_BUTTON_DPAD_DOWN)
	await _accept()
	# A confirmação começa no botão que não perde nada.
	assert_str(_main.ui.dialog.title.key).is_equal("LEAVE_TITLE")
	await _accept()
	assert_str(_id()).is_equal("hud")
	PauseDialog.ask_leave(_main.ui)
	await _press(KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT)
	await _accept()
	assert_str(_id()).is_equal("map")
	await _back()
	assert_str(_id()).is_equal("menu")


func test_the_difficulty_changes_the_lives_on_screen() -> void:
	_open(false)
	for level: int in [Balance.Difficulty.EASY, Balance.Difficulty.HARD]:
		_main.ui.go(&"pick")
		var pick: PickScreen = _main.ui.screen as PickScreen
		pick.levels.chosen.emit(level)
		assert_int(_main.difficulty).is_equal(level)
		var expected: int = _main.arena.stage.balance.lives[level]
		assert_str(pick.lives.text).contains(str(expected))
		_main.play()
		assert_int(_main.arena.stage.lives).is_equal(expected)


## Regressão da #9: jogando, não dava para saber quem era quem.
func test_the_hud_says_who_is_playing_and_the_weight() -> void:
	_open(false)
	for who: int in Balance.Who.values():
		_main.who = who as Balance.Who
		_main.play()
		assert_str(_hud().weight.text).contains(str(who + 1))
		var words: Array = _hud().me.find_children("*", "UiLabel", true, false)
		var keys: Array = words.map(func(label: UiLabel) -> String: return label.key)
		assert_array(keys).contains([WhoCard.NAMES[who]])


func test_the_hud_follows_the_level() -> void:
	_open(false)
	_main.who = Balance.Who.SEAMSTRESS
	_main.play()
	var stage: Stage = _main.arena.stage
	var me: Walker = stage.walkers[0]
	_hud()._process(0.0)
	assert_bool(_hud().notices.has(&"last")).is_false()
	stage.lives = 1
	me.out_for = 0.1
	_hud()._process(0.0)
	assert_bool(_hud().notices.has(&"last")).is_true()
	assert_bool(_hud().notices.has(&"fell")).is_true()
	me.out_for = 0.0
	me.flag = 0
	_hud()._process(0.0)
	assert_bool(_hud().notices.has(&"flag")).is_true()
	_hud()._process(HudScreen.FLAG_SECONDS)
	assert_bool(_hud().notices.has(&"flag")).is_false()


## A placa mostra quanto pesa e quanto falta, e some quando a pessoa sai.
func test_the_lock_shows_the_missing_weight() -> void:
	_open(false)
	_main.who = Balance.Who.SEAMSTRESS
	_main.play()
	var stage: Stage = _main.arena.stage
	var is_plate: Callable = func(piece: Piece) -> bool:
		return piece.data.kind == SolidData.Kind.PLATE
	var index: int = stage.pieces.find_custom(is_plate)
	stage.walkers[0].on = index
	_hud()._process(0.0)
	assert_array(_hud().signs.keys()).contains_exactly([index])
	var line: Node = _hud().signs[index].get_child(0)
	assert_str((line.get_child(1) as UiLabel).text).is_equal("1 de 3")
	# Com peso de sobra e a trava ainda sem abrir, a placa dizia "Falta -1".
	stage.walkers[0].who = Balance.Who.MASON
	_hud()._process(0.0)
	assert_str((line.get_child(1) as UiLabel).text).is_equal("4 de 3")
	assert_str((line.get_child(2) as UiLabel).text).is_equal("Abriu")
	stage.walkers[0].on = -1
	_hud()._process(0.0)
	assert_dict(_hud().signs).is_empty()


func test_the_tip_leaves_after_the_person_does_it() -> void:
	_open(false)
	_main.who = Balance.Who.VENDOR
	_main.play()
	assert_bool(_hud().notices.has(&"tip_jump")).is_true()
	_main.arena.stage.walkers[0].jump = true
	_hud()._process(0.0)
	assert_bool(_hud().notices.has(&"tip_jump")).is_false()
	_main.play()
	assert_bool(_hud().notices.has(&"tip_jump")).is_false()


func test_captions_can_be_turned_off() -> void:
	_open(false)
	_main.play()
	Options.current.captions = false
	_hud().show_caption("SIGN_OPEN")
	assert_bool(_hud().caption.visible).is_false()
	Options.current.captions = true
	_hud().show_caption("SIGN_OPEN")
	assert_str(_hud().caption_text.text).is_equal("[Abriu]")


## O nome da fase vem pela rede e vira caminho de arquivo.
func test_an_unknown_level_is_refused() -> void:
	_open(false)
	_main.play()
	var before: Arena = _main.arena
	await (
		assert_error(func() -> void: _main._begin({1: 0}, &"../gray", 0, 9))
		. is_push_error("fase desconhecida")
	)
	assert_object(_main.arena).is_same(before)


## Toda chave usada nas telas tem texto.
func test_every_text_exists() -> void:
	var used: RegEx = RegEx.create_from_string('"([A-Z]+(?:_[A-Z]+)+)"')
	for folder: String in ["res://ui/", "res://ui/screens/", "res://ui/components/"]:
		for file: String in DirAccess.get_files_at(folder):
			if not file.ends_with(".gd"):
				continue
			for found: RegExMatch in used.search_all(FileAccess.get_file_as_string(folder + file)):
				var key: String = found.get_string(1)
				if key.ends_with("_WON"):
					continue
				assert_str(tr(key)).override_failure_message(key + " em " + file).is_not_equal(key)


## US-04: o convidado vê a dificuldade da sala, mas não muda.
func test_the_guest_sees_the_difficulty_but_cannot_change_it() -> void:
	var levels: Segmented = auto_free(Segmented.new(PickScreen.LEVELS, Balance.Difficulty.EASY))
	add_child(levels)
	levels.lock()
	levels.show_value(Balance.Difficulty.HARD)
	for option: Button in levels.get_children():
		assert_bool(option.disabled).is_equal(option != levels.selected())
	assert_bool(levels.selected().button_pressed).is_true()


## US-08: o código entra só pelo teclado, sem mouse e sem as letras da tela.
func test_a_room_code_is_typed_with_the_keyboard_alone() -> void:
	_open(false)
	_main._enet = "127.0.0.1"
	_main.ui.go(&"friends")
	var form: FriendsScreen = _main.ui.screen as FriendsScreen
	await _press(KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT)
	await _press(KEY_UP, JOY_BUTTON_DPAD_UP)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(form.field)
	for letter: String in "k7m2q":
		await _type(letter)
	assert_str(form.field.text).is_equal("K7M2Q")
	await _accept()
	assert_bool(form.waiting).is_true()
	await _back()
	assert_bool(form.waiting).is_false()


## GDD §5: o clique do meio passa pela tela da fase e aponta o chão.
func test_a_middle_click_points_through_the_hud() -> void:
	_open(false)
	_main.play()
	assert_str(_id()).is_equal("hud")
	await get_tree().process_frame
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_MIDDLE
		click.pressed = pressed
		click.position = Vector2(get_window().size) / 2.0
		Input.parse_input_event(click)
		Input.flush_buffered_events()
		await get_tree().process_frame
	assert_dict(_main.pings.spots).contains_keys([1])


func _type(letter: String) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = OS.find_keycode_from_string(letter.to_upper())
		event.physical_keycode = event.keycode
		event.unicode = letter.unicode_at(0)
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame
