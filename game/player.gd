class_name Player
extends Node3D

## Uma pessoa na cena: junta as regras de `Walker`, os comandos e o netfox. O
## estado só muda em `simulate`; o resto é desenho.

## O que a pessoa acabou de fazer, uma vez em cada computador: nome do som.
signal did(what: StringName)

## Quem está no colo aparece um pouco acima, para não atravessar o chapéu.
const OVERHEAD: float = 0.45
## Altura da coroa sobre cada cabeça, na ordem de `Balance.Who`: cada chapéu é um.
const CROWN_ABOVE: Array[float] = [0.42, 0.45, 0.3, 0.38]
## Metros entre um som de passo e o outro.
const STRIDE: float = 1.3
## Descida mais rápida que esta termina em joelho dobrado.
const HARD_LANDING: float = -5.0

## Passos de folga de uma ordem: 130 ms, mais que o atraso de ida do teste de rede.
const ORDER_DELAY: int = 4

var walker: Walker
var input: PlayerInput = PlayerInput.new()
var arena: Arena
## De brincadeira: quem pegou mais pedaços na fase anterior.
var crown: Node3D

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
var _figure: Figure
## Como a pessoa estava no passo anterior, para notar o que mudou.
var _was: Dictionary[StringName, Variant] = {}
var _walked: float = 0.0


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
	if walker.is_out() and not _is_out:
		did.emit(&"fall")
	_is_out = walker.is_out()
	if walker.returns != _returns:
		snap()
		_was = {}
		return
	_animate(seconds)
	_before = _now
	var stage: Stage = arena.stage
	var along: float = maxf(stage.balance.walk_speed, walker.drift.length())
	if walker.on != Body.AIR and stage.pieces[walker.on].data.kind == SolidData.Kind.SEESAW:
		along += absf(stage.balance.slide_at(stage.pieces[walker.on].value))
	var speed: Vector2 = Vector2(along, maxf(9.0, absf(walker.rise)))
	_now = Arena.ease_to(_now, stage.world_of(walker), speed * seconds)


## Anima pelo estado que chegou, e não pelos comandos: serve igual para quem é daqui
## e para quem outro computador simula. Fora de `simulate`, que a rede repete.
func _animate(seconds: float) -> void:
	var now: Dictionary[StringName, Variant] = {
		&"loaded": arena.stage.load_of(walker.id) != null,
		&"slam": walker.slam_for,
		&"leapt": walker.has_leapt(),
		&"pushing": walker.is_pushing(),
		&"rise": walker.rise,
		&"on": walker.on,
		&"pos": walker.pos,
	}
	if not _was.is_empty():
		_gesture(now)
		_tell(now)
		var step: float = 0.0
		if now[&"on"] == _was[&"on"]:
			step = Vector2(now[&"pos"].x - _was[&"pos"].x, now[&"pos"].z - _was[&"pos"].z).length()
		var speed: float = step / maxf(seconds, 0.001)
		_walked += step
		if _walked >= STRIDE and walker.on != Body.AIR and not _is_out:
			_walked = 0.0
			did.emit(&"step")
		_figure.pose(_pose(now, speed), _pace(now, speed))
	_was = now


func _gesture(now: Dictionary[StringName, Variant]) -> void:
	if walker.held_by != 0:
		return
	if now[&"slam"] > _was[&"slam"]:
		_figure.gesture(&"slam", arena.stage.balance.slam_seconds)
		did.emit(&"slam")
	elif now[&"leapt"] and not _was[&"leapt"]:
		_figure.gesture(&"leap", 0.4)
		did.emit(&"double_jump")
	elif now[&"loaded"] != _was[&"loaded"]:
		_figure.gesture(&"pick" if now[&"loaded"] else &"throw", 0.35)
		did.emit(&"grab" if now[&"loaded"] else &"throw")
	elif now[&"pushing"] and not _was[&"pushing"]:
		_figure.gesture(&"push", 0.3)
		did.emit(&"push")
	elif now[&"on"] != Body.AIR and _was[&"on"] == Body.AIR and _was[&"rise"] < HARD_LANDING:
		_figure.gesture(&"crouch", 0.12)


func _tell(now: Dictionary[StringName, Variant]) -> void:
	if walker.held_by != 0 or walker.is_out():
		return
	if now[&"on"] == Body.AIR and _was[&"on"] != Body.AIR and now[&"rise"] > 0.0:
		did.emit(&"jump")
	elif now[&"on"] != Body.AIR and _was[&"on"] == Body.AIR and _was[&"rise"] < 0.0:
		did.emit(&"land")


func _pose(now: Dictionary[StringName, Variant], speed: float) -> StringName:
	if walker.held_by != 0:
		return &"held"
	if walker.on == Body.AIR:
		# Só planando a queda não acelera.
		if walker.rise < 0.0 and absf(walker.rise - _was[&"rise"]) < 0.01:
			return &"glide"
		return &"jump" if walker.rise > 0.0 and not now[&"loaded"] else &"fall"
	if walker.shove_for > 0.0 or _is_sliding():
		return &"slide"
	var idle: StringName = &"cheer" if arena.stage.result == Stage.Result.WON else &"idle"
	return &"carry" if now[&"loaded"] else (&"walk" if speed > 0.3 else idle)


func _is_sliding() -> bool:
	var piece: Piece = arena.stage.pieces[walker.on]
	var is_seesaw: bool = piece.data.kind == SolidData.Kind.SEESAW
	return is_seesaw and not is_zero_approx(arena.stage.balance.slide_at(piece.value))


## Passo no ritmo da velocidade; parado com peso nas mãos, a perna para.
func _pace(now: Dictionary[StringName, Variant], speed: float) -> float:
	if walker.on == Body.AIR or not (now[&"loaded"] or speed > 0.3):
		return 1.0
	return speed / arena.stage.balance.walk_speed


## A animação que está na tela.
func doing() -> StringName:
	return _figure.doing()


func snap() -> void:
	_returns = walker.returns
	_now = arena.stage.world_of(walker)
	_before = _now


func show_at(fraction: float) -> void:
	position = _before.lerp(_now, fraction)
	visible = not _is_out
	rotation.y = -walker.facing.angle()
	_figure.position.y = OVERHEAD if walker.held_by != 0 else 0.0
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


func _add_body() -> void:
	_figure = Figure.new(walker.who)
	add_child(_figure)
	crown = Models.still(preload("res://assets/models/coroa.glb"))
	crown.position.y = Stage.HEIGHT + CROWN_ABOVE[walker.who]
	add_child(crown)
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = Stage.RADIUS
	disc.bottom_radius = Stage.RADIUS
	disc.height = 0.02
	_shadow = _add_mesh(disc, Color("#2B1A2F"))
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = Stage.RADIUS
	ring.outer_radius = Stage.RADIUS + 0.12
	_mark = _add_mesh(ring, Color("#FFF3DC"))
	_label = weight_label(Stage.HEIGHT + 0.9, 0)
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
	node.material_override = Models.flat_paint(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.mesh = mesh
	add_child(node)
	return node
