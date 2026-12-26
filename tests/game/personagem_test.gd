extends GdUnitTestSuite

## US-02 na cena: atravessa a fase cinza inteira, com chão que se move, e a marca de
## pouso acerta todos os pulos.

const DELTA: float = 1.0 / 30.0

var arena: Arena


func after_test() -> void:
	NetworkTime.stop()


func test_crosses_the_whole_level() -> void:
	# A costureira precisa de um saco na trava: ver `agarrar_test.gd`.
	for who: int in [Balance.Who.ACCORDIONIST, Balance.Who.VENDOR, Balance.Who.MASON]:
		for difficulty: int in Balance.Difficulty.values():
			_open(who, difficulty)
			var seconds: float = _cross(60.0)
			(
				assert_float(seconds)
				. override_failure_message(
					"personagem %d, dificuldade %d parou em %s" % [who, difficulty, _at()]
				)
				. is_less(60.0)
			)
			assert_int(_walker().returns).is_equal(0)


func test_landing_mark_is_right_on_every_jump() -> void:
	_open(Balance.Who.MASON, Balance.Difficulty.MEDIUM)
	var bot: Bot = Bot.new(arena.stage, _walker())
	var mark: Vector3 = Vector3.INF
	var jumps: int = 0
	for _tick: int in 1800:
		var flying: bool = _walker().on == Body.AIR
		_step(bot)
		if _walker().on == Body.AIR:
			mark = arena.stage.landing_of(_walker())
		elif flying:
			jumps += 1
			assert_vector(_at()).is_equal_approx(mark, Vector3.ONE * 0.1)
	assert_int(jumps).is_greater(6)


## O mesmo caminho do jogo de verdade: relógio do netfox ligado, sem rede.
func test_plays_alone_on_the_network_clock() -> void:
	NetworkTime.start()
	_open(Balance.Who.VENDOR, Balance.Difficulty.MEDIUM)
	var player: Player = arena.players[0]
	NetworkTime.before_tick_loop.disconnect(player.input.gather)
	player.input.move = Vector2.RIGHT
	await get_tree().create_timer(1.0).timeout
	assert_float(_at().x - arena.stage.level.start.x).is_between(3.0, 6.0)
	assert_float(player.position.x).is_equal_approx(_at().x, 0.4)


func test_returning_does_not_slide_across_the_level() -> void:
	_open(Balance.Who.MASON, Balance.Difficulty.MEDIUM)
	var player: Player = arena.players[0]
	_walker().pos = Vector3(9.5, -5.9, 0)
	_walker().on = Body.AIR
	for _tick: int in 90:
		arena.stage.step(DELTA)
		player.note_place()
	player.show_at(0.0)
	assert_vector(player.position).is_equal_approx(arena.stage.level.start, Vector3.ONE * 0.05)


func _open(who: int, difficulty: int) -> void:
	arena = auto_free(Arena.new(load("res://data/gray.tres"), difficulty, {1: who}))
	add_child(arena)


## Segundos até a chegada, ou o limite.
func _cross(limit: float) -> float:
	var bot: Bot = Bot.new(arena.stage, _walker())
	for tick: int in int(limit / DELTA):
		if arena.stage.is_home(_walker()):
			return tick * DELTA
		_step(bot)
	return limit


func _step(bot: Bot) -> void:
	bot.think()
	arena.players[0].input.move = bot.move
	arena.players[0].input.jump = bot.jump
	arena.players[0].simulate(DELTA)
	arena.stage.step_world(DELTA)


func _walker() -> Walker:
	return arena.players[0].walker


func _at() -> Vector3:
	return arena.stage.world_of(_walker())
