class_name Pings
extends Node

## Lugares apontados. Filho de `Main` com nome fixo, para a rede o achar. Quem aponta
## pede a quem hospeda, que confere e repassa a quem joga. Cada pessoa tem um lugar
## por vez, e ninguém muda a fase com isso.

signal pinged(id: int)

const RING_LIFT: float = 0.08
## Alturas em que o clique procura chão, e o passo da procura, em metros.
const TOP: float = 15.0
const BOTTOM: float = -5.0
const STEP: float = 0.1

## Quem apontou e onde.
var spots: Dictionary[int, Vector3] = {}

var _main: Main
var _left: Dictionary[int, float] = {}
var _rings: Dictionary[int, MeshInstance3D] = {}
## Só em quem hospeda: quando cada um pode apontar de novo, em milissegundos.
var _next_at: Dictionary[int, int] = {}


func _init(main: Main) -> void:
	name = "Pings"
	_main = main


func clear() -> void:
	for id: int in spots.keys():
		_remove(id)
	_next_at.clear()


func _unhandled_input(event: InputEvent) -> void:
	if PlayerInput.blocked or _main.arena == null or not event.is_action_pressed(&"point"):
		return
	var me: Player = _main.arena.player_with(multiplayer.get_unique_id())
	if me == null:
		return
	get_viewport().set_input_as_handled()
	var stage: Stage = _main.arena.stage
	if event is InputEventMouseButton:
		var ray: Array[Vector3] = _main.view.ray_at((event as InputEventMouseButton).position)
		point(floor_on_ray(stage, ray[0], ray[1], me.position.y))
		return
	# Sem mouse, aponta à frente de quem joga.
	var ahead: Vector2 = me.walker.facing.normalized() * stage.balance.ping_distance
	var at: Vector3 = me.position + Vector3(ahead.x, 0, ahead.y)
	var height: float = stage.floor_below(at)
	point(Vector3(at.x, height if height > -INF else at.y, at.z))


## O primeiro chão que o clique encontra ou, no vazio, o ponto na altura `level_y`.
static func floor_on_ray(stage: Stage, from: Vector3, way: Vector3, level_y: float) -> Vector3:
	var at: Vector3 = from + way * ((TOP - from.y) / way.y)
	while at.y > BOTTOM:
		var height: float = stage.floor_below(at)
		if height >= at.y:
			return Vector3(at.x, height, at.z)
		at += way * STEP
	return from + way * ((level_y - from.y) / way.y)


func point(at: Vector3) -> void:
	if multiplayer.is_server():
		_accept(1, at)
	else:
		_ask.rpc_id(1, at)


@rpc("any_peer", "reliable")
func _ask(at: Vector3) -> void:
	if multiplayer.is_server():
		_accept(multiplayer.get_remote_sender_id(), at)


## O pedido vem da rede: só vale de quem joga, perto de quem apontou e sem pressa.
func _accept(id: int, at: Vector3) -> void:
	var arena: Arena = _main.arena
	var player: Player = arena.player_with(id) if arena != null else null
	if player == null or arena.stage.result != Stage.Result.NONE or not at.is_finite():
		return
	var balance: Balance = arena.stage.balance
	var now: int = Time.get_ticks_msec()
	var is_far: bool = at.distance_to(arena.stage.world_of(player.walker)) > balance.ping_reach
	if is_far or now < _next_at.get(id, 0):
		return
	_next_at[id] = now + int(balance.ping_every * 1000.0)
	for other: int in arena.guests():
		_show.rpc_id(other, id, at)
	_show(id, at)


@rpc("authority", "reliable")
func _show(id: int, at: Vector3) -> void:
	# A fase pode ter acabado no caminho, ou quem apontou ter saído.
	if not _plays(id):
		return
	_remove(id)
	spots[id] = at
	_left[id] = _main.arena.stage.balance.ping_seconds
	_rings[id] = _ring()
	_main.arena.add_child(_rings[id])
	_rings[id].position = at + Vector3.UP * RING_LIFT
	pinged.emit(id)


func _process(delta: float) -> void:
	for id: int in spots.keys():
		_left[id] -= delta
		if _left[id] <= 0.0 or not _plays(id):
			_remove(id)


func _plays(id: int) -> bool:
	return _main.arena != null and _main.arena.player_with(id) != null


func _remove(id: int) -> void:
	# O anel vive na fase e some com ela.
	if _rings.has(id) and is_instance_valid(_rings[id]):
		_rings[id].queue_free()
	_rings.erase(id)
	spots.erase(id)
	_left.erase(id)


static func _ring() -> MeshInstance3D:
	var shape: TorusMesh = TorusMesh.new()
	shape.inner_radius = 0.55
	shape.outer_radius = 0.8
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color("#F2B632")
	shape.material = paint
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = shape
	ring.scale.y = 0.3
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ring
