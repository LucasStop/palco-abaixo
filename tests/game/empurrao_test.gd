extends GdUnitTestSuite

## US-09: empurrão de 2 m, uma vez por segundo, e a coroa na fase seguinte.

const DELTA: float = 1.0 / 30.0
const START: Vector3 = Vector3(-2, 0, 0)

var arena: Arena


func test_push_moves_two_meters_whatever_the_character() -> void:
	for who: int in Balance.Who.values():
		_open(who)
		_tap()
		_run(30)
		assert_float(_at(1).x - START.x - 1.0).is_equal_approx(2.0, 0.01)
		assert_float(_at(0).x).is_equal_approx(START.x, 0.01)


func test_push_waits_one_second() -> void:
	_open()
	_tap()
	_run(20)
	arena.stage.place(arena.stage.walkers[1], START + Vector3(1, 0, 0))
	_tap()
	_run(5)
	assert_float(_at(1).x).is_equal_approx(START.x + 1.0, 0.01)
	_run(5)
	_tap()
	_run(15)
	assert_float(_at(1).x).is_equal_approx(START.x + 3.0, 0.01)


func test_holding_the_button_does_not_repeat() -> void:
	_open()
	arena.players[0].input.push = true
	_run(20)
	arena.stage.place(arena.stage.walkers[1], START + Vector3(1, 0, 0))
	_run(45)
	assert_float(_at(1).x).is_equal_approx(START.x + 1.0, 0.01)


func test_only_who_is_in_front_and_close() -> void:
	for off: Vector3 in [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(2, 0, 0)]:
		_open()
		arena.stage.place(arena.stage.walkers[1], START + off)
		_tap()
		_run(15)
		assert_vector(_at(1)).is_equal_approx(START + off, Vector3.ONE * 0.01)


func test_who_just_came_back_is_safe() -> void:
	_open()
	var other: Walker = arena.stage.walkers[1]
	arena.stage.place(other, Vector3(0, -50, 0))
	_run(65)
	assert_bool(other.is_out()).is_false()
	arena.stage.place(other, START + Vector3(1, 0, 0))
	_tap()
	_run(15)
	assert_float(_at(1).x).is_equal_approx(START.x + 1.0, 0.01)
	_run(50)
	_tap()
	_run(15)
	assert_float(_at(1).x).is_equal_approx(START.x + 3.0, 0.01)


func test_the_crown_is_worn_in_the_next_level() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var main: Main = auto_free(load(path).instantiate())
	main.direct = true
	add_child(main)
	NetworkTime.stop()
	main._begin({1: Balance.Who.MASON, 2: Balance.Who.VENDOR}, &"gray", Balance.Difficulty.EASY, 2)
	assert_array(_crowns(main)).is_equal([false, false])
	main.arena.stage.taken = [2, 0, 2, 1, 0]
	_end(main, Stage.Result.WON)
	assert_array(_crowns(main)).is_equal([false, true])
	assert_int(main.arena.stage.found_shards().size()).is_equal(0)
	# Recomeçar por falta de vidas é a mesma fase: a coroa fica.
	_end(main, Stage.Result.LOST)
	assert_array(_crowns(main)).is_equal([false, true])
	main.arena.stage.taken = [2, 1, 0, 0, 0]
	_end(main, Stage.Result.WON)
	assert_array(_crowns(main)).is_equal([true, true])


func _end(main: Main, result: Stage.Result) -> void:
	main.arena.stage.result = result
	main._process(0.01)
	main._process(Main.END_SECONDS)


func _crowns(main: Main) -> Array:
	return main.arena.players.map(func(player: Player) -> bool: return player.crown.visible)


## A pessoa 1 olha para a 2, um metro à frente.
func _open(who: int = Balance.Who.VENDOR) -> void:
	if arena != null and is_instance_valid(arena):
		arena.free()
	arena = auto_free(
		Arena.new(
			load("res://data/gray.tres"),
			Balance.Difficulty.MEDIUM,
			{1: Balance.Who.SEAMSTRESS, 2: who}
		)
	)
	add_child(arena)
	arena.stage.place(arena.stage.walkers[0], START)
	arena.stage.place(arena.stage.walkers[1], START + Vector3(1, 0, 0))


func _tap() -> void:
	arena.players[0].input.push = true
	_run(1)
	arena.players[0].input.push = false


func _run(ticks: int) -> void:
	for _tick: int in ticks:
		for player: Player in arena.players:
			player.simulate(DELTA)
			player.note_act()
		arena.stage.step_world(DELTA)


func _at(index: int) -> Vector3:
	return arena.stage.world_of(arena.stage.walkers[index])
