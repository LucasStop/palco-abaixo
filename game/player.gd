class_name Player
extends Node3D

## Uma pessoa na cena: junta as regras de `Walker`, os comandos e o netfox. O
## estado só muda em `simulate`; o resto é desenho.

const COLORS: Array[Color] = [
	Color(0.85, 0.85, 0.85), Color(0.68, 0.68, 0.68), Color(0.5, 0.5, 0.5), Color(0.32, 0.32, 0.32)
]

## Passos de folga de uma ordem: 130 ms, mais que o atraso de ida do teste de rede.
const ORDER_DELAY: int = 4

var walker: Walker
var input: PlayerInput = PlayerInput.new()
var arena: Arena
## De brincadeira: quem pegou mais pedaços na fase anterior.
var crown: MeshInstance3D

## Estado enviado pela rede, num valor só: o netfox manda apenas o que mudou e sem
## garantia de entrega, então lugar e apoio separados poderiam se desencontrar.
var state: Array:
	get:
		return walker.pack()
	set(value):
		walker.unpack(value)

## Ordens de quem hospeda, pelo passo em que valem.
var _orders: Dictionary[int, Array] = {}
## Lugar no mundo no passo anterior e neste, só para desenhar.
var _before: Vector3
var _now: Vector3
var _returns: int = 0
var _is_out: bool = false
var _shadow: MeshInstance3D
var _mark: MeshInstance3D
var _label: Label3D


func _init(in_arena: Arena, in_walker: Walker) -> void:
	arena = in_arena
	walker = in_walker
	name = str(walker.id)
	input.name = "Input"
	input.set_multiplayer_authority(walker.id)
	input.is_loaded = func() -> bool: return walker.burden > 0
	add_child(input)
	_add_body()
	crown.visible = false
	var sync: RollbackSynchronizer = RollbackSynchronizer.new()
	sync.root = self
	# Cada um prevê só o próprio (ADR 0002): os outros chegam prontos de quem hospeda.
	sync.enable_input_broadcast = false
	sync.state_properties = [":state"]
	for command: String in ["move", "jump", "act", "skill", "push"]:
		sync.input_properties.append("Input:" + command)
	arena.only_for_players(sync.visibility_filter)
	add_child(sync)


func _ready() -> void:
	snap()


func _rollback_tick(delta: float, tick: int, is_fresh: bool) -> void:
	_obey_until(tick)
	if arena.halted:
		return
	simulate(delta)
	if is_fresh and is_multiplayer_authority():
		note_act()


## Também as de passos pulados: se os comandos de um convidado se perdem, o passo
## da ordem pode nunca ser simulado. `obeyed` volta junto com o estado.
func _obey_until(tick: int) -> void:
	var due: Array[int] = _orders.keys().filter(
		func(at: int) -> bool: return at > walker.obeyed and at <= tick
	)
	due.sort()
	for at: int in due:
		for what: Array in _orders[at]:
			arena.stage.obey(walker, what)
		walker.obeyed = at


## Quem hospeda mexe em outra pessoa por aqui. O passo marcado ainda não chegou em
## nenhum computador, então todos aplicam no mesmo e a rede pode repeti-lo.
func order(what: Array) -> void:
	var tick: int = NetworkTime.tick + ORDER_DELAY
	for id: int in arena.guests():
		_obey_at.rpc_id(id, tick, what)
	_obey_at(tick, what)


@rpc("authority", "call_remote", "reliable")
func _obey_at(tick: int, what: Array) -> void:
	for old: int in _orders.keys():
		if old < tick - NetworkRollback.history_limit:
			_orders.erase(old)
	if not _orders.has(tick):
		_orders[tick] = []
	_orders[tick].append(what)


## Fora de `simulate` porque a rede repete passos e cada toque vale uma vez.
func note_act() -> void:
	if walker.acted and not arena.stage.acts.has(walker.id):
		arena.stage.acts.append(walker.id)
	if walker.pushed and not arena.stage.pushes.has(walker.id):
		arena.stage.pushes.append(walker.id)


func simulate(delta: float) -> void:
	walker.move = input.move
	walker.jump = input.jump
	walker.act = input.act
	walker.skill = input.skill
	walker.push = input.push
	arena.stage.step_walker(walker, delta)


## Guarda onde desenhar depois de cada volta do relógio. Quem voltou de uma queda
## aparece no lugar novo, sem deslizar até lá.
func note_place(seconds: float) -> void:
	_is_out = walker.is_out()
	if walker.returns != _returns:
		snap()
		return
	_before = _now
	var stage: Stage = arena.stage
	var along: float = maxf(stage.balance.walk_speed, walker.drift.length())
	if walker.on != Body.AIR and stage.pieces[walker.on].data.kind == SolidData.Kind.SEESAW:
		along += absf(stage.balance.slide_at(stage.pieces[walker.on].value))
	var speed: Vector2 = Vector2(along, maxf(9.0, absf(walker.rise)))
	_now = Arena.ease_to(_now, stage.world_of(walker), speed * seconds)


func snap() -> void:
	_returns = walker.returns
	_now = arena.stage.world_of(walker)
	_before = _now


func show_at(fraction: float) -> void:
	position = _before.lerp(_now, fraction)
	visible = not _is_out
	rotation.y = -walker.facing.angle()
	_label.text = str(arena.stage.weight_of(walker))
	var ground: float = arena.stage.floor_below(position)
	_shadow.visible = ground > -INF
	if _shadow.visible:
		_shadow.global_position = Vector3(position.x, ground + 0.02, position.z)
	var landing: Vector3 = Vector3.INF
	if walker.on == Body.AIR:
		landing = arena.stage.landing_of(walker)
	_mark.visible = landing.is_finite()
	if _mark.visible:
		_mark.global_position = landing + Vector3.UP * 0.03


## Blocos do protótipo, sem arte.
func _add_body() -> void:
	var body: CapsuleMesh = CapsuleMesh.new()
	body.radius = Stage.RADIUS
	body.height = Stage.HEIGHT
	_add_mesh(body, COLORS[walker.who]).position.y = Stage.HEIGHT / 2.0
	var nose: BoxMesh = BoxMesh.new()
	nose.size = Vector3(0.25, 0.15, 0.3)
	_add_mesh(nose, Color.BLACK).position = Vector3(Stage.RADIUS, 1.1, 0)
	var band: CylinderMesh = CylinderMesh.new()
	band.top_radius = Stage.RADIUS
	band.bottom_radius = Stage.RADIUS * 0.7
	band.height = 0.25
	band.radial_segments = 5
	crown = _add_mesh(band, Color.WHITE)
	crown.position.y = Stage.HEIGHT + 0.1
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = Stage.RADIUS
	disc.bottom_radius = Stage.RADIUS
	disc.height = 0.02
	_shadow = _add_mesh(disc, Color(0.12, 0.12, 0.12))
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = Stage.RADIUS
	ring.outer_radius = Stage.RADIUS + 0.12
	_mark = _add_mesh(ring, Color.WHITE)
	_label = weight_label(Stage.HEIGHT + 0.4, 0)
	add_child(_label)


static func weight_label(height: float, weight: int) -> Label3D:
	var label: Label3D = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 96
	label.outline_size = 24
	label.position.y = height
	label.text = str(weight)
	return label


func _add_mesh(mesh: PrimitiveMesh, color: Color) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	node.mesh = mesh
	add_child(node)
	return node
