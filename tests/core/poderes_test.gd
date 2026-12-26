extends GdUnitTestSuite

## US-05: balão e saco de milho mudam o peso por 10 segundos e passam de mão. Que
## nenhum caminho pede poder, `rotas_test.gd` confere: eles pesam zero como objeto.

const LEVEL: LevelData = preload("res://data/gray.tres")
const BALANCE: Balance = preload("res://data/balance.tres")
const DELTA: float = 1.0 / 30.0
const START: Vector3 = Vector3(-3, 0, 0)

var stage: Stage


func test_each_power_changes_the_weight_for_ten_seconds() -> void:
	for who: int in Balance.Who.values():
		for kind: Balance.Thing in [Balance.Thing.BALLOON, Balance.Thing.CORN]:
			var own: int = BALANCE.who_weight[who]
			_open([who])
			_put(kind, START)
			_run(1)
			var weight: int = 1 if kind == Balance.Thing.BALLOON else own + 2
			assert_int(stage.weight_of(stage.walkers[0])).is_equal(weight)
			_run(298)
			assert_int(stage.weight_of(stage.walkers[0])).is_equal(weight)
			_run(3)
			assert_int(stage.weight_of(stage.walkers[0])).is_equal(own)


func test_a_thrown_power_goes_to_the_colleague_with_the_time_left() -> void:
	for away: float in [2.0, 4.0, 6.0]:
		_open([Balance.Who.SEAMSTRESS, Balance.Who.MASON])
		stage.place(stage.walkers[1], START + Vector3(away, 0, 0))
		var balloon: Prop = _put(Balance.Thing.BALLOON, START)
		_run(150)
		_act()
		_run(30)
		assert_int(balloon.held_by).is_equal(2)
		assert_int(stage.weight_of(stage.walkers[1])).is_equal(1)
		_run(123)
		assert_int(stage.weight_of(stage.walkers[1])).is_equal(4)


func test_a_power_leaves_the_hands_free() -> void:
	_open([Balance.Who.MASON])
	var corn: Prop = _put(Balance.Thing.CORN, START)
	var sack: Prop = _put(Balance.Thing.SACK, START)
	_run(1)
	_act()
	assert_int(sack.held_by).is_equal(1)
	assert_int(stage.weight_of(stage.walkers[0])).is_equal(7)
	# Primeiro sai o que está na mão, depois o poder.
	_act()
	assert_int(sack.held_by).is_equal(0)
	assert_int(corn.held_by).is_equal(1)
	_act()
	assert_int(corn.held_by).is_equal(0)


func test_only_one_power_at_a_time() -> void:
	_open([Balance.Who.VENDOR])
	var corn: Prop = _put(Balance.Thing.CORN, START)
	_run(1)
	var balloon: Prop = _put(Balance.Thing.BALLOON, START)
	_run(10)
	assert_int(corn.held_by).is_equal(1)
	assert_int(balloon.held_by).is_equal(0)


func test_carrying_someone_with_a_power_weighs_what_they_weigh_now() -> void:
	_open([Balance.Who.VENDOR, Balance.Who.MASON])
	stage.place(stage.walkers[1], START + Vector3(0, 0, 1))
	_put(Balance.Thing.BALLOON, START + Vector3(0, 0, 1.5))
	_run(1)
	_act()
	assert_int(stage.walkers[1].held_by).is_equal(1)
	assert_int(stage.weight_of(stage.walkers[0])).is_equal(4)


func test_the_power_of_who_fell_or_left_returns_home() -> void:
	for has_left: bool in [false, true]:
		_open([Balance.Who.VENDOR, Balance.Who.MASON])
		var corn: Prop = _put(Balance.Thing.CORN, START)
		_run(1)
		assert_int(corn.held_by).is_equal(1)
		if has_left:
			stage.walkers.remove_at(0)
		else:
			stage.walkers[0].out_for = DELTA
		_run(1)
		assert_int(corn.held_by).is_equal(0)
		assert_bool(corn.is_out()).is_true()
		_run(92)
		assert_vector(corn.pos).is_equal_approx(corn.home, Vector3.ONE * 0.01)
		# De volta, vale os 10 segundos inteiros.
		assert_float(corn.left).is_equal(0.0)


## A segunda pessoa espera longe, para não atrapalhar a conta.
func _open(crew: Array) -> void:
	stage = Stage.new(LEVEL, BALANCE)
	for who: Balance.Who in crew:
		stage.add_walker(Walker.new(stage.walkers.size() + 1, who))
	stage.place(stage.walkers[0], START)
	if crew.size() > 1:
		stage.place(stage.walkers[1], Vector3(14, 0, -2))


func _put(kind: Balance.Thing, at: Vector3) -> Prop:
	for prop: Prop in stage.props:
		if prop.kind == kind:
			stage.place(prop, at)
			return prop
	return null


func _act() -> void:
	stage.acts.append(1)
	_run(1)


func _run(ticks: int) -> void:
	for _tick: int in ticks:
		stage.step(DELTA)
