class_name Matches
extends RefCounted

## Um robô joga a cidade inteira, sem cena, com os 15 grupos de personagens nas 3
## dificuldades. `rotas_test.gd` confere os números; aqui se vence.

const DELTA: float = 1.0 / 30.0
## Vinte segundos de jogo sem ninguém avançar: estão presos.
const STUCK: int = 600


## O que cada partida perdida tinha, ou vazio se todas foram vencidas.
static func lost(level: LevelData) -> PackedStringArray:
	var wrong: PackedStringArray = []
	for difficulty: int in Balance.Difficulty.values():
		for mask: int in range(1, 16):
			var stage: Stage = Stage.new(level, load("res://data/balance.tres"), difficulty)
			play(stage, mask)
			if stage.result != Stage.Result.WON:
				var where: String = "dificuldade %d, grupo %d: %s"
				wrong.append(where % [difficulty, mask, _report(stage)])
	return wrong


static func play(stage: Stage, mask: int) -> void:
	var bots: Array[Bot] = []
	for who: int in 4:
		if mask & (1 << who):
			var walker: Walker = Walker.new(who + 1, who as Balance.Who)
			stage.add_walker(walker)
			bots.append(Bot.new(stage, walker))
	var still: int = 0
	var farthest: float = -INF
	var turned: int = 0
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
		# No chefe se vai e volta: avançar é virar a grelha.
		if stage.boss != null and stage.boss.turned > turned:
			turned = stage.boss.turned
			still = 0


## Onde cada pessoa parou, para achar o trecho sem abrir o jogo.
static func _report(stage: Stage) -> String:
	var spots: Array = stage.walkers.map(
		func(walker: Walker) -> String: return "%d em %s" % [walker.id, stage.world_of(walker)]
	)
	return "vidas %d, %s" % [stage.lives, ", ".join(spots)]
