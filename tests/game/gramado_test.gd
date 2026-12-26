extends GdUnitTestSuite

## US-11: Gramado apresenta o elevador de contrapeso e tem 5 pedaços da festa que
## qualquer personagem pega sozinho, nas 3 dificuldades.

const LEVEL: LevelData = preload("res://data/gramado.tres")
const BALANCE: Balance = preload("res://data/balance.tres")
## Ida e volta de cada pedaço, em (x, z), de um lugar do caminho obrigatório.
const ROUTES: Array[PackedVector2Array] = [
	[Vector2(2.5, 0), Vector2(2.5, -3), Vector2(2.5, -6.5), Vector2(7.5, -6.5), Vector2(4, -3)],
	[Vector2(17, 0), Vector2(17.5, -2.5), Vector2(21, -5.5), Vector2(21, -10.4), Vector2(21, -5.5)],
	[Vector2(70, 0), Vector2(72, -2.5), Vector2(72.5, -4.8), Vector2(77, -4.8), Vector2(77, 0)],
	[Vector2(98, 0), Vector2(99.5, 2), Vector2(100.5, 10.5), Vector2(100.5, 2)],
	[
		Vector2(121, 0),
		Vector2(121.5, -2.5),
		Vector2(125.5, -6),
		Vector2(130, -6),
		Vector2(130, -10.4)
	],
]


func test_every_group_wins() -> void:
	assert_array(Matches.lost(LEVEL)).is_empty()


func test_each_character_takes_every_piece_alone() -> void:
	assert_int(LEVEL.shards.size()).is_equal(ROUTES.size()).is_equal(5)
	assert_array(Guide.failures(LEVEL, ROUTES)).is_empty()


## A peça nova aparece antes de qualquer trava, e ainda não há gangorra.
func test_the_lift_is_the_new_piece() -> void:
	var kinds: Array = LEVEL.passages.map(
		func(passage: PassageData) -> int: return LEVEL.solid(passage.piece).kind
	)
	assert_int(kinds[0]).is_equal(SolidData.Kind.LIFT)
	assert_array(kinds).not_contains([SolidData.Kind.SEESAW])


## Todo elevador tem par, e o par aponta de volta.
func test_every_lift_has_its_other_side() -> void:
	for data: SolidData in LEVEL.solids:
		if data.kind == SolidData.Kind.LIFT:
			assert_str(LEVEL.solid(data.link).link).is_equal(data.id)


## A carga do guindaste segura qualquer personagem sozinho no alto.
func test_the_cargo_lifts_anyone_alone() -> void:
	var stage: Stage = Stage.new(LEVEL, BALANCE)
	stage.add_walker(Walker.new(1, Balance.Who.MASON))
	var spot: Vector3 = LEVEL.solid(&"crane").top
	stage.place(stage.walkers[0], spot)
	for _tick: int in 90:
		stage.step_world(1.0 / 30.0)
	assert_float(stage.piece_named(&"crane").value).is_equal(BALANCE.lift_travel)
