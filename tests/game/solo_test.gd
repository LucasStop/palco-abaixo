extends GdUnitTestSuite

## US-07: a fase abre direto, sem sala, e um robô a vence com cada um dos quatro.
## Para provar sem internet: `tests/offline.sh`.

const DELTA: float = 1.0 / 30.0
const LIMIT: int = 1800


func test_each_character_wins_alone() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var main: Main = auto_free(load(path).instantiate())
	add_child(main)
	# O teste anda o jogo à mão, sem esperar o relógio.
	NetworkTime.stop()
	for who: int in Balance.Who.values():
		main.who = who as Balance.Who
		main.play_alone()
		assert_object(main.session).is_null()
		assert_object(multiplayer.multiplayer_peer).is_instanceof(OfflineMultiplayerPeer)
		assert_int(_play(main.arena)).is_equal(Stage.Result.WON)
		assert_int(main.arena.stage.lives).is_equal(5)


## Regressão da #9: jogando, não dava para saber quem era quem.
func test_the_key_and_the_ability_of_the_character_are_on_screen() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var main: Main = auto_free(load(path).instantiate())
	add_child(main)
	NetworkTime.stop()
	var names: Array[String] = ["1 Costureira", "2 Sanfoneiro", "3 Feirante", "4 Pedreiro"]
	for index: int in Main.WHO_KEYS.size():
		var key: InputEventKey = InputEventKey.new()
		key.keycode = Main.WHO_KEYS[index]
		key.pressed = true
		main._unhandled_key_input(key)
		assert_str(main._describe()).contains(names[index]).contains("peso %d" % (index + 1))


func _play(arena: Arena) -> Stage.Result:
	var player: Player = arena.players[0]
	var bot: Bot = Bot.new(arena.stage, player.walker)
	for _tick: int in LIMIT:
		bot.think()
		player.input.move = bot.move
		player.input.jump = bot.jump
		player.input.act = bot.act
		player.simulate(DELTA)
		player.note_act()
		arena.stage.step_world(DELTA)
		if arena.stage.result != Stage.Result.NONE:
			break
	return arena.stage.result
