class_name Arena
extends Node3D

## A fase na cena: desenha as peças, junta as pessoas e liga as regras de `Stage`
## ao relógio da rede. Só quem hospeda chama `step_world`.

const GRAYS: Dictionary[SolidData.Kind, float] = {
	SolidData.Kind.FIXED: 0.42,
	SolidData.Kind.BUOY: 0.62,
	SolidData.Kind.LIFT: 0.7,
	SolidData.Kind.SEESAW: 0.78,
	SolidData.Kind.PLATE: 0.95,
	SolidData.Kind.GATE: 0.22,
}

## Passos até uma ordem valer também para o convidado mais atrasado: 0,4 s.
const ORDER_WAIT: int = 12

## O máximo que um objeto no ar anda por segundo, no plano e na altura.
const THING_SPEED: Vector2 = Vector2(12.0, 16.0)
## Quanto do que sobra de uma correção da rede aparece a cada passo.
const CATCH_UP: float = 0.2

var stage: Stage
var players: Array[Player] = []
## Parada: nada anda. Só com uma pessoa, porque em grupo a fase é de todos.
var halted: bool = false

## Estado das peças, enviado pela rede num valor só.
var pieces: PackedFloat32Array:
	get:
		var values: PackedFloat32Array = []
		for piece: Piece in stage.pieces:
			values.append(piece.value)
		return values
	set(values):
		if values.size() != stage.pieces.size():
			return
		for index: int in values.size():
			stage.pieces[index].value = values[index]

## Estado dos objetos, também num valor só.
var things: Array:
	get:
		return stage.props.map(func(prop: Prop) -> Array: return prop.pack())
	set(values):
		if values.size() != stage.props.size():
			return
		for index: int in values.size():
			stage.props[index].unpack(values[index])

## Vidas, resultado e pedaços, para todos verem o mesmo.
var standing: Array:
	get:
		# Cópia: o netfox compara com o que guardou, e a lista muda no lugar.
		return [stage.lives, stage.result, stage.taken.duplicate()]
	set(values):
		stage.lives = values[0]
		stage.result = values[1]
		stage.taken = values[2]

var _blocks: Array[MeshInstance3D] = []
var _before: Array[Transform3D] = []
var _now: Array[Transform3D] = []
var _things: Array[Node3D] = []
var _things_before: PackedVector3Array = []
var _things_now: PackedVector3Array = []
## Quais objetos estavam fora da fase quando os lugares foram guardados.
var _things_out: Array[bool] = []
var _noted_tick: int = 0
var _shards: Array[MeshInstance3D] = []
## Quem começou esta fase.
var _crew: Array[int] = []


## `crew` é o personagem de cada pessoa, pelo id dela na rede; `crowned`, quem entra
## de coroa.
func _init(
	level: LevelData,
	difficulty: Balance.Difficulty,
	crew: Dictionary[int, int],
	crowned: PackedInt32Array = []
) -> void:
	name = "Arena"
	stage = Stage.new(level, load("res://data/balance.tres"), difficulty)
	for piece: Piece in stage.pieces:
		_add_block(piece)
	_add_goal()
	for prop: Prop in stage.props:
		_add_thing(prop)
	_crew = crew.keys()
	for id: int in crew:
		var walker: Walker = Walker.new(id, crew[id])
		stage.add_walker(walker)
		var player: Player = Player.new(self, walker)
		player.crown.visible = crowned.has(id)
		players.append(player)
		add_child(player)
	# Atrás do menu não há o que mandar.
	if crew.is_empty():
		return
	var sync: StateSynchronizer = StateSynchronizer.new()
	sync.root = self
	sync.properties = [":pieces", ":things", ":standing"]
	only_for_players(sync.visibility_filter)
	add_child(sync)


func _ready() -> void:
	stage.send_order = _send_order
	NetworkTime.on_tick.connect(_on_tick)
	NetworkTime.after_tick_loop.connect(_note_places)
	_note_places()
	_note_places()
	# Criada no meio de um quadro, ela só desenharia no seguinte, com tudo na origem.
	_process(0.0)


func _process(_delta: float) -> void:
	var fraction: float = clampf(NetworkTime.tick_factor, 0.0, 1.0)
	for index: int in _blocks.size():
		var block: Transform3D = _before[index].interpolate_with(_now[index], fraction)
		var rest: Vector3 = stage.pieces[index].data.top
		rest.y -= stage.pieces[index].data.size.y / 2.0
		_blocks[index].transform = block * Transform3D(Basis.IDENTITY, rest)
		# Passagem toda aberta está dentro do chão e brigaria com ele na tela.
		var data: SolidData = stage.pieces[index].data
		var is_gate: bool = data.kind == SolidData.Kind.GATE
		_blocks[index].visible = not is_gate or stage.pieces[index].value < data.size.y
	for index: int in _things.size():
		_things[index].position = _things_before[index].lerp(_things_now[index], fraction)
		_things[index].visible = not _things_out[index]
	for index: int in _shards.size():
		_shards[index].visible = stage.taken[index] == 0
	for player: Player in players:
		player.show_at(fraction)


func player_with(id: int) -> Player:
	for player: Player in players:
		if player.walker.id == id:
			return player
	return null


## Quem caiu da rede sai na hora; o que carregava, quem hospeda solta no passo
## seguinte.
func remove_player(id: int) -> void:
	var player: Player = player_with(id)
	if player == null:
		return
	players.erase(player)
	stage.walkers.erase(player.walker)
	player.queue_free()


## Quem espera na sala não tem esta fase, e a rede não deve mandá-la a ele.
func only_for_players(filter: PeerVisibilityFilter) -> void:
	filter.add_visibility_filter(_crew.has)


## Os outros computadores que jogam esta fase.
func guests() -> Array[int]:
	var ids: Array[int] = []
	for id: int in multiplayer.get_peers():
		if player_with(id) != null:
			ids.append(id)
	return ids


func _on_tick(delta: float, _tick: int) -> void:
	if is_multiplayer_authority() and not halted:
		stage.order_wait = ORDER_WAIT
		stage.step_world(delta)


## Sem relógio andando não há passo futuro para marcar.
func _send_order(walker: Walker, what: Array) -> void:
	if not NetworkTime.is_initial_sync_done():
		stage.obey(walker, what)
		return
	for player: Player in players:
		if player.walker == walker:
			player.order(what)


## Anda do lugar desenhado até o verdadeiro. O que passar da velocidade possível é
## correção da rede, e aparece aos poucos em vez de saltar. Só desenho: o estado já
## está certo. `reach` é o máximo no plano e na altura.
static func ease_to(from: Vector3, to: Vector3, reach: Vector2) -> Vector3:
	var flat: Vector2 = Vector2(to.x - from.x, to.z - from.z)
	flat = flat.limit_length(_eased(flat.length(), reach.x))
	var up: float = to.y - from.y
	up = signf(up) * minf(absf(up), _eased(absf(up), reach.y))
	return from + Vector3(flat.x, up, flat.y)


static func _eased(distance: float, reach: float) -> float:
	return minf(distance, reach + maxf(0.0, distance - reach) * CATCH_UP)


func _note_places() -> void:
	# Um quadro lento roda vários passos de uma vez.
	var seconds: float = maxi(1, NetworkTime.tick - _noted_tick) * NetworkTime.ticktime
	_noted_tick = NetworkTime.tick
	_before = _now
	_now = []
	for piece: Piece in stage.pieces:
		_now.append(piece.frame())
	_things_before = _things_now
	_things_now = []
	var were_out: Array[bool] = _things_out
	_things_out = []
	for index: int in stage.props.size():
		_things_out.append(stage.props[index].is_out())
		var at: Vector3 = stage.world_of(stage.props[index])
		# Objeto que voltou ao lugar aparece lá, sem deslizar pela fase.
		if _things_before.size() <= index or were_out[index]:
			_things_now.append(at)
			if _things_before.size() > index:
				_things_before[index] = at
			continue
		var is_flying: bool = stage.props[index].on == Body.AIR
		var speed: Vector2 = THING_SPEED if is_flying else Vector2(stage.balance.walk_speed, 9.0)
		_things_now.append(ease_to(_things_before[index], at, speed * seconds))
	for player: Player in players:
		player.note_place(seconds)


func _add_block(piece: Piece) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = piece.data.size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color.from_hsv(0, 0, GRAYS[piece.data.kind])
	mesh.material = material
	var block: MeshInstance3D = MeshInstance3D.new()
	block.mesh = mesh
	_blocks.append(block)
	add_child(block)


func _add_thing(prop: Prop) -> void:
	var side: float = 0.4 + 0.15 * stage.weight_alone(prop)
	var mesh: PrimitiveMesh
	if prop.kind == Balance.Thing.BARREL:
		var barrel: CylinderMesh = CylinderMesh.new()
		barrel.height = side
		barrel.top_radius = side / 2.0
		barrel.bottom_radius = side / 2.0
		mesh = barrel
	elif prop.kind == Balance.Thing.BALLOON:
		var ball: SphereMesh = SphereMesh.new()
		ball.radius = side / 2.0
		ball.height = side
		mesh = ball
	elif prop.kind == Balance.Thing.CORN:
		var bag: PrismMesh = PrismMesh.new()
		bag.size = Vector3.ONE * side
		mesh = bag
	else:
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3.ONE * side
		mesh = box
	var thing: Node3D = Node3D.new()
	var shape: MeshInstance3D = MeshInstance3D.new()
	shape.mesh = mesh
	shape.position.y = side / 2.0
	thing.add_child(shape)
	var label: Label3D = Player.weight_label(side + 0.3, stage.weight_alone(prop))
	if prop.is_power():
		var is_balloon: bool = prop.kind == Balance.Thing.BALLOON
		label.text = "=%d" % stage.balance.balloon_weight
		if not is_balloon:
			label.text = "+%d" % stage.balance.corn_weight
		# Vestido, fica acima do peso da pessoa.
		label.position.y += 0.4
	thing.add_child(label)
	_things.append(thing)
	add_child(thing)


func _add_goal() -> void:
	for flag: Vector3 in stage.level.flags:
		_add_post(flag, 0.08, 2.0)
	_add_post(stage.level.goal, stage.level.goal_radius, 0.04)
	for shard: Vector3 in stage.level.shards:
		_shards.append(_add_post(shard, 0.25, 0.5))


func _add_post(at: Vector3, radius: float, height: float) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var post: MeshInstance3D = MeshInstance3D.new()
	post.mesh = mesh
	post.position = at + Vector3.UP * height / 2.0
	add_child(post)
	return post


func is_thing_shown(index: int) -> bool:
	return _things[index].visible


## Onde o objeto está desenhado agora.
func shown_thing(index: int) -> Vector3:
	return _things[index].position
