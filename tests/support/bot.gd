class_name Bot
extends RefCounted

## Joga a fase sozinho, com os mesmos comandos de uma pessoa: anda pelo caminho
## escrito em `LevelData.path` e abre as travas no meio dele.

var stage: Stage
var walker: Walker
var move: Vector2 = Vector2.ZERO
var jump: bool = false

## Última peça do caminho em que pisou.
var _reached: int = 0


func _init(in_stage: Stage, in_walker: Walker) -> void:
	stage = in_stage
	walker = in_walker


func think() -> void:
	jump = false
	move = Vector2.ZERO
	if walker.is_out():
		return
	var at: Vector3 = stage.world_of(walker)
	if walker.on == Body.AIR:
		move = _toward(at, _next_top())
		return
	var here: int = stage.level.path.find(stage.pieces[walker.on].data.id)
	if here != -1:
		_reached = here
	var gate: Piece = _closed_gate(at)
	if gate != null:
		move = _toward(at, stage.level.solid(gate.data.link).top)
		return
	if _reached == stage.level.path.size() - 1:
		if not stage.is_home(walker):
			move = _toward(at, stage.level.goal)
		return
	move = _toward(at, _next_top())
	jump = at.x > _edge() - 0.35


func _next_top() -> Vector3:
	var next: int = mini(_reached + 1, stage.level.path.size() - 1)
	return stage.level.solid(stage.level.path[next]).top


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
