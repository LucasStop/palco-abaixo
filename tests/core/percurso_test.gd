extends GdUnitTestSuite

## US-10 a US-14: um robô joga cada cidade inteira, sem cena, com os 15 grupos de
## personagens nas 3 dificuldades. `rotas_test.gd` confere os números; aqui se vence.

const DELTA: float = 1.0 / 30.0
## Vinte segundos de jogo sem ninguém avançar: estão presos.
const STUCK: int = 600

var balance: Balance = load("res://data/balance.tres")


func test_every_group_wins_every_city() -> void:
	for city: StringName in LevelData.CITIES:
		for difficulty: int in Balance.Difficulty.values():
			for mask: int in range(1, 16):
				var stage: Stage = Stage.new(load(LevelData.path_of(city)), balance, difficulty)
				var where: String = "%s, dificuldade %d, grupo %d" % [city, difficulty, mask]
				_play(stage, mask)
				(
					assert_int(stage.result)
					. override_failure_message(where + ": " + _report(stage))
					. is_equal(Stage.Result.WON)
				)


## Prova que a simulação sabe reprovar: ninguém abre uma trava de peso impossível.
func test_an_impossible_lock_is_not_won() -> void:
	var level: LevelData = load(LevelData.path_of(LevelData.CITIES[0])).duplicate(true)
	for data: SolidData in level.solids:
		data.need *= 10
	var stage: Stage = Stage.new(level, balance)
	_play(stage, 15)
	assert_int(stage.result).is_not_equal(Stage.Result.WON)


func _play(stage: Stage, mask: int) -> void:
	var bots: Array[Bot] = []
	for who: int in 4:
		if mask & (1 << who):
			var walker: Walker = Walker.new(who + 1, who as Balance.Who)
			stage.add_walker(walker)
			bots.append(Bot.new(stage, walker))
	var still: int = 0
	var farthest: float = -INF
	while still < STUCK:
		for bot: Bot in bots:
			bot.think()
			bot.walker.move = bot.move
			bot.walker.jump = bot.jump
			bot.walker.act = bot.act
		for walker: Walker in stage.walkers:
			stage.step_walker(walker, DELTA)
			if walker.acted:
				stage.acts.append(walker.id)
		stage.step_world(DELTA)
		if stage.result != Stage.Result.NONE:
			return
		# A soma, e não o primeiro: na fila, um anda por vez.
		var sum: float = 0.0
		for walker: Walker in stage.walkers:
			sum += stage.world_of(walker).x
		still += 1
		if sum > farthest + 0.1:
			farthest = sum
			still = 0


## Onde cada pessoa parou, para achar o trecho sem abrir o jogo.
func _report(stage: Stage) -> String:
	var spots: Array = stage.walkers.map(
		func(walker: Walker) -> String: return "%d em %s" % [walker.id, stage.world_of(walker)]
	)
	return "vidas %d, %s" % [stage.lives, ", ".join(spots)]
