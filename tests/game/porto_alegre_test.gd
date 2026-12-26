extends GdUnitTestSuite

## US-14: Porto Alegre junta todas as peças, termina na churrasqueira gigante e tem 5
## pedaços da festa que qualquer personagem pega sozinho, nas 3 dificuldades.

const LEVEL: LevelData = preload("res://data/porto_alegre.tres")
const BALANCE: Balance = preload("res://data/balance.tres")
## Ida e volta de cada pedaço, em (x, z), de um lugar do caminho obrigatório.
const ROUTES: Array[PackedVector2Array] = [
	[Vector2(0, 0), Vector2(3.5, 2.5), Vector2(3.5, 6.4), Vector2(6.8, 6.5), Vector2(6.8, 2)],
	[
		Vector2(30, 0),
		Vector2(31.5, -2.6),
		Vector2(31.5, -1.5),
		Vector2(31.5, 5.5),
		Vector2(31.5, 0)
	],
	[Vector2(63.5, 0), Vector2(63.5, -2), Vector2(63.5, -4.8), Vector2(68, -4.8), Vector2(67.2, 0)],
	[
		Vector2(98.5, 0),
		Vector2(98.5, 2.5),
		Vector2(98.5, 6.5),
		Vector2(102.7, 7),
		Vector2(106.6, 7),
		Vector2(102.7, 7),
		Vector2(98.5, 6.5),
		Vector2(98.5, 2)
	],
	[
		Vector2(128.5, 0),
		Vector2(128.5, -3),
		Vector2(128.5, -5.6),
		Vector2(133, -5.6),
		Vector2(133, -1)
	],
]


func test_every_group_wins() -> void:
	assert_array(Matches.lost(LEVEL)).is_empty()


func test_each_character_takes_every_piece_alone() -> void:
	assert_int(LEVEL.shards.size()).is_equal(ROUTES.size()).is_equal(5)
	assert_array(Guide.failures(LEVEL, ROUTES, [], [1])).is_empty()


## A última cidade usa tudo o que as outras apresentaram, e só ela tem chefe.
func test_it_has_every_piece_and_the_only_boss() -> void:
	var kinds: Array = LEVEL.solids.map(func(data: SolidData) -> int: return data.kind)
	for kind: int in SolidData.Kind.values():
		assert_array(kinds).contains([kind])
	for city: StringName in LevelData.CITIES:
		var level: LevelData = load(LevelData.path_of(city))
		assert_bool(level.has_boss()).is_equal(level == LEVEL)


## O peso declarado na passagem é o que a churrasqueira pede no difícil.
func test_the_declared_weight_turns_the_grill() -> void:
	var declared: PassageData = LEVEL.passages.back()
	assert_int(LEVEL.solid(declared.piece).kind).is_equal(SolidData.Kind.RIM)
	var asked: int = BALANCE.boss_need[Balance.Difficulty.HARD]
	assert_float(declared.min_weight * BALANCE.boss_arm).is_equal(float(asked))
	# A borda fica mesmo a essa distância do centro.
	var far: SolidData = LEVEL.solid(LEVEL.path[-1])
	var near: SolidData = LEVEL.solid(declared.piece)
	assert_float((far.top.x - near.top.x) / 2.0).is_equal_approx(BALANCE.boss_arm, 0.001)


## Quem cai na luta volta para o pátio, e não para trás de uma peça.
func test_the_last_flag_is_at_the_grill() -> void:
	var stage: Stage = Stage.new(LEVEL, BALANCE)
	var on: Piece = null
	for piece: Piece in stage.pieces:
		if piece.surface_at(LEVEL.flags[-1]) == LEVEL.flags[-1].y:
			on = piece
	assert_str(str(on.data.id)).is_equal(str(LEVEL.path[LEVEL.path.find(&"rim_near") - 1]))


## O convidado recebe as viradas pela rede e mostra a mesma borda pedida.
func test_guest_sees_the_same_boss() -> void:
	var host: Arena = _arena()
	var guest: Arena = _arena()
	host.stage.boss.turned = 1
	host.stage.boss.held = 1.5
	guest.standing = host.standing
	assert_int(guest.stage.boss.turned).is_equal(1)
	assert_float(guest.stage.boss.part()).is_equal(host.stage.boss.part())
	assert_str(guest.stage.boss.asked().data.id).is_equal("rim_near")


## O painel e a placa da borda só aparecem depois da última bandeira.
func test_boss_waits_for_the_last_flag() -> void:
	var arena: Arena = _arena()
	assert_bool(arena.is_boss_time()).is_false()
	arena.stage.walkers[0].flag = LEVEL.flags.size() - 1
	assert_bool(arena.is_boss_time()).is_true()


func _arena() -> Arena:
	var arena: Arena = Arena.new(LEVEL, Balance.Difficulty.MEDIUM, {1: 0})
	add_child(arena)
	return auto_free(arena)
