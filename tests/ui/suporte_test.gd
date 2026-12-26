extends GdUnitTestSuite

## US-20: "Fale com a gente" (T10) manda só o jogo e a versão, e sem navegador deixa
## o endereço para copiar.

var _main: Main
var _asked: Array[String] = []
var _copied: Array[String] = []
var _answer: Error = OK


func before_test() -> void:
	_asked.clear()
	_copied.clear()
	Options.current.license = LicenseScreen.VERSION
	SupportScreen.opener = func(address: String) -> Error:
		_asked.append(address)
		return _answer
	SupportScreen.copier = func(address: String) -> void: _copied.append(address)
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	_main = auto_free(load(path).instantiate())
	add_child(_main)
	NetworkTime.stop()


func after_test() -> void:
	SupportScreen.opener = OS.shell_open
	SupportScreen.copier = DisplayServer.clipboard_set
	Options.current.license = ""


func test_only_the_game_and_the_version_go_along() -> void:
	_answer = OK
	_main.ui.go(&"support")
	var version: String = ProjectSettings.get_setting("application/config/version")
	assert_array(_asked).contains_exactly(
		["https://tally.so/r/OQ0x98?game=stage-down&version=" + version]
	)
	var screen: SupportScreen = _main.ui.screen as SupportScreen
	assert_bool(screen.failed.visible).is_false()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(screen.back_button)


func test_without_a_browser_the_address_can_be_copied_and_tried_again() -> void:
	_answer = ERR_CANT_OPEN
	_main.ui.go(&"support")
	var screen: SupportScreen = _main.ui.screen as SupportScreen
	assert_bool(screen.failed.visible).is_true()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(screen.copy_button)
	screen.copy_button.pressed.emit()
	assert_array(_copied).contains_exactly(_asked)
	assert_str(screen.copy_button.text).is_equal("HELP_COPIED")
	_answer = OK
	screen.retry_button.pressed.emit()
	assert_int(_asked.size()).is_equal(2)
	assert_bool(screen.failed.visible or screen.retry_button.visible).is_false()


func test_from_the_pause_it_returns_to_the_pause() -> void:
	_answer = OK
	_main.play()
	_main.ui.go(&"support", {"paused": true})
	assert_bool(_main.arena.halted).is_true()
	assert_bool(_main.ui.back()).is_true()
	assert_object(_main.ui.dialog).is_instanceof(PauseDialog)
