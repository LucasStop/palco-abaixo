extends GdUnitTestSuite

## US-14: o peso pedido na borda da grelha por 2 segundos a vira, e na terceira vez o
## chefe cai e a fase termina. Aqui a churrasqueira vem sozinha; a fase inteira está em
## `porto_alegre_test.gd`.

const DELTA: float = 1.0 / 30.0

var balance: Balance = load("res://data/balance.tres")


## Cada personagem sozinho, com um saco se for preciso, e cada grupo, nas 3 dificuldades.
func test_every_group_has_the_weight() -> void:
	for difficulty: int in Balance.Difficulty.values():
		for mask: int in range(1, 16):
			var stage: Stage = _stage(difficulty)
			for who: int in 4:
				if mask & (1 << who):
					_on_rim(stage, who)
			if mask == 1 and difficulty != Balance.Difficulty.EASY:
				_run(stage, 65)
				assert_int(stage.boss.turned).is_equal(0)
				stage.props[0].held_by = stage.walkers[0].id
			_run(stage, 58)
			assert_int(stage.boss.turned).is_equal(0)
			_run(stage, 4)
			var where: String = "grupo %d, dificuldade %d" % [mask, difficulty]
			assert_int(stage.boss.turned).override_failure_message(where).is_equal(1)


func test_leaving_early_starts_over() -> void:
	var stage: Stage = _stage()
	var mason: Walker = _on_rim(stage, Balance.Who.MASON)
	_run(stage, 50)
	assert_float(stage.boss.part()).is_greater(0.8)
	stage.place(mason, stage.level.start)
	_run(stage, 1)
	assert_float(stage.boss.part()).is_equal(0.0)
	_place(stage, mason)
	_run(stage, 50)
	assert_int(stage.boss.turned).is_equal(0)


## Pede o outro lado a cada virada, e o lado errado não conta.
func test_the_side_changes_and_the_third_turn_wins() -> void:
	var stage: Stage = _stage()
	var mason: Walker = _on_rim(stage, Balance.Who.MASON)
	assert_str(str(stage.boss.asked().data.id)).is_equal("far")
	_run(stage, 62)
	assert_str(str(stage.boss.asked().data.id)).is_equal("near")
	_run(stage, 90)
	assert_int(stage.boss.turned).is_equal(1)
	for turn: int in [2, 3]:
		assert_int(stage.result).is_equal(Stage.Result.NONE)
		_place(stage, mason)
		_run(stage, 62)
		assert_int(stage.boss.turned).is_equal(turn)
	assert_int(stage.result).is_equal(Stage.Result.WON)


## Giram contra quem atravessa, mais rápido a cada vez, e param quando o chefe cai.
func test_spits_drag_against_the_crossing_and_speed_up() -> void:
	var stage: Stage = _stage()
	var mason: Walker = _on_rim(stage, Balance.Who.MASON)
	var spit: Piece = stage.piece_named(&"spit_1")
	for turn: int in 3:
		var against: float = -1.0 if turn % 2 == 0 else 1.0
		assert_float(spit.value).is_equal(against * balance.spit_speed[turn])
		assert_float(absf(spit.value)).is_less(balance.min_speed)
		stage.place(mason, spit.data.top)
		_run(stage, 3)
		var moved: float = stage.world_of(mason).x - spit.data.top.x
		assert_float(moved).is_equal_approx(spit.value * 3 * DELTA, 0.001)
		_place(stage, mason)
		_run(stage, 62)
	assert_float(spit.value).is_equal(0.0)


## Um barril esquecido na borda faria a virada seguinte sem ninguém.
func test_loose_objects_fall_when_it_turns() -> void:
	var stage: Stage = _stage()
	_on_rim(stage, Balance.Who.MASON)
	stage.place(stage.props[0], stage.boss.asked().data.top)
	_run(stage, 62)
	assert_bool(stage.props[0].is_out()).is_true()
	_run(stage, roundi(balance.thing_back_after / DELTA))
	assert_vector(stage.world_of(stage.props[0])).is_equal(stage.props[0].home)


func test_the_bot_beats_it_with_every_group() -> void:
	assert_array(Matches.lost(_level())).is_empty()


func _stage(difficulty: int = Balance.Difficulty.MEDIUM) -> Stage:
	return Stage.new(_level(), balance, difficulty as Balance.Difficulty)


func _on_rim(stage: Stage, who: int) -> Walker:
	var walker: Walker = Walker.new(who + 1, who as Balance.Who)
	stage.add_walker(walker)
	_place(stage, walker)
	return walker


func _place(stage: Stage, walker: Walker) -> void:
	stage.place(walker, stage.boss.asked().data.top + Vector3(0, 0, walker.order - 1.5))


func _run(stage: Stage, ticks: int) -> void:
	for _tick: int in ticks:
		stage.step(DELTA)


func _level() -> LevelData:
	var level: LevelData = LevelData.new()
	level.start = Vector3(-10, 0, 0)
	level.goal = Vector3(4, 0, 0)
	level.fall_line = -3.5
	level.flags = [Vector3(-8, 0, 0)]
	level.things = [Vector4(-7, 0, 2, Balance.Thing.SACK)]
	level.solids = [
		_solid(&"yard", SolidData.Kind.FIXED, -9, 8),
		_solid(&"near", SolidData.Kind.RIM, -4, 2),
		_solid(&"spit_1", SolidData.Kind.SPIT, -1.2, 1.4),
		_solid(&"spit_2", SolidData.Kind.SPIT, 1.2, 1.4),
		_solid(&"far", SolidData.Kind.RIM, 4, 2),
	]
	level.path = [&"yard", &"near", &"spit_1", &"spit_2", &"far"]
	return level


func _solid(id: StringName, kind: SolidData.Kind, x: float, wide: float) -> SolidData:
	var data: SolidData = SolidData.new()
	data.id = id
	data.kind = kind
	data.top = Vector3(x, 0, 0)
	data.size = Vector3(wide, 1, 6)
	return data
