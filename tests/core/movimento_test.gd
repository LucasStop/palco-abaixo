extends GdUnitTestSuite

## US-02 nas regras: vão de 3 m, degrau de 1,2 m, chão que não deixa passar e
## pouso previsto igual ao pouso de verdade.

const DELTA: float = 1.0 / 30.0

var stage: Stage
var walker: Walker


func before_test() -> void:
	stage = Stage.new(load("res://data/gray.tres"), load("res://data/balance.tres"))
	walker = Walker.new(1, Balance.Who.MASON)
	stage.add_walker(walker)


func test_starts_standing() -> void:
	assert_int(walker.on).is_not_equal(Body.AIR)
	_run(10)
	assert_vector(_at()).is_equal_approx(stage.level.start, Vector3.ONE * 0.01)


func test_jump_reaches_the_height_and_distance_of_the_gdd() -> void:
	walker.move = Vector2.RIGHT
	walker.jump = true
	var from: Vector3 = _at()
	var top: float = 0.0
	stage.step(DELTA)
	while walker.on == Body.AIR:
		top = maxf(top, _at().y)
		stage.step(DELTA)
	assert_float(top).is_equal_approx(1.6, 0.05)
	assert_float(_at().x - from.x).is_equal_approx(4.0, 0.2)


## Segurar o botão não pode virar pulo atrás de pulo.
func test_holding_jump_jumps_once() -> void:
	walker.jump = true
	_run(60)
	assert_int(walker.on).is_not_equal(Body.AIR)


func test_crosses_the_longest_gap_and_climbs_the_highest_step() -> void:
	stage.place(walker, Vector3(5, 0, 0))
	walker.move = Vector2.RIGHT
	while _at().x < 7.9:
		stage.step(DELTA)
	walker.jump = true
	_run(30)
	walker.jump = false
	assert_float(_at().y).is_equal_approx(0.0, 0.01)
	assert_float(_at().x).is_greater(11.0)
	# Sem pular, o degrau segura.
	_run(90)
	assert_float(_at().x).is_equal_approx(17.0 - Stage.RADIUS, 0.01)
	walker.jump = true
	_run(30)
	assert_float(_at().y).is_equal_approx(1.2, 0.01)


func test_gap_without_jumping_is_a_fall_and_the_person_returns() -> void:
	stage.place(walker, Vector3(7.5, 0, 0))
	walker.move = Vector2.RIGHT
	while not walker.is_out():
		stage.step(DELTA)
	walker.move = Vector2.ZERO
	var ticks: int = 0
	while walker.is_out():
		stage.step(DELTA)
		ticks += 1
	assert_float(ticks * DELTA).is_equal_approx(2.0, 0.1)
	assert_vector(_at()).is_equal_approx(stage.level.start, Vector3.ONE * 0.01)
	assert_int(walker.returns).is_equal(1)


func test_stays_on_a_buoy_that_sinks() -> void:
	stage.place(walker, Vector3(26, 1.2, 0))
	_run(60)
	assert_str(stage.pieces[walker.on].data.id).is_equal("buoy_1")
	assert_float(_at().y).is_equal_approx(0.2, 0.05)
	# No ar o peso não conta: a boia sobe enquanto se pula.
	walker.jump = true
	stage.step(DELTA)
	_run(12)
	assert_float(stage.piece_named(&"buoy_1").value).is_greater(-0.75)


func test_slides_down_a_steep_seesaw() -> void:
	stage.difficulty = Balance.Difficulty.HARD
	stage.place(walker, Vector3(53.3, 1.2, 0))
	var seesaw: int = walker.on
	_run(60)
	assert_int(walker.on).is_not_equal(seesaw)


func test_closed_gate_blocks_and_open_gate_lets_through() -> void:
	stage.place(walker, Vector3(39.5, 1.2, 0))
	walker.move = Vector2.RIGHT
	_run(60)
	assert_float(_at().x).is_equal_approx(41.0 - Stage.RADIUS, 0.01)
	stage.piece_named(&"latch").value = 1.0
	_run(60)
	assert_float(_at().x).is_greater(42.0)


## Sessenta segundos de comandos sorteados em volta de cada peça, com a semente
## fixa: o pé nunca fica dentro de uma caixa nem abaixo do chão de onde não saiu.
func test_never_goes_through_the_floor() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	for spot: Vector3 in [
		Vector3(2, 0, 0),
		Vector3(20, 1.2, 0),
		Vector3(26, 1.2, 0),
		Vector3(50, 1.2, 0),
		Vector3(64.5, 0.2, 0),
		Vector3(38, 1.3, 0)
	]:
		dice.seed = int(spot.x)
		stage.place(walker, spot)
		for tick: int in 1800:
			if tick % 10 == 0:
				walker.move = Vector2.from_angle(dice.randf() * TAU)
				walker.jump = dice.randf() < 0.5
			var before: Vector3 = _at()
			var was_out: bool = walker.is_out()
			stage.step(DELTA)
			_assert_outside_boxes(before)
			if walker.is_out() and not was_out:
				stage.place(walker, spot)


func test_landing_mark_is_where_the_person_lands() -> void:
	for spot: Vector3 in [Vector3(7.8, 0, 0), Vector3(16, 0, 1), Vector3(22.8, 1.2, 0)]:
		stage.place(walker, spot)
		_run(1)
		walker.move = Vector2.RIGHT
		walker.jump = true
		stage.step(DELTA)
		var mark: Vector3 = stage.landing_of(walker)
		while walker.on == Body.AIR:
			stage.step(DELTA)
		assert_vector(_at()).is_equal_approx(mark, Vector3.ONE * 0.05)
		walker.jump = false
		walker.move = Vector2.ZERO


func test_no_landing_mark_over_the_void() -> void:
	stage.place(walker, Vector3(7.9, 0, 0))
	walker.move = Vector2(0, -1)
	stage.lift_off(walker, 1.0)
	walker.pos.z = -3.2
	assert_vector(stage.landing_of(walker)).is_equal(Vector3.INF)
	assert_float(stage.floor_below(Vector3(9.5, 1, 0))).is_equal(-INF)


## Entrada estragada vinda da rede não pode virar posição inválida.
func test_broken_input_does_not_move_anyone() -> void:
	var from: Vector3 = _at()
	walker.move = Vector2(NAN, INF)
	_run(5)
	assert_vector(_at()).is_equal_approx(from, Vector3.ONE * 0.01)
	walker.move = Vector2(900, 0)
	_run(3)
	assert_float(_at().x - from.x).is_less(0.6)


func _assert_outside_boxes(before: Vector3) -> void:
	var at: Vector3 = _at()
	for piece: Piece in stage.pieces:
		if not piece.is_wall():
			continue
		var surface: float = piece.surface_at(at, -0.05)
		if surface == -INF:
			continue
		var inside: bool = at.y < surface - 0.3 and at.y > surface - piece.data.size.y
		(
			assert_bool(inside)
			. override_failure_message("%s dentro de %s, vindo de %s" % [at, piece.data.id, before])
			. is_false()
		)


func _at() -> Vector3:
	return stage.world_of(walker)


func _run(ticks: int) -> void:
	for _tick: int in ticks:
		stage.step(DELTA)
