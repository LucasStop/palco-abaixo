extends GdUnitTestSuite

## GDD §6: cada coisa que a pessoa faz tem a própria animação, lida do estado, para
## valer também em quem outro computador simula. E toda cidade tem aparência.

const DELTA: float = 1.0 / 30.0
const START: Vector3 = Vector3(-3, 0, 0)

var arena: Arena


func after_test() -> void:
	NetworkTime.stop()


func test_every_character_has_every_animation() -> void:
	var all: Array[StringName] = [
		&"idle", &"walk", &"jump", &"fall", &"glide", &"leap", &"slam", &"pick", &"carry"
	]
	all.append_array([&"throw", &"push", &"held", &"slide", &"cheer", &"crouch"])
	for who: int in Balance.Who.values():
		var figure: Figure = auto_free(Figure.new(who as Balance.Who))
		for what: StringName in all:
			assert_bool(figure._animation.has_animation(what)).is_true()


func test_walks_jumps_falls_and_stands() -> void:
	_open([Balance.Who.VENDOR])
	_run(2)
	assert_str(_doing()).is_equal("idle")
	_keys().move = Vector2.RIGHT
	_run(3)
	assert_str(_doing()).is_equal("walk")
	_keys().move = Vector2.ZERO
	_keys().jump = true
	_run(3)
	assert_str(_doing()).is_equal("jump")
	_run(12)
	assert_str(_doing()).is_equal("fall")
	_run(30)
	assert_str(_doing()).is_equal("crouch")
	_rest()
	_run(1)
	assert_str(_doing()).is_equal("idle")


func test_each_power_has_its_own_move() -> void:
	_open([Balance.Who.MASON])
	_keys().skill = true
	_run(2)
	assert_str(_doing()).is_equal("slam")
	_open([Balance.Who.ACCORDIONIST])
	_keys().jump = true
	_run(4)
	_keys().jump = false
	_run(1)
	_keys().jump = true
	_run(1)
	assert_str(_doing()).is_equal("leap")
	_open([Balance.Who.SEAMSTRESS])
	arena.stage.place(arena.stage.walkers[0], Vector3(-3, 4, 0))
	_keys().jump = true
	_run(12)
	assert_str(_doing()).is_equal("glide")


func test_picks_carries_throws_and_is_carried() -> void:
	_open([Balance.Who.VENDOR, Balance.Who.SEAMSTRESS])
	arena.stage.place(arena.stage.walkers[0], START)
	arena.stage.place(arena.stage.walkers[1], START + Vector3(0, 0, 1))
	_run(2)
	arena.stage.acts = [1]
	_run(1)
	assert_str(_doing()).is_equal("pick")
	assert_str(_doing(1)).is_equal("held")
	_rest()
	_run(1)
	assert_str(_doing()).is_equal("carry")
	arena.stage.acts = [1]
	_run(1)
	assert_str(_doing()).is_equal("throw")


func test_pushes_and_is_pushed() -> void:
	_open([Balance.Who.VENDOR, Balance.Who.SEAMSTRESS])
	arena.stage.place(arena.stage.walkers[0], START)
	arena.stage.place(arena.stage.walkers[1], START + Vector3(1, 0, 0))
	_run(2)
	_keys().push = true
	_run(3)
	assert_str(_doing()).is_equal("push")
	assert_str(_doing(1)).is_equal("slide")


func test_celebrates_the_victory() -> void:
	_open([Balance.Who.MASON])
	arena.stage.result = Stage.Result.WON
	_run(2)
	assert_str(_doing()).is_equal("cheer")


func test_every_city_has_a_look_and_every_piece_of_it_exists() -> void:
	for city: StringName in LevelData.CITIES:
		var level: LevelData = load(LevelData.path_of(city))
		var look: CityLook = CityLook.of(level)
		assert_object(look).is_not_null()
		for id: StringName in look.models:
			assert_bool(ResourceLoader.exists(Scenery.MODELS % id)).is_true()
		for id: StringName in look.paints:
			assert_object(level.solid(id)).is_not_null()
		var paints: Array[String] = [look.paint]
		paints.append_array(look.paints.values())
		paints.append_array(look.hills.keys())
		for paint: String in paints:
			for name: String in paint.split("/"):
				assert_bool(ResourceLoader.exists(Scenery.TEXTURES % name)).is_true()


func _open(crew: Array[int]) -> void:
	if arena != null and is_instance_valid(arena):
		arena.free()
	var by_id: Dictionary[int, int] = {}
	for who: int in crew:
		by_id[by_id.size() + 1] = who
	arena = auto_free(Arena.new(load("res://data/gray.tres"), Balance.Difficulty.MEDIUM, by_id))
	add_child(arena)


## O gesto acaba pelo relógio da tela, que aqui não anda.
func _rest() -> void:
	for player: Player in arena.players:
		player._figure._process(2.0)


func _keys(index: int = 0) -> PlayerInput:
	return arena.players[index].input


func _doing(index: int = 0) -> String:
	return arena.players[index].doing()


func _run(steps: int) -> void:
	for _step: int in steps:
		for player: Player in arena.players:
			player.simulate(DELTA)
			player.note_act()
		arena.stage.step_world(DELTA)
		arena._note_places()
