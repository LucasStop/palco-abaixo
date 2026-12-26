extends GdUnitTestSuite

## US-08: o que a pessoa lê quando a sala falha ou acaba. Nada aqui usa a internet.


func _main_in_room() -> Main:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var main: Main = auto_free(load(path).instantiate())
	add_child(main)
	NetworkTime.stop()
	main.session = Session.new()
	main.add_child(main.session)
	return main


func test_the_end_of_the_room_stays_on_screen_and_the_game_goes_on() -> void:
	for reason: Session.Reason in Main.ENDINGS:
		var main: Main = _main_in_room()
		main._on_ended(reason)
		main._process(0.1)
		assert_str(main._notes.text).starts_with(Main.ENDINGS[reason])
		assert_object(main.session).is_null()
		assert_int(main.arena.players.size()).is_equal(1)


func test_every_failure_of_the_room_is_explained() -> void:
	for failure: EosRoom.Failure in EosRoom.Failure.values():
		if failure == EosRoom.Failure.NONE:
			continue
		var main: Main = _main_in_room()
		main._answer(failure)
		main._process(0.1)
		assert_str(main._notes.text).contains(Main.FAILURES[failure])
		assert_object(main.session).is_null()


func test_the_notice_leaves_when_the_player_starts_over() -> void:
	var main: Main = _main_in_room()
	main._on_ended(Session.Reason.HOST_LEFT)
	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_2
	key.pressed = true
	main._unhandled_key_input(key)
	assert_str(main._describe()).starts_with("Vidas")
