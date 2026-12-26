extends GdUnitTestSuite

## US-06: as vidas são da equipe, a queda volta na última bandeira do grupo e a
## fase acaba quando faltam vidas ou quando todos chegam.

const DELTA: float = 1.0 / 30.0
const LEVEL: LevelData = preload("res://data/gray.tres")
const BALANCE: Balance = preload("res://data/balance.tres")

var stage: Stage


func test_lives_follow_the_table_of_the_gdd() -> void:
	var table: Dictionary[int, int] = {
		Balance.Difficulty.EASY: 8, Balance.Difficulty.MEDIUM: 5, Balance.Difficulty.HARD: 3
	}
	for difficulty: int in table:
		for people: int in range(1, 5):
			_open(people, difficulty)
			assert_int(stage.lives).is_equal(table[difficulty] + people - 1)


func test_a_fall_costs_one_life_and_two_seconds() -> void:
	_open(2)
	_drop(0)
	_run(1)
	assert_int(stage.lives).is_equal(5)
	assert_bool(stage.walkers[0].is_out()).is_true()
	_run(58)
	assert_bool(stage.walkers[0].is_out()).is_true()
	_run(3)
	assert_bool(stage.walkers[0].is_out()).is_false()
	assert_vector(stage.world_of(stage.walkers[0])).is_equal_approx(LEVEL.start, Vector3.ONE * 0.01)
	assert_int(stage.lives).is_equal(5)
	_drop(0)
	_drop(1)
	_run(1)
	assert_int(stage.lives).is_equal(3)


func test_flag_counts_for_the_group_and_never_goes_back() -> void:
	_open(2)
	stage.place(stage.walkers[0], LEVEL.flags[1])
	_run(1)
	stage.place(stage.walkers[0], LEVEL.flags[0])
	_run(1)
	_drop(1)
	_run(62)
	var back: Vector3 = stage.world_of(stage.walkers[1])
	assert_vector(back).is_equal_approx(LEVEL.flags[1] + Vector3(0, 0, 1), Vector3.ONE * 0.01)


## Quem voltasse no vazio gastaria as vidas de todos sem jogar.
func test_everybody_comes_back_on_solid_ground() -> void:
	for flag: int in range(-1, LEVEL.flags.size()):
		_open(4)
		for walker: Walker in stage.walkers:
			stage.place(walker, stage.spawn_of(walker.order, flag))
			assert_int(walker.on).is_not_equal(Body.AIR)


func test_level_is_lost_when_lives_run_out() -> void:
	_open(1, Balance.Difficulty.HARD)
	for left: int in [2, 1, 0]:
		assert_int(stage.result).is_equal(Stage.Result.NONE)
		_drop(0)
		_run(1)
		assert_int(stage.lives).is_equal(left)
		_run(62)
	assert_int(stage.result).is_equal(Stage.Result.LOST)
	_drop(0)
	_run(1)
	assert_int(stage.lives).is_equal(0)


func test_level_ends_when_everybody_is_home() -> void:
	_open(2)
	stage.place(stage.walkers[0], LEVEL.goal)
	_drop(1)
	_run(30)
	assert_int(stage.result).is_equal(Stage.Result.NONE)
	_run(32)
	stage.place(stage.walkers[1], LEVEL.goal)
	_run(1)
	assert_int(stage.result).is_equal(Stage.Result.WON)


func test_who_left_the_room_is_not_waited_for() -> void:
	_open(2)
	stage.place(stage.walkers[0], LEVEL.goal)
	stage.walkers.remove_at(1)
	_run(1)
	assert_int(stage.result).is_equal(Stage.Result.WON)
	assert_int(stage.lives).is_equal(6)


func _open(people: int, difficulty: Balance.Difficulty = Balance.Difficulty.MEDIUM) -> void:
	stage = Stage.new(LEVEL, BALANCE)
	stage.difficulty = difficulty
	for order: int in people:
		stage.add_walker(Walker.new(order + 1, order))


func _drop(order: int) -> void:
	stage.place(stage.walkers[order], Vector3(0, LEVEL.fall_line - 1.0, 0))


func _run(ticks: int) -> void:
	for _tick: int in ticks:
		stage.step(DELTA)
