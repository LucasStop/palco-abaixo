extends GdUnitTestSuite

## US-10: Torres apresenta a boia e tem 5 pedaços da festa que qualquer personagem pega
## sozinho, nas 3 dificuldades. A vitória dos 15 grupos está em `percurso_test.gd`.

const LEVEL: LevelData = preload("res://data/torres.tres")
const BALANCE: Balance = preload("res://data/balance.tres")
## Ida e volta de cada pedaço, em (x, z), de um lugar do caminho obrigatório.
const ROUTES: Array[PackedVector2Array] = [
	[Vector2(1, 0), Vector2(1, -3.5), Vector2(4, -3.5), Vector2(1, -3.5), Vector2(1, 0)],
	[Vector2(33, 0), Vector2(36, 1), Vector2(35.5, 0), Vector2(35.5, -7.4), Vector2(35.5, 0)],
	[Vector2(64, 0), Vector2(65.2, -5.6), Vector2(64.5, 0)],
	[Vector2(78, 0), Vector2(79.5, 0), Vector2(79.5, -4.6), Vector2(83.5, -4.6), Vector2(83, 0)],
	[Vector2(88, 0), Vector2(90.8, 1), Vector2(90.8, 10.5), Vector2(90.8, 1)],
]
## Pedaços em que é preciso levar um objeto.
const HEAVY: Array[int] = [1]


func test_each_character_takes_every_piece_alone() -> void:
	assert_int(LEVEL.shards.size()).is_equal(5)
	for difficulty: int in Balance.Difficulty.values():
		for who: int in Balance.Who.values():
			for shard: int in ROUTES.size():
				var stage: Stage = Stage.new(LEVEL, BALANCE, difficulty)
				var walker: Walker = Walker.new(1, who as Balance.Who)
				stage.add_walker(walker)
				var where: String = (
					"pedaço %d, personagem %d, dificuldade %d" % [shard, who, difficulty]
				)
				var is_back: bool = Guide.walk(stage, walker, ROUTES[shard], shard in HEAVY)
				where += ", parou em %s" % stage.world_of(walker)
				assert_bool(is_back).override_failure_message(where).is_true()
				var has_it: bool = stage.found_shards().has(shard)
				assert_bool(has_it).override_failure_message(where + ": não pegou").is_true()


## A peça nova aparece antes de qualquer trava, e só há boia, trava e passagem.
func test_the_buoy_is_the_new_piece() -> void:
	var kinds: Array = LEVEL.passages.map(
		func(passage: PassageData) -> int: return LEVEL.solid(passage.piece).kind
	)
	assert_int(kinds[0]).is_equal(SolidData.Kind.BUOY)
	assert_array(kinds).not_contains([SolidData.Kind.LIFT, SolidData.Kind.SEESAW])


## Quem afunda até o fim com a boia molha o pé, mas não cai da fase.
func test_the_deepest_buoy_is_above_the_fall_line() -> void:
	for data: SolidData in LEVEL.solids:
		if data.kind == SolidData.Kind.BUOY:
			assert_float(data.top.y - BALANCE.buoy_max).is_greater(LEVEL.fall_line)
