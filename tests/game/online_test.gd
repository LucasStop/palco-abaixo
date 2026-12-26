extends GdUnitTestSuite

## US-08: o que a pessoa lê quando a sala falha ou acaba. Nada aqui usa a internet.


class QuietMain:
	extends Main
	var quits: int = 0

	func _finish_quit(_code: int) -> void:
		quits += 1


class FakeRoom:
	extends EosRoom
	var left: int = 0

	func leave() -> void:
		left += 1


func _main_in_room() -> Main:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var main: Main = auto_free(load(path).instantiate())
	main.direct = true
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
	main.play()
	assert_str(main._notes.text).is_empty()


## Fechar direto deixava a sala aberta na Epic, sem ninguém dentro.
func test_quitting_waits_for_the_room_to_close() -> void:
	var main: QuietMain = auto_free(QuietMain.new())
	main.direct = true
	add_child(main)
	NetworkTime.stop()
	var session: Session = Session.new()
	main.add_child(session)
	var room: FakeRoom = FakeRoom.new(session)
	main.add_child(room)
	room.code = "AB23C"
	main.room = room
	main.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	main.quit()
	assert_int(room.left).is_equal(1)
	assert_int(main.quits).is_equal(0)
	room.closed.emit()
	assert_int(main.quits).is_equal(1)


func test_quitting_without_a_room_is_immediate() -> void:
	var main: QuietMain = auto_free(QuietMain.new())
	main.direct = true
	add_child(main)
	NetworkTime.stop()
	main.quit()
	assert_int(main.quits).is_equal(1)


## US-08, T11: pelo menu, o fim da sala volta ao menu e diz o que houve.
func test_the_end_of_the_menu_room_goes_back_to_the_menu() -> void:
	var titles: Dictionary[Session.Reason, String] = {
		Session.Reason.HOST_LEFT: "ENDED_HOST_TITLE", Session.Reason.DROPPED: "ENDED_DROP_TITLE"
	}
	for reason: Session.Reason in titles:
		var main: Main = _main_in_room()
		main.direct = false
		main.session.ended.connect(main._on_ended)
		main._on_ended(reason)
		assert_object(main.session).is_null()
		assert_str(main.ui.screen_id).is_equal("menu")
		assert_str(main.ui.dialog.title.key).is_equal(titles[reason])


## Toda falha tem frase no formulário, que guarda o código digitado.
func test_every_failure_is_explained_on_the_form() -> void:
	var main: Main = _main_in_room()
	for failure: EosRoom.Failure in EosRoom.Failure.values():
		if failure == EosRoom.Failure.NONE:
			continue
		main.ui.go(&"friends")
		var form: FriendsScreen = main.ui.screen as FriendsScreen
		form._code = "K7M2Q"
		form._wait(true)
		main.ui.room_ended(failure, Session.Reason.CONNECT_FAILED)
		assert_str(tr(form.error_key)).is_not_equal(form.error_key)
		assert_str(form.field.text).is_equal("K7M2Q")
		assert_object(main.ui.dialog).is_null()
