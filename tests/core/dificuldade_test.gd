extends GdUnitTestSuite

## US-17: a dificuldade muda vidas, obstáculos e inclinação, nunca o peso. As
## vidas estão em `vidas_test.gd`; que dá para vencer em todas, em
## `tests/game/personagem_test.gd`.

const LEVEL: LevelData = preload("res://data/gray.tres")
const BALANCE: Balance = preload("res://data/balance.tres")
const DELTA: float = 1.0 / 30.0


func test_harder_means_more_obstacles() -> void:
	var counts: Array[int] = []
	for difficulty: int in Balance.Difficulty.values():
		counts.append(_obstacles(difficulty).size())
	assert_array(counts).is_equal([1, 2, 4])


## Seção 3 do GDD: degrau obrigatório de no máximo 1,2 m. O caminho e as peças que
## reagem ao peso existem sempre.
func test_obstacles_can_be_jumped_and_the_path_is_always_there() -> void:
	for difficulty: int in Balance.Difficulty.values():
		var stage: Stage = Stage.new(LEVEL, BALANCE, difficulty)
		for id: StringName in LEVEL.path:
			assert_object(stage.piece_named(id)).is_not_null()
		for piece: Piece in _obstacles(difficulty):
			assert_float(piece.data.size.y).is_less_equal(1.2)
	for data: SolidData in LEVEL.solids:
		if data.kind != SolidData.Kind.FIXED:
			assert_int(data.since).is_equal(Balance.Difficulty.EASY)


## Um pulo anda 4 m: mureta perto da beirada jogaria no vão quem a pulasse.
func test_there_is_floor_to_land_on_after_every_obstacle() -> void:
	for piece: Piece in _obstacles(Balance.Difficulty.HARD):
		var at: float = piece.data.top.x
		var stage: Stage = Stage.new(LEVEL, BALANCE, Balance.Difficulty.EASY)
		for ahead: float in [1.0, 2.0, 3.0]:
			(
				assert_float(stage.floor_below(Vector3(at + ahead, piece.data.top.y + 1.0, 0)))
				. override_failure_message("%s, %.0f m depois" % [piece.data.id, ahead])
				. is_greater(-INF)
			)


func test_harder_tilts_more_with_the_same_weight() -> void:
	var angles: Array[float] = []
	for difficulty: int in Balance.Difficulty.values():
		var stage: Stage = Stage.new(LEVEL, BALANCE, difficulty)
		var walker: Walker = Walker.new(1, Balance.Who.ACCORDIONIST)
		stage.add_walker(walker)
		stage.place(walker, LEVEL.solid(&"seesaw").top + Vector3(2, 0, 0))
		for _tick: int in 60:
			stage.step(DELTA)
		angles.append(stage.piece_named(&"seesaw").value)
		assert_int(stage.weight_of(walker)).is_equal(2)
	assert_float(angles[0]).is_equal_approx(5.0, 0.2)
	assert_float(angles[1]).is_equal_approx(6.0, 0.2)
	assert_float(angles[2]).is_equal_approx(8.0, 0.2)


## O que não é caminho, peça ou lado do elevador.
func _obstacles(difficulty: Balance.Difficulty) -> Array[Piece]:
	return Stage.new(LEVEL, BALANCE, difficulty).pieces.filter(
		func(piece: Piece) -> bool:
			var is_fixed: bool = piece.data.kind == SolidData.Kind.FIXED
			return is_fixed and not LEVEL.path.has(piece.data.id)
	)
