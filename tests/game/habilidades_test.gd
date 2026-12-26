extends GdUnitTestSuite

## US-04: o que cada um dos quatro faz, com os números do GDD. O arremesso do
## feirante, com o de todos, está em `agarrar_test.gd`.

const DELTA: float = 1.0 / 30.0
const START: Vector3 = Vector3(-3, 0, 0)
const LEVEL: LevelData = preload("res://data/gray.tres")

var arena: Arena


func test_only_the_accordionist_jumps_again_and_only_once() -> void:
	for who: int in Balance.Who.values():
		_open(who)
		_keys().jump = true
		_run(1)
		_keys().jump = false
		_run(11)
		var from: float = _height()
		_keys().jump = true
		_run(1)
		_keys().jump = false
		var top: float = _top_of_flight()
		var gain: float = 1.2 if who == Balance.Who.ACCORDIONIST else 0.0
		assert_float(top - from).is_equal_approx(gain, 0.1)
		_keys().jump = true
		_run(1)
		assert_float(_height()).is_less(top + 0.01)


func test_second_jump_comes_back_after_landing() -> void:
	_open(Balance.Who.ACCORDIONIST)
	for _turn: int in 2:
		for _press: int in 2:
			_keys().jump = true
			_run(1)
			_keys().jump = false
			_run(8)
		assert_float(_top_of_flight()).is_greater(1.9)
		_run(60)
		assert_int(_walker().on).is_not_equal(Body.AIR)


func test_only_the_seamstress_glides_while_holding_jump() -> void:
	for who: int in Balance.Who.values():
		_open(who)
		arena.stage.place(_walker(), Vector3(-3, 4, 0))
		_keys().jump = true
		_run(15)
		var from: float = _height()
		_run(10)
		var speed: float = (from - _height()) / (10 * DELTA)
		if who == Balance.Who.SEAMSTRESS:
			assert_float(speed).is_equal_approx(1.5, 0.01)
			_keys().jump = false
			_run(10)
			assert_float(from - _height()).is_greater(1.5)
		else:
			assert_float(speed).is_greater(3.0)


func test_slam_sinks_the_floor_for_a_second() -> void:
	var weights: Array[int] = [1, 2, 3, 8]
	for who: int in Balance.Who.values():
		_open(who)
		var buoy: Piece = arena.stage.piece_named(&"buoy_1")
		arena.stage.place(_walker(), buoy.data.top)
		_run(90)
		var rest: float = buoy.value
		_keys().skill = true
		_run(1)
		assert_int(arena.stage.weight_of(_walker())).is_equal(weights[who])
		_run(27)
		if who == Balance.Who.MASON:
			assert_float(buoy.value).is_less(rest - 0.8)
		else:
			assert_float(buoy.value).is_equal_approx(rest, 0.001)
		# Segurar o botão não repete a pancada.
		_run(90)
		assert_float(buoy.value).is_equal_approx(rest, 0.001)


func test_slam_needs_the_ground() -> void:
	_open(Balance.Who.MASON)
	_keys().jump = true
	_run(3)
	_keys().skill = true
	_run(1)
	assert_int(arena.stage.weight_of(_walker())).is_equal(4)


func _open(who: int) -> void:
	if arena != null and is_instance_valid(arena):
		arena.free()
	arena = auto_free(Arena.new(LEVEL, Balance.Difficulty.MEDIUM, {1: who}))
	add_child(arena)
	arena.stage.place(_walker(), START)


func _run(ticks: int) -> void:
	for _tick: int in ticks:
		arena.players[0].simulate(DELTA)
		arena.stage.step_world(DELTA)


func _top_of_flight() -> float:
	var top: float = _height()
	for _tick: int in 30:
		_run(1)
		if _height() < top:
			break
		top = _height()
	return top


func _height() -> float:
	return arena.stage.world_of(_walker()).y


func _walker() -> Walker:
	return arena.players[0].walker


func _keys() -> PlayerInput:
	return arena.players[0].input
