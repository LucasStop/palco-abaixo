extends GdUnitTestSuite

## US-12: Bento Gonçalves apresenta a gangorra nos vagões e tem 5 pedaços da festa que
## qualquer personagem pega sozinho, nas 3 dificuldades.

const LEVEL: LevelData = preload("res://data/bento.tres")
const BALANCE: Balance = preload("res://data/balance.tres")
## Ida e volta de cada pedaço, em (x, z), de um lugar do caminho obrigatório.
const ROUTES: Array[PackedVector2Array] = [
	[Vector2(2.5, 0), Vector2(2.5, -3), Vector2(2.5, -5.6), Vector2(6.5, -5.6), Vector2(6, -2)],
	[
		Vector2(26, 0),
		Vector2(25.5, -2),
		Vector2(25.5, -5.5),
		Vector2(34.4, -6),
		Vector2(28, -5.5),
		Vector2(26, 0)
	],
	[Vector2(60, 0), Vector2(62.5, 2), Vector2(62.5, 10.5), Vector2(62.5, 2)],
	[Vector2(90.5, 0), Vector2(91, -2), Vector2(91.5, -4.8), Vector2(96.3, -4.8), Vector2(96, 0)],
	[
		Vector2(130.5, 0),
		Vector2(130.5, 2),
		Vector2(130.5, 5.5),
		Vector2(139.3, 6),
		Vector2(133, 5.5),
		Vector2(131, 0)
	],
]


func test_every_group_wins() -> void:
	assert_array(Matches.lost(LEVEL)).is_empty()


func test_each_character_takes_every_piece_alone() -> void:
	assert_int(LEVEL.shards.size()).is_equal(ROUTES.size()).is_equal(5)
	assert_array(Guide.failures(LEVEL, ROUTES)).is_empty()


## A peça nova é a primeira passagem, e a tábua frágil ainda não apareceu.
func test_the_seesaw_is_the_new_piece() -> void:
	assert_int(LEVEL.solid(LEVEL.passages[0].piece).kind).is_equal(SolidData.Kind.SEESAW)
	var earlier: Array[StringName] = [&"torres", &"gramado"]
	for city: StringName in earlier:
		var level: LevelData = load(LevelData.path_of(city))
		(
			assert_array(level.solids.map(func(data: SolidData) -> int: return data.kind))
			. not_contains([SolidData.Kind.SEESAW])
		)
