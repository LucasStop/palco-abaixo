class_name Guide
extends RefCounted

## Leva uma pessoa sozinha por uma lista de pontos, fora do caminho obrigatório: pula
## onde o chão à frente muda de altura. Prova que um pedaço da festa pode ser pego.

const DELTA: float = 1.0 / 30.0
const LIMIT: int = 900


## Cada personagem, sozinho, busca cada pedaço nas 3 dificuldades. Devolve o que deu
## errado; vazio se todos foram e voltaram. `heavy` são os que pedem levar um objeto, e
## `lids`, os que pedem arremessá-lo na tábua que os tampa.
static func failures(
	level: LevelData,
	routes: Array[PackedVector2Array],
	heavy: Array[int] = [],
	lids: Array[int] = []
) -> PackedStringArray:
	var wrong: PackedStringArray = []
	for difficulty: int in Balance.Difficulty.values():
		for who: int in Balance.Who.values():
			for shard: int in routes.size():
				var stage: Stage = Stage.new(level, load("res://data/balance.tres"), difficulty)
				var walker: Walker = Walker.new(1, who as Balance.Who)
				stage.add_walker(walker)
				var is_back: bool = walk(
					stage, walker, routes[shard], shard in heavy + lids, shard in lids
				)
				var has_it: bool = stage.found_shards().has(shard)
				if not is_back or not has_it:
					var where: String = "pedaço %d, personagem %d, dificuldade %d, parou em %s"
					wrong.append(where % [shard, who, difficulty, stage.world_of(walker)])
	return wrong


## `route` são pontos no plano (x, z), a partir do primeiro; `grab` agarra o que
## estiver perto no fim do primeiro trecho, e `toss` o arremessa para a frente no fim do
## segundo. Falso se caiu ou não chegou.
static func walk(
	stage: Stage, walker: Walker, route: PackedVector2Array, grab: bool, toss: bool = false
) -> bool:
	var start: Vector3 = Vector3(route[0].x, 50, route[0].y)
	start.y = stage.floor_below(start)
	stage.place(walker, start)
	for leg: int in range(1, route.size()):
		if not _go(stage, walker, route[leg]):
			return false
		if grab and leg == 1:
			_tap_act(stage, walker)
			if stage.load_of(walker.id) == null:
				return false
		if toss and leg == 2:
			var thing: Body = stage.load_of(walker.id)
			walker.move = Vector2.ZERO
			_tap_act(stage, walker)
			while thing.on == Body.AIR and not thing.is_out():
				_step(stage, walker)
			continue
		# Tempo para a boia assentar com o peso.
		walker.move = Vector2.ZERO
		for _tick: int in 60:
			_step(stage, walker)
	return not walker.is_out()


static func _tap_act(stage: Stage, walker: Walker) -> void:
	walker.act = true
	_step(stage, walker)
	walker.act = false
	_step(stage, walker)


static func _go(stage: Stage, walker: Walker, to: Vector2) -> bool:
	for _tick: int in LIMIT:
		var at: Vector3 = stage.world_of(walker)
		var off: Vector2 = to - Vector2(at.x, at.z)
		if off.length() < 0.15 and walker.on != Body.AIR:
			return true
		walker.move = off.normalized()
		var ahead: Vector3 = at + Vector3(walker.move.x, 0, walker.move.y) * 0.5
		var step: float = stage.floor_below(ahead + Vector3.UP * stage.balance.jump_height) - at.y
		walker.jump = walker.on != Body.AIR and absf(step) > stage.balance.step_up
		_step(stage, walker)
		if walker.is_out():
			return false
	return false


static func _step(stage: Stage, walker: Walker) -> void:
	stage.step_walker(walker, DELTA)
	if walker.acted:
		stage.acts.append(walker.id)
	stage.step_world(DELTA)
