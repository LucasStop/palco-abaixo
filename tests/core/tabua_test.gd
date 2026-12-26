extends GdUnitTestSuite

## GDD, seção 3: a tábua frágil quebra com a pancada do pedreiro ou com um objeto
## arremessado, e com mais nada. Volta em 3 segundos.

const DELTA: float = 1.0 / 30.0
const TOP: Vector3 = Vector3(10, 0, 0)

var balance: Balance = load("res://data/balance.tres")


func test_slam_breaks_it_and_it_comes_back() -> void:
	var stage: Stage = _stage()
	var mason: Walker = _on_plank(stage, Balance.Who.MASON)
	mason.skill = true
	_run(stage, 2)
	assert_bool(stage.pieces[1].is_broken()).is_true()
	assert_int(mason.on).is_equal(Body.AIR)
	_run(stage, roundi((balance.plank_back_after - 0.2) / DELTA))
	assert_bool(stage.pieces[1].is_broken()).is_true()
	_run(stage, 8)
	assert_bool(stage.pieces[1].is_broken()).is_false()
	assert_float(stage.floor_below(TOP + Vector3.UP)).is_equal(0.0)


func test_thrown_object_breaks_it() -> void:
	var stage: Stage = _stage([Vector4(10, 3, 0, Balance.Thing.SACK)])
	stage.launch(stage.props[0], 1.0, Vector2(0.5, 0))
	_run(stage, 40)
	assert_bool(stage.pieces[1].is_broken()).is_true()


func test_nothing_else_breaks_it() -> void:
	var stage: Stage = _stage(
		[Vector4(10, 0, 0, Balance.Thing.BARREL), Vector4(10, 3, 1, Balance.Thing.CORN)]
	)
	var mason: Walker = _on_plank(stage, Balance.Who.MASON)
	# Anda, pula e carrega um barril.
	mason.act = true
	_run(stage, 2)
	assert_int(stage.carried_by(mason.id)).is_equal(3)
	mason.jump = true
	_run(stage, 40)
	mason.jump = false
	# O barril cai da mão, sem arremesso, e um poder é arremessado.
	stage.launch(stage.props[0], 0.0, Vector2.ZERO)
	stage.launch(stage.props[1], 1.0, Vector2(0.5, 0))
	# Uma pessoa arremessada também não quebra.
	var other: Walker = _on_plank(stage, Balance.Who.VENDOR)
	stage.launch(other, 5.0, Vector2(0.5, 0))
	_run(stage, 60)
	assert_bool(stage.pieces[1].is_broken()).is_false()


## O ponto de queda é uma previsão: olhar não quebra nada.
func test_guessing_the_landing_does_not_break_it() -> void:
	var stage: Stage = _stage()
	var mason: Walker = _on_plank(stage, Balance.Who.MASON)
	stage.lift_off(mason, 5.0)
	mason.slam_for = 1.0
	assert_vector(stage.landing_of(mason)).is_equal_approx(TOP, Vector3.ONE * 0.1)
	assert_bool(stage.pieces[1].is_broken()).is_false()


## Quem está no buraco quando ela volta sai pulando através dela.
func test_whoever_is_below_is_not_trapped() -> void:
	var stage: Stage = _stage()
	var walker: Walker = _on_plank(stage, Balance.Who.SEAMSTRESS)
	stage.pieces[1].snap(balance)
	_run(stage, 120)
	assert_float(stage.world_of(walker).y).is_equal_approx(-1.2, 0.01)
	assert_bool(stage.pieces[1].is_broken()).is_false()
	walker.jump = true
	_run(stage, 60)
	assert_float(stage.world_of(walker).y).is_equal_approx(0.0, 0.01)


## Um buraco de 1,2 m com a tábua por cima.
func _stage(things: Array[Vector4] = []) -> Stage:
	var level: LevelData = LevelData.new()
	level.goal = Vector3(99, 0, 0)
	level.fall_line = -5.0
	level.start = TOP
	level.things = things
	level.solids = [
		_solid(&"floor", SolidData.Kind.FIXED, TOP + Vector3.DOWN * 1.2),
		_solid(&"plank", SolidData.Kind.PLANK, TOP)
	]
	return Stage.new(level, balance)


func _solid(id: StringName, kind: SolidData.Kind, top: Vector3) -> SolidData:
	var data: SolidData = SolidData.new()
	data.id = id
	data.kind = kind
	data.top = top
	data.size = Vector3(6, 0.3, 6)
	return data


func _on_plank(stage: Stage, who: Balance.Who) -> Walker:
	var walker: Walker = Walker.new(who + 1, who)
	stage.add_walker(walker)
	stage.place(walker, TOP)
	return walker


func _run(stage: Stage, ticks: int) -> void:
	for _tick: int in ticks:
		for walker: Walker in stage.walkers:
			stage.step_walker(walker, DELTA)
			if walker.acted:
				stage.acts.append(walker.id)
		stage.step_world(DELTA)
