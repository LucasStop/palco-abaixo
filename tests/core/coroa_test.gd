extends GdUnitTestSuite

## US-09: pedaços da festa e quem ganha a coroa.

const LEVEL: LevelData = preload("res://data/gray.tres")
const BALANCE: Balance = preload("res://data/balance.tres")
const DELTA: float = 1.0 / 30.0

var stage: Stage


func test_a_piece_goes_to_the_nearest_and_only_once() -> void:
	_open(2)
	stage.place(stage.walkers[0], LEVEL.shards[0] + Vector3(0.9, 0, 0))
	stage.place(stage.walkers[1], LEVEL.shards[0] + Vector3(0.5, 0, 0))
	stage.step(DELTA)
	assert_int(stage.taken[0]).is_equal(2)
	stage.place(stage.walkers[1], LEVEL.start)
	stage.step(DELTA)
	assert_int(stage.taken[0]).is_equal(2)
	assert_array(stage.found_shards()).is_equal(PackedInt32Array([0]))


func test_crown_goes_to_the_most_and_to_everyone_in_a_tie() -> void:
	_open(3)
	assert_array(stage.crowned()).is_empty()
	stage.taken = [3, 3, 1, 0, 0]
	assert_array(stage.crowned()).is_equal(PackedInt32Array([3]))
	stage.taken = [3, 3, 1, 1, 2]
	assert_array(stage.crowned()).is_equal(PackedInt32Array([1, 3]))


## Quem saiu do jogo não leva a coroa, mas o que achou continua do grupo.
func test_who_left_keeps_no_crown() -> void:
	_open(3)
	stage.taken = [3, 3, 1, 0, 0]
	stage.walkers.remove_at(2)
	assert_array(stage.crowned()).is_equal(PackedInt32Array([1]))
	assert_int(stage.found_shards().size()).is_equal(3)


func test_no_crown_when_playing_alone() -> void:
	_open(1)
	stage.taken = [1, 1, 1, 1, 1]
	assert_array(stage.crowned()).is_empty()


## Seção 3 do GDD: 5 por fase, todos ao alcance de qualquer personagem sozinho. Um
## pulo sobe 1,6 m, e o chão embaixo é do caminho e não se mexe.
func test_every_piece_can_be_reached_by_anyone() -> void:
	assert_int(LEVEL.shards.size()).is_equal(5)
	for who: int in Balance.Who.values():
		for index: int in LEVEL.shards.size():
			_open(1, who)
			var walker: Walker = stage.walkers[0]
			var shard: Vector3 = LEVEL.shards[index]
			var ground: float = stage.floor_below(shard)
			stage.place(walker, Vector3(shard.x, ground, shard.z))
			assert_bool(LEVEL.path.has(stage.pieces[walker.on].data.id)).is_true()
			assert_int(stage.pieces[walker.on].data.kind).is_equal(SolidData.Kind.FIXED)
			walker.jump = true
			for _tick: int in 15:
				stage.step(DELTA)
			assert_int(stage.taken[index]).is_equal(1)


func _open(people: int, who: Balance.Who = Balance.Who.VENDOR) -> void:
	stage = Stage.new(LEVEL, BALANCE)
	for id: int in people:
		stage.add_walker(Walker.new(id + 1, who))
