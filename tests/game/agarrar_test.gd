extends GdUnitTestSuite

## US-03: agarrar soma peso e atrasa, arremesso cai na distância da tabela, colega
## se solta ao pular e objeto que cai da fase volta.

const DELTA: float = 1.0 / 30.0
const START: Vector3 = Vector3(-3, 0, 0)

var arena: Arena


func after_test() -> void:
	NetworkTime.stop()


func test_carrying_adds_weight_and_slows_down() -> void:
	_open([Balance.Who.SEAMSTRESS])
	for kind: int in Balance.Thing.values():
		var prop: Prop = _put(kind, START + Vector3(0, 0, 1))
		_place(0, START)
		_tap(0)
		assert_int(prop.held_by).is_equal(1)
		assert_int(arena.stage.weight_of(_walker(0))).is_equal(2 + kind)
		var from: Vector3 = _at(0)
		arena.players[0].input.move = Vector2.RIGHT
		_run(30)
		var speed: float = maxf(3.0, 5.0 - 0.5 * (1 + kind))
		assert_float(_at(0).x - from.x).is_equal_approx(speed, 0.05)
		arena.players[0].input.move = Vector2.ZERO
		arena.stage.place(prop, Vector3(0, -50, 0))


func test_throw_lands_at_the_distance_of_the_table() -> void:
	var table: Dictionary[int, float] = {
		Balance.Who.SEAMSTRESS: 6.0,
		Balance.Who.ACCORDIONIST: 6.0,
		Balance.Who.VENDOR: 9.0,
		Balance.Who.MASON: 6.0,
	}
	for who: int in table:
		_open([who])
		_place(0, START)
		var prop: Prop = _put(Balance.Thing.SACK, START)
		_tap(0)
		_tap(0)
		assert_int(prop.held_by).is_equal(0)
		_run(45)
		assert_float(prop.pos.x - START.x).is_equal_approx(table[who], 0.1)
		assert_float(prop.pos.y).is_equal_approx(0.0, 0.01)


func test_carries_and_throws_a_colleague() -> void:
	_open([Balance.Who.VENDOR, Balance.Who.MASON])
	_place(0, START)
	_place(1, START + Vector3(0, 0, 1))
	_tap(0)
	assert_int(_walker(1).held_by).is_equal(1)
	assert_int(arena.stage.weight_of(_walker(0))).is_equal(7)
	assert_vector(_at(1)).is_equal_approx(_at(0) + Vector3.UP * Stage.CARRY, Vector3.ONE * 0.01)
	# Quem é carregado não anda.
	arena.players[1].input.move = Vector2.LEFT
	_run(10)
	assert_float(_at(1).x).is_equal_approx(START.x, 0.01)
	arena.players[1].input.move = Vector2.ZERO
	_tap(0)
	_run(45)
	assert_float(_at(1).x - START.x).is_equal_approx(9.0, 0.1)


func test_carried_colleague_jumps_free() -> void:
	_open([Balance.Who.MASON, Balance.Who.SEAMSTRESS])
	_place(0, START)
	_place(1, START + Vector3(0, 0, 1))
	_tap(0)
	arena.players[1].input.jump = true
	_run(1)
	arena.players[1].input.jump = false
	assert_int(_walker(1).held_by).is_equal(0)
	_run(60)
	assert_float(_at(1).y).is_equal_approx(0.0, 0.01)
	assert_int(arena.stage.weight_of(_walker(0))).is_equal(4)


func test_grabbed_colleague_drops_what_they_carry() -> void:
	_open([Balance.Who.MASON, Balance.Who.VENDOR])
	_place(1, START)
	var prop: Prop = _put(Balance.Thing.BOX, START)
	_tap(1)
	_place(0, START + Vector3(0, 0, 1))
	_tap(0)
	_run(30)
	assert_int(_walker(1).held_by).is_equal(1)
	assert_int(prop.held_by).is_equal(0)
	assert_int(prop.on).is_not_equal(Body.AIR)


func test_who_falls_lets_go_and_the_object_returns_home() -> void:
	_open([Balance.Who.MASON])
	var prop: Prop = arena.stage.props[2]
	_place(0, prop.home)
	_tap(0)
	assert_int(prop.held_by).is_equal(1)
	_place(0, Vector3(9.5, -5, 0))
	prop.held_by = 1
	while not prop.is_out():
		_run(1)
	assert_int(prop.held_by).is_equal(0)
	var ticks: int = 0
	while prop.is_out():
		_run(1)
		ticks += 1
	assert_float(ticks * DELTA).is_equal_approx(3.0, 0.1)
	assert_vector(prop.pos).is_equal_approx(prop.home, Vector3.ONE * 0.01)


func test_nothing_in_reach_is_not_grabbed() -> void:
	_open([Balance.Who.MASON])
	_place(0, START)
	var prop: Prop = _put(Balance.Thing.SACK, START + Vector3(1.8, 0, 0))
	_tap(0)
	assert_int(prop.held_by).is_equal(0)


## No relógio da rede a ordem é marcada para um passo adiante, e acontece uma vez.
func test_throws_a_colleague_on_the_network_clock() -> void:
	NetworkTime.start()
	_open([Balance.Who.MASON, Balance.Who.SEAMSTRESS])
	for player: Player in arena.players:
		if NetworkTime.before_tick_loop.is_connected(player.input.gather):
			NetworkTime.before_tick_loop.disconnect(player.input.gather)
		player.input.set_multiplayer_authority(1)
		(player.get_child(-1) as RollbackSynchronizer).process_settings()
	await _wait(0.2)
	await _press_act()
	assert_int(_walker(1).held_by).is_equal(1)
	var from: Vector3 = _at(0)
	await _press_act()
	await _wait(1.0)
	assert_int(_walker(1).held_by).is_equal(0)
	assert_float(_at(1).distance_to(from)).is_equal_approx(6.0, 0.15)


func _press_act() -> void:
	arena.players[0].input.act = true
	await _wait(0.1)
	arena.players[0].input.act = false
	await _wait(0.3)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _open(crew: Array) -> void:
	var by_id: Dictionary[int, int] = {}
	for who: int in crew:
		by_id[by_id.size() + 1] = who
	arena = auto_free(Arena.new(load("res://data/gray.tres"), Balance.Difficulty.MEDIUM, by_id))
	add_child(arena)


func _put(kind: int, at: Vector3) -> Prop:
	for prop: Prop in arena.stage.props:
		if prop.kind == kind:
			arena.stage.place(prop, at)
			return prop
	return null


func _place(index: int, at: Vector3) -> void:
	arena.stage.place(_walker(index), at)


func _tap(index: int) -> void:
	arena.players[index].input.act = true
	_run(1)
	arena.players[index].input.act = false
	_run(1)


func _run(ticks: int) -> void:
	for _tick: int in ticks:
		for player: Player in arena.players:
			player.simulate(DELTA)
			player.note_act()
		arena.stage.step_world(DELTA)


func _walker(index: int) -> Walker:
	return arena.players[index].walker


func _at(index: int) -> Vector3:
	return arena.stage.world_of(_walker(index))
