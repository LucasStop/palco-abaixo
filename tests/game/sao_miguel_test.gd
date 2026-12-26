extends GdUnitTestSuite

## US-13: São Miguel das Missões apresenta a tábua frágil e tem 5 pedaços da festa que
## qualquer personagem pega sozinho, nas 3 dificuldades. Dois ficam embaixo de tábuas.

const LEVEL: LevelData = preload("res://data/sao_miguel.tres")
const BALANCE: Balance = preload("res://data/balance.tres")
## Ida e volta de cada pedaço, em (x, z), de um lugar do caminho obrigatório.
const ROUTES: Array[PackedVector2Array] = [
	[
		Vector2(3, 0),
		Vector2(3, 3),
		Vector2(3, 6.2),
		Vector2(7, 6.5),
		Vector2(3, 6.2),
		Vector2(3, 2)
	],
	[Vector2(18.5, 0), Vector2(20, -2.6), Vector2(20, -1.5), Vector2(20, 5.5), Vector2(20, 0)],
	[
		Vector2(57.5, 0),
		Vector2(57.5, 2.5),
		Vector2(58.5, 6.5),
		Vector2(63, 7),
		Vector2(67.2, 7),
		Vector2(63, 7),
		Vector2(58.5, 6.5),
		Vector2(57.5, 2)
	],
	[Vector2(98.5, 0), Vector2(100, -2.6), Vector2(100, -1.5), Vector2(100, 5.5), Vector2(100, 0)],
	[
		Vector2(122.5, 0),
		Vector2(122.5, -2),
		Vector2(122.5, -4.8),
		Vector2(127, -4.8),
		Vector2(126.2, 0)
	],
]
const LIDS: Array[int] = [1, 3]


func test_every_group_wins() -> void:
	assert_array(Matches.lost(LEVEL)).is_empty()


func test_each_character_takes_every_piece_alone() -> void:
	assert_int(LEVEL.shards.size()).is_equal(ROUTES.size()).is_equal(5)
	assert_array(Guide.failures(LEVEL, ROUTES, [], LIDS)).is_empty()


## Andar por cima da tampa não alcança o pedaço que está embaixo.
func test_a_lid_keeps_its_piece_until_it_breaks() -> void:
	for shard: int in LIDS:
		var stage: Stage = Stage.new(LEVEL, BALANCE)
		var walker: Walker = Walker.new(1, Balance.Who.MASON)
		stage.add_walker(walker)
		stage.place(walker, LEVEL.shards[shard] + Vector3.UP * 1.2)
		stage.step(1.0 / 30.0)
		assert_array(stage.found_shards()).is_empty()
		walker.skill = true
		for _tick: int in 60:
			stage.step(1.0 / 30.0)
		assert_array(stage.found_shards()).contains_exactly([shard])
		assert_bool(walker.is_out()).is_false()


## A peça nova é a primeira passagem e não aparece antes desta cidade.
func test_the_plank_is_the_new_piece() -> void:
	assert_int(LEVEL.solid(LEVEL.passages[0].piece).kind).is_equal(SolidData.Kind.PLANK)
	var earlier: Array[StringName] = [&"torres", &"gramado", &"bento"]
	for city: StringName in earlier:
		var level: LevelData = load(LevelData.path_of(city))
		(
			assert_array(level.solids.map(func(data: SolidData) -> int: return data.kind))
			. not_contains([SolidData.Kind.PLANK])
		)
