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

var stage: Stage
var players: Array[Player] = []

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

var _blocks: Array[MeshInstance3D] = []
var _before: Array[Transform3D] = []
var _now: Array[Transform3D] = []
var _things: Array[Node3D] = []
var _things_before: PackedVector3Array = []
var _things_now: PackedVector3Array = []


## `crew` é o personagem de cada pessoa, pelo id dela na rede.
func _init(level: LevelData, difficulty: Balance.Difficulty, crew: Dictionary[int, int]) -> void:
	name = "Arena"
	stage = Stage.new(level, load("res://data/balance.tres"))
	stage.difficulty = difficulty
	for piece: Piece in stage.pieces:
		_add_block(piece)
	_add_goal()
	for prop: Prop in stage.props:
		_add_thing(prop)
	for id: int in crew:
		var walker: Walker = Walker.new(id, crew[id])
		stage.add_walker(walker)
		var player: Player = Player.new(self, walker)
		players.append(player)
		add_child(player)
	var sync: StateSynchronizer = StateSynchronizer.new()
	sync.root = self
	sync.properties = [":pieces", ":things"]
	add_child(sync)


func _ready() -> void:
	stage.send_order = _send_order
	NetworkTime.on_tick.connect(_on_tick)
	NetworkTime.after_tick_loop.connect(_note_places)
	_note_places()
	_note_places()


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
		_things[index].visible = not stage.props[index].is_out()
	for player: Player in players:
		player.show_at(fraction)


func _on_tick(delta: float, _tick: int) -> void:
	if is_multiplayer_authority():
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


func _note_places() -> void:
	_before = _now
	_now = []
	for piece: Piece in stage.pieces:
		_now.append(piece.frame())
	_things_before = _things_now
	_things_now = []
	for index: int in stage.props.size():
		var at: Vector3 = stage.world_of(stage.props[index])
		_things_now.append(at)
		# Objeto que voltou ao lugar aparece lá, sem deslizar pela fase.
		if _things_before.size() > index and _things_before[index].distance_to(at) > 3.0:
			_things_before[index] = at
	for player: Player in players:
		player.note_place()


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
	else:
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3.ONE * side
		mesh = box
	var thing: Node3D = Node3D.new()
	var shape: MeshInstance3D = MeshInstance3D.new()
	shape.mesh = mesh
	shape.position.y = side / 2.0
	thing.add_child(shape)
	thing.add_child(Player.weight_label(side + 0.3, stage.weight_alone(prop)))
	_things.append(thing)
	add_child(thing)


func _add_goal() -> void:
	for flag: Vector3 in stage.level.flags:
		_add_post(flag, 0.08, 2.0)
	_add_post(stage.level.goal, stage.level.goal_radius, 0.04)


func _add_post(at: Vector3, radius: float, height: float) -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var post: MeshInstance3D = MeshInstance3D.new()
	post.mesh = mesh
	post.position = at + Vector3.UP * height / 2.0
	add_child(post)
