class_name Bot
extends RefCounted

## Joga a fase sozinho, com os mesmos comandos de uma pessoa: anda pelo caminho
## escrito em `LevelData.path` e abre as travas no meio dele. Em grupo, passa um por
## vez em peça que mexe, e só um busca o peso que falta.

var stage: Stage
var walker: Walker
var move: Vector2 = Vector2.ZERO
var jump: bool = false
var act: bool = false
var skill: bool = false
var push: bool = false

## Última peça do caminho em que pisou.
var _reached: int = 0
var _tapped: bool = false


func _init(in_stage: Stage, in_walker: Walker) -> void:
	stage = in_stage
	walker = in_walker


func think() -> void:
	jump = false
	act = false
	move = Vector2.ZERO
	if walker.is_out():
		return
	if walker.held_by != 0:
		jump = _tap()
		return
	var at: Vector3 = stage.world_of(walker)
	if walker.on != Body.AIR:
		var here: int = stage.level.path.find(stage.pieces[walker.on].data.id)
		if here != -1:
			_reached = here
	if stage.boss != null and _reached >= _yard():
		_fight(at)
	elif walker.on == Body.AIR:
		move = _toward(at, _next_top())
	else:
		_follow_path(at)


func _follow_path(at: Vector3) -> void:
	var gate: Piece = _closed_gate(at)
	if gate != null:
		var latch: SolidData = stage.level.solid(gate.data.link)
		var team: Array[Walker] = _team()
		var missing: int = latch.need
		for mate: Walker in team:
			missing -= stage.weight_of(mate)
		var is_mine: bool = missing > 0 and team[0] == walker
		var thing: Prop = _loose_near(latch.top) if is_mine else null
		if thing == null:
			move = _toward(at, latch.top)
		else:
			move = _toward(at, thing.pos)
			# Um passo sim, outro não: o que vale é o toque.
			act = at.distance_to(thing.pos) < 1.0 and _tap()
		jump = _wall_ahead(at)
		return
	if _reached == stage.level.path.size() - 1:
		if not stage.is_home(walker):
			move = _toward(at, stage.level.goal)
			jump = _wall_ahead(at)
		return
	move = _toward(at, _next_top())
	var at_edge: bool = at.x > _edge() - 0.35
	if at_edge and not _is_my_turn(at):
		move = Vector2.ZERO
		return
	jump = at_edge or _wall_ahead(at)


## A peça do caminho logo antes da borda de perto da grelha.
func _yard() -> int:
	for index: int in stage.level.path.size():
		if stage.level.solid(stage.level.path[index]).kind == SolidData.Kind.RIM:
			return index - 1
	return -1


## Todos vão para a borda pedida, sem fila: no espeto não dá para esperar. Quem está
## sozinho e não tem peso para virar a grelha leva um objeto.
func _fight(at: Vector3) -> void:
	var total: int = 0
	for mate: Walker in stage.walkers:
		total += stage.weight_of(mate)
	var need: int = stage.balance.boss_need[stage.difficulty]
	var is_light: bool = total * stage.balance.boss_arm < need
	if _reached == _yard() and is_light and walker.on != Body.AIR and walker.order == 0:
		var thing: Prop = _loose_near(_next_top())
		if thing != null:
			move = _toward(at, thing.pos)
			act = at.distance_to(thing.pos) < 1.0 and _tap()
		return
	var goal: int = stage.level.path.find(stage.boss.asked().data.id)
	var way: int = signi(goal - _reached)
	var next: SolidData = stage.level.solid(stage.level.path[_reached + way])
	move = _toward(at, next.top)
	if way == 0 or walker.on == Body.AIR:
		return
	var here: SolidData = stage.level.solid(stage.level.path[_reached])
	jump = (at.x - here.top.x) * way > here.size.x / 2.0 - 0.35 or (way > 0 and _wall_ahead(at))


## Um passo sim, outro não: o que vale é o toque.
func _tap() -> bool:
	_tapped = not _tapped
	return _tapped


## Quem está no mesmo trecho do caminho, na ordem da fila.
func _team() -> Array[Walker]:
	var here: SolidData = stage.level.solid(stage.level.path[_reached])
	var reach: float = here.size.x / 2.0 + Stage.FOOTING
	return stage.walkers.filter(
		func(mate: Walker) -> bool:
			var off: float = stage.world_of(mate).x - here.top.x
			return mate.on != Body.AIR and absf(off) <= reach
	)


## Falso enquanto houver alguém em cima, ou a caminho, de uma peça que mexe, ou outra
## pessoa na frente na fila.
func _is_my_turn(at: Vector3) -> bool:
	var next: SolidData = stage.level.solid(stage.level.path[_reached + 1])
	if next.kind == SolidData.Kind.FIXED:
		return true
	if stage.piece_named(next.id).is_broken():
		return false
	var team: Array[Walker] = _team()
	for mate: Walker in stage.walkers:
		if mate == walker or mate.is_out() or mate.held_by != 0:
			continue
		var x: float = stage.world_of(mate).x
		if mate in team:
			if x > at.x + 0.01 or (absf(x - at.x) <= 0.01 and mate.order < walker.order):
				return false
		elif x > at.x and x <= next.top.x + next.size.x / 2.0 + Stage.FOOTING:
			return false
	return true


func _loose_near(at: Vector3) -> Prop:
	var best: Prop = null
	for prop: Prop in stage.props:
		if (
			not prop.is_power()
			and prop.held_by == 0
			and prop.pos.x < at.x + 3.0
			and prop.on != Body.AIR
		):
			if best == null or prop.pos.distance_to(at) < best.pos.distance_to(at):
				best = prop
	return best


func _next_top() -> Vector3:
	var next: int = mini(_reached + 1, stage.level.path.size() - 1)
	return stage.level.solid(stage.level.path[next]).top


## Obstáculo baixo logo à frente, que se passa pulando.
func _wall_ahead(at: Vector3) -> bool:
	return stage.pieces.any(
		func(piece: Piece) -> bool:
			var off: float = piece.data.top.x - piece.data.size.x / 2.0 - at.x
			var rise: float = piece.data.top.y - at.y
			var is_low: bool = rise > stage.balance.step_up and rise <= 1.2
			return piece.data.kind == SolidData.Kind.FIXED and is_low and off > 0.0 and off < 1.0
	)


## Ponta da peça de agora, no mundo.
func _edge() -> float:
	var piece: Piece = stage.piece_named(stage.level.path[_reached])
	var end: Vector3 = piece.data.top + Vector3(piece.data.size.x / 2.0, 0, 0)
	return (piece.frame() * end).x


## Primeira passagem fechada entre a pessoa e a próxima peça.
func _closed_gate(at: Vector3) -> Piece:
	for piece: Piece in stage.pieces:
		if piece.data.kind != SolidData.Kind.GATE or piece.value > 0.0:
			continue
		if piece.data.top.x > at.x and piece.data.top.x < _next_top().x:
			return piece
	return null


func _toward(at: Vector3, target: Vector3) -> Vector2:
	var off: Vector2 = Vector2(target.x - at.x, target.z - at.z)
	return Vector2.ZERO if off.length() < 0.15 else off.normalized()
