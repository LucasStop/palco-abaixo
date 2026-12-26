class_name Arena
extends Node3D

## A fase na cena: desenha as peças, junta as pessoas e liga as regras de `Stage`
## ao relógio da rede. Só quem hospeda chama `step_world`.

## Sem `CityLook`, a peça fica cinza.
const GRAYS: Dictionary[SolidData.Kind, float] = {
	SolidData.Kind.FIXED: 0.42,
	SolidData.Kind.BUOY: 0.62,
	SolidData.Kind.LIFT: 0.7,
	SolidData.Kind.SEESAW: 0.78,
	SolidData.Kind.PLATE: 0.95,
	SolidData.Kind.GATE: 0.22,
	SolidData.Kind.PLANK: 0.86,
	SolidData.Kind.RIM: 0.5,
	SolidData.Kind.SPIT: 0.74,
}

## Na ordem de `Balance.Thing`.
const THINGS: Array[PackedScene] = [
	preload("res://assets/models/saco.glb"),
	preload("res://assets/models/caixa.glb"),
	preload("res://assets/models/barril.glb"),
	preload("res://assets/models/balao.glb"),
	preload("res://assets/models/milho.glb"),
]
## Onde o objeto aparece em quem o tem, para a frente e para cima do lugar de
## verdade: peso nos braços, balão no alto, milho nas costas.
const IN_ARMS: Vector3 = Vector3(0.95, -0.8, 0)
const BALLOON_AT: Vector3 = Vector3(-0.35, 0.3, 0)
const CORN_AT: Vector3 = Vector3(-0.75, -0.8, 0)
## Quanto o pano da bandeira sobe no mastro, e a que velocidade.
const FLAG_RISE: float = 1.45
const FLAG_SPEED: float = 3.0
const DECK: float = 0.3
## Elevador: altura do gancho das cordas e da viga, a partir do tablado em repouso, e o
## tamanho do tablado para o qual a moldura foi desenhada.
const HOOK: float = 3.0
const BEAM: float = 4.8
const CABIN: Vector2 = Vector2(3, 4)
## Folga entre a gangorra e o truque, para a ponta descer sem encostar nas rodas.
const AXLE: float = 0.6
## Nos últimos segundos quebrada, a tábua cresce de volta.
const PLANK_GROW: float = 0.5
## Tremor da peça perto do limite, em metros.
const TREMBLE: float = 0.04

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

## Som e poeira. Nulo atrás do menu.
var effects: LevelEffects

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

## Vidas, resultado, pedaços e o chefe, para todos verem o mesmo.
var standing: Array:
	get:
		# Cópia: o netfox compara com o que guardou, e a lista muda no lugar.
		var values: Array = [stage.lives, stage.result, stage.taken.duplicate()]
		if stage.boss != null:
			values.append_array([stage.boss.turned, stage.boss.held])
		return values
	set(values):
		stage.lives = values[0]
		stage.result = values[1]
		stage.taken = values[2]
		if stage.boss != null:
			stage.boss.turned = values[3]
			stage.boss.held = values[4]

var _blocks: Array[Node3D] = []
## Cabo de cada elevador, pelo índice da peça.
var _cables: Dictionary[int, MeshInstance3D] = {}
var _before: Array[Transform3D] = []
var _now: Array[Transform3D] = []
var _things: Array[Node3D] = []
var _things_before: PackedVector3Array = []
var _things_now: PackedVector3Array = []
## Quais objetos estavam fora da fase quando os lugares foram guardados.
var _things_out: Array[bool] = []
var _noted_tick: int = 0
var _shards: Array[Node3D] = []
var _cloths: Array[Node3D] = []
var _look: CityLook
## Nula sem chefe ou sem `CityLook`.
var _grill: Grill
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
	_look = CityLook.of(level)
	if _look != null:
		add_child(Scenery.new(_look))
	if _look != null and stage.boss != null:
		_grill = Grill.new(stage.boss)
		add_child(_grill)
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
	# Atrás do menu não há o que mandar nem ouvir.
	if crew.is_empty():
		return
	effects = LevelEffects.new(self)
	add_child(effects)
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


func _process(delta: float) -> void:
	var fraction: float = clampf(NetworkTime.tick_factor, 0.0, 1.0)
	for index: int in _blocks.size():
		var block: Transform3D = _before[index].interpolate_with(_now[index], fraction)
		var rest: Vector3 = stage.pieces[index].data.top
		rest.y -= stage.pieces[index].data.size.y / 2.0
		_blocks[index].transform = block * Transform3D(Basis.IDENTITY, rest)
		if stage.pieces[index].is_strained(stage.balance) and not Options.current.reduce_motion:
			_blocks[index].position.x += sin(Time.get_ticks_msec() * 0.05) * TREMBLE
		# Passagem toda aberta está dentro do chão e brigaria com ele na tela.
		var data: SolidData = stage.pieces[index].data
		var is_gate: bool = data.kind == SolidData.Kind.GATE
		_blocks[index].visible = not is_gate or stage.pieces[index].value < data.size.y
		if data.kind == SolidData.Kind.PLANK:
			# Antes de voltar ela já cresce no lugar, para ninguém ser pego de surpresa.
			var back: float = 1.0 - stage.pieces[index].value / PLANK_GROW
			_blocks[index].visible = back > 0.0
			_blocks[index].scale = Vector3.ONE * maxf(0.01, back)
	_stretch_cables()
	for index: int in _things.size():
		_things[index].position = _things_before[index].lerp(_things_now[index], fraction)
		_things[index].visible = not _things_out[index]
	for player: Player in players:
		player.show_at(fraction)
	_show_held()
	_show_marks(delta)


func _show_held() -> void:
	for index: int in _things.size():
		var prop: Prop = stage.props[index]
		var carrier: Player = player_with(prop.held_by) if prop.held_by != 0 else null
		var shift: Vector3 = Vector3.ZERO
		if carrier != null:
			shift = IN_ARMS
			if prop.is_power():
				shift = BALLOON_AT if prop.kind == Balance.Thing.BALLOON else CORN_AT
			shift = shift.rotated(Vector3.UP, carrier.rotation.y)
		var shape: Node3D = _things[index].get_child(0)
		shape.position = shift
		# O número de quem carrega já soma este.
		shape.get_child(-1).visible = carrier == null or prop.is_power()


func _show_marks(delta: float) -> void:
	for index: int in _shards.size():
		_shards[index].visible = stage.taken[index] == 0
		if not Options.current.reduce_motion:
			_shards[index].rotation.y += delta * 1.5
	var reached: int = reached_flag()
	for index: int in _cloths.size():
		var goal: float = FLAG_RISE if index <= reached else 0.0
		var cloth: Node3D = _cloths[index]
		cloth.position.y = move_toward(cloth.position.y, goal, FLAG_SPEED * delta)


## Vem no estado das pessoas; a de `Stage` só existe em quem hospeda.
func reached_flag() -> int:
	var reached: int = -1
	for walker: Walker in stage.walkers:
		reached = maxi(reached, walker.flag)
	return reached


## A turma chegou à churrasqueira, que fica depois da última bandeira.
func is_boss_time() -> bool:
	return stage.boss != null and reached_flag() == stage.level.flags.size() - 1


func has_sea() -> bool:
	return _look != null and is_finite(_look.sea)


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


## O nó fica no centro da caixa da peça, que é o que `_process` move.
func _add_block(piece: Piece) -> void:
	var data: SolidData = piece.data
	var block: Node3D = Node3D.new()
	_blocks.append(block)
	add_child(block)
	var top: Vector3 = Vector3.UP * data.size.y / 2.0
	if _look == null:
		var gray: MeshInstance3D = Scenery.block(data.size, "areia/areia")
		gray.material_override = Models.flat_paint(Color.from_hsv(0, 0, GRAYS[data.kind]))
		block.add_child(gray)
	elif data.kind == SolidData.Kind.PLATE:
		var plate: MeshInstance3D = Scenery.still(&"trava")
		plate.position = top + Vector3.DOWN * 0.1
		block.add_child(plate)
	elif data.kind == SolidData.Kind.BUOY:
		_dress_buoy(block, data.size, top)
	elif data.kind == SolidData.Kind.LIFT:
		_dress_lift(block, data, top)
	elif data.kind == SolidData.Kind.SEESAW:
		_dress_seesaw(block, data)
	elif data.kind == SolidData.Kind.PLANK:
		_dress_plank(block, data.size)
	elif data.kind == SolidData.Kind.SPIT:
		block.add_child(_grill.spit(piece))
	else:
		block.add_child(Scenery.block(data.size, _look.paints.get(data.id, _look.paint)))


## Tablado de madeira diz onde pisar; as boias dizem que ele afunda.
func _dress_buoy(block: Node3D, size: Vector3, top: Vector3) -> void:
	var deck: MeshInstance3D = Scenery.block(Vector3(size.x, DECK, size.z), "madeira/madeira")
	deck.position = top + Vector3.DOWN * DECK / 2.0
	block.add_child(deck)
	var float_column: MeshInstance3D = Scenery.still(&"flutuador")
	float_column.position = -top
	block.add_child(float_column)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var ring: MeshInstance3D = Scenery.still(&"boia")
		var out: Vector2 = Vector2(size.x, size.z) / 2.0 - Vector2.ONE * 0.2
		ring.position = top + Vector3(corner.x * out.x, -0.04, corner.y * out.y)
		ring.scale = Vector3.ONE * 0.9
		block.add_child(ring)


## Tablado pendurado. O cabo passa por uma viga e desce até o outro lado: quem vê um
## subir enquanto o outro desce entende a peça.
func _dress_lift(block: Node3D, data: SolidData, top: Vector3) -> void:
	var deck: MeshInstance3D = Scenery.block(data.size, "madeira/madeira")
	block.add_child(deck)
	var cabin: MeshInstance3D = Scenery.still(&"cabine")
	cabin.scale = Vector3(data.size.x / CABIN.x, 1, data.size.z / CABIN.y)
	cabin.position = top
	block.add_child(cabin)
	var cable: MeshInstance3D = Scenery.block(Vector3(0.1, 1, 0.1), "madeira/madeira")
	cable.material_override = Models.flat_paint(Color("#2B1A2F"))
	block.add_child(cable)
	_cables[_blocks.size() - 1] = cable
	var wheel: MeshInstance3D = Scenery.still(&"roldana")
	_put(wheel, data.top + Vector3.UP * BEAM)
	var other: Vector3 = stage.level.solid(data.link).top
	# Um dos dois lados põe a viga, com um pé no meio.
	if data.id < data.link:
		var along: Vector3 = other - data.top
		var beam: MeshInstance3D = Scenery.block(
			Vector3(0.3, 0.3, along.length() + 1.0), "madeira/madeira"
		)
		var middle: Vector3 = (data.top + other) / 2.0
		beam.basis = Basis.looking_at(along)
		_put(beam, middle + Vector3.UP * (BEAM + 0.6))
		var tall: float = BEAM + 0.6 + middle.y - stage.level.fall_line
		var post: MeshInstance3D = Scenery.block(Vector3(0.4, tall, 0.4), "madeira/madeira")
		_put(post, middle + Vector3.UP * (BEAM + 0.6 - tall / 2.0))


## Vagão-prancha com as pontas listradas, que são o que sobe e desce. O eixo e o que o
## segura ficam parados embaixo.
func _dress_seesaw(block: Node3D, data: SolidData) -> void:
	block.add_child(Scenery.block(data.size, "madeira/madeira"))
	for side: int in [-1, 1]:
		var tip: MeshInstance3D = Scenery.block(
			Vector3(0.5, data.size.y + 0.1, data.size.z + 0.1), "lona/lona"
		)
		tip.position.x = side * (data.size.x - 0.45) / 2.0
		block.add_child(tip)
	var under: Vector3 = data.top + Vector3.DOWN * data.size.y
	var axle: MeshInstance3D = Scenery.block(Vector3(0.5, AXLE, data.size.z * 0.8), "lona/lona")
	_put(axle, under + Vector3.DOWN * AXLE / 2.0)
	_put(Scenery.still(_look.pivot), under + Vector3.DOWN * AXLE)


## Pedaço rachado do tablado, com uma ripa clara pregada em cada ponta.
func _dress_plank(block: Node3D, size: Vector3) -> void:
	block.add_child(Scenery.block(size, "rachada/madeira"))
	for side: int in [-1, 1]:
		var batten: MeshInstance3D = Scenery.block(
			Vector3(0.3, 0.12, size.z + 0.1), "madeira/madeira"
		)
		batten.position = Vector3(side * (size.x / 2.0 - 0.3), size.y / 2.0, 0)
		block.add_child(batten)


## O cabo cobre da viga até o gancho, onde quer que o tablado esteja.
func _stretch_cables() -> void:
	for index: int in _cables:
		var data: SolidData = stage.pieces[index].data
		var hook: float = data.size.y / 2.0 + HOOK
		var rise: float = _blocks[index].position.y + data.size.y / 2.0 - data.top.y
		var long: float = BEAM - HOOK - rise
		_cables[index].scale.y = long
		_cables[index].position.y = hook + long / 2.0


func _add_thing(prop: Prop) -> void:
	var thing: Node3D = Node3D.new()
	var shape: Node3D = Node3D.new()
	thing.add_child(shape)
	shape.add_child(Models.still(THINGS[prop.kind]))
	var label: Label3D = Player.weight_label(1.1, stage.weight_alone(prop))
	if prop.is_power():
		var is_balloon: bool = prop.kind == Balance.Thing.BALLOON
		label.text = "=%d" % stage.balance.balloon_weight
		if not is_balloon:
			label.text = "+%d" % stage.balance.corn_weight
		label.position.y += 0.3
	shape.add_child(label)
	_things.append(thing)
	add_child(thing)


func _add_goal() -> void:
	for flag: Vector3 in stage.level.flags:
		var post: Node3D = Node3D.new()
		Models.spawn(post, preload("res://assets/models/mastro.glb"))
		_cloths.append(post.find_child("pano", true, false))
		_put(post, flag)
	for shard: Vector3 in stage.level.shards:
		var piece: Node3D = Scenery.still(&"pedaco")
		_shards.append(piece)
		_put(piece, shard + Vector3.UP * 0.2)
	if stage.boss != null:
		return
	var ring: CylinderMesh = CylinderMesh.new()
	ring.top_radius = stage.level.goal_radius
	ring.bottom_radius = stage.level.goal_radius
	ring.height = 0.04
	var spot: MeshInstance3D = MeshInstance3D.new()
	spot.mesh = ring
	spot.material_override = Models.flat_paint(Color("#F9B233"))
	_put(spot, stage.level.goal + Vector3.UP * 0.02)
	_put(Scenery.still(&"chegada"), stage.level.goal)


func _put(node: Node3D, at: Vector3) -> void:
	node.position = at
	add_child(node)


func is_thing_shown(index: int) -> bool:
	return _things[index].visible


## Onde o objeto está desenhado agora.
func shown_thing(index: int) -> Vector3:
	return _things[index].position
