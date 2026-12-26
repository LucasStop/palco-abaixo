class_name JumpMeter
extends RefCounted

## Procura salto visível: quanto cada corpo desenhado andou além do que as regras
## permitem, no plano e na altura (ADR 0002: até 0,5 m). Chame `sample` uma vez por
## quadro, depois do desenho.
##
## A interpolação espalha o salto de um passo de rede por vários quadros, então a
## conta é feita numa janela de `WINDOW`, não de um quadro ao outro.

const TOLERANCE: float = 0.5
## Cabe um passo de rede inteiro (33 ms).
const WINDOW: float = 0.05
## Quem é agarrado sobe para os braços de quem agarra, de propósito.
const GRAB_GRACE: float = 0.25
## Por quanto tempo vale a velocidade de um arremesso que acabou de pousar: o
## desenho anda um passo atrás do estado.
const LIMIT_MEMORY: float = 0.1
## O pulo sai a 8 m/s.
const RISE: float = 9.0

## Falso mede o estado da rede antes da suavização, só para relatar.
var drawn: bool = true
## Maior excesso visto, em metros.
var worst: float = 0.0
var jumps: Array[String] = []

var _seen: Dictionary[String, Dictionary] = {}


func sample(arena: Arena, delta: float) -> void:
	var stage: Stage = arena.stage
	var throw_speed: float = 12.0
	for player: Player in arena.players:
		var walker: Walker = player.walker
		var key: String = "pessoa %s" % player.name
		if not player.visible if drawn else walker.is_out():
			_seen.erase(key)
			continue
		var along: float = stage.balance.walk_speed
		if walker.on != Body.AIR and stage.pieces[walker.on].data.kind == SolidData.Kind.SEESAW:
			along += absf(stage.balance.slide_at(stage.pieces[walker.on].value))
		elif walker.on != Body.AIR and stage.pieces[walker.on].data.kind == SolidData.Kind.SPIT:
			along += absf(stage.pieces[walker.on].value)
		var limit: Vector2 = Vector2(maxf(along, walker.drift.length()), RISE)
		limit.y = maxf(limit.y, absf(walker.rise) + 1.0)
		track(
			key,
			player.position if drawn else stage.world_of(walker),
			[walker.held_by, walker.returns],
			delta,
			limit
		)
	for index: int in stage.props.size():
		var prop: Prop = stage.props[index]
		var key: String = "objeto %d" % index
		if not arena.is_thing_shown(index) if drawn else prop.is_out():
			_seen.erase(key)
			continue
		# Quem não hospeda não recebe a velocidade do objeto, só o lugar.
		var is_flying: bool = prop.on == Body.AIR and prop.held_by == 0
		var limit: Vector2 = Vector2(throw_speed if is_flying else 5.0, 16.0 if is_flying else RISE)
		var at: Vector3 = arena.shown_thing(index) if drawn else stage.world_of(prop)
		track(key, at, [prop.held_by, 0], delta, limit)


## `owner` é quem carrega e a contagem de voltas; `limit`, o máximo por segundo no
## plano e na altura.
func track(key: String, pos: Vector3, owner: Array, delta: float, limit: Vector2) -> void:
	var last: Dictionary = _seen.get(key, {})
	var was: Array = last.get("owner", owner)
	var grace: float = maxf(0.0, last.get("grace", 0.0) - delta)
	if was[1] != owner[1] or (was[0] != owner[0] and owner[0] != 0):
		grace = GRAB_GRACE
	var limits: Array = last.get("limits", [])
	limits.append([limit, 0.0])
	var most: Vector2 = Vector2.ZERO
	for entry: Array in limits:
		most = most.max(entry[0])
		entry[1] += delta
	# Cada ponto: posição, idade e quanto dava para andar desde então.
	var trail: Array = last.get("trail", []) if grace == 0.0 else []
	var excess: float = -INF
	for point: Array in trail:
		point[1] += delta
		point[2] += most * delta
		var moved: Vector3 = pos - point[0]
		excess = maxf(excess, Vector2(moved.x, moved.z).length() - point[2].x)
		excess = maxf(excess, absf(moved.y) - point[2].y)
	worst = maxf(worst, excess)
	if excess > TOLERANCE:
		jumps.append("%s %.2f m além, em %s" % [key, excess, pos])
		trail.clear()
	trail = trail.filter(func(point: Array) -> bool: return point[1] < WINDOW - 0.001)
	trail.append([pos, 0.0, Vector2.ZERO])
	limits = limits.filter(func(entry: Array) -> bool: return entry[1] < LIMIT_MEMORY)
	_seen[key] = {"owner": owner, "grace": grace, "trail": trail, "limits": limits}
