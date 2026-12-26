class_name Guide
extends RefCounted

## Leva uma pessoa sozinha por uma lista de pontos, fora do caminho obrigatório: pula
## onde o chão à frente muda de altura. Prova que um pedaço da festa pode ser pego.

const DELTA: float = 1.0 / 30.0
const LIMIT: int = 900


## `route` são pontos no plano (x, z), a partir do primeiro; `grab` agarra o que
## estiver perto no fim do primeiro trecho. Falso se caiu ou não chegou.
static func walk(stage: Stage, walker: Walker, route: PackedVector2Array, grab: bool) -> bool:
	var start: Vector3 = Vector3(route[0].x, 50, route[0].y)
	start.y = stage.floor_below(start)
	stage.place(walker, start)
	for leg: int in range(1, route.size()):
		if not _go(stage, walker, route[leg]):
			return false
		if grab and leg == 1:
			walker.act = true
			_step(stage, walker)
			walker.act = false
			_step(stage, walker)
			if stage.load_of(walker.id) == null:
				return false
		# Tempo para a boia assentar com o peso.
		walker.move = Vector2.ZERO
		for _tick: int in 60:
			_step(stage, walker)
	return not walker.is_out()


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
