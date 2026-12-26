class_name Stage
extends RefCounted

## A fase em jogo: peças, pessoas e regras, sem cena nem rede. `step_walker` pode
## ser repetido pela rede; `step_world` roda uma vez por passo e só em quem hospeda.

## Ordens de quem hospeda a uma pessoa: [HOLD, quem carrega], [LAUNCH, quem
## carregava, velocidade], [BURDEN, peso carregado], [FLAG, bandeira do grupo] e
## [PUSH, velocidade no plano].
enum Order { HOLD, LAUNCH, BURDEN, FLAG, PUSH }
enum Result { NONE, WON, LOST }

## Metade da largura do corpo, e quanto dela ainda apoia na beirada.
const RADIUS: float = 0.3
const FOOTING: float = 0.2
const HEIGHT: float = 1.5
## Altura de quem é carregado, acima do pé de quem carrega.
const CARRY: float = 1.5
## Passos que `landing_of` olha à frente, a 30 por segundo.
const LOOK_AHEAD: int = 90

var balance: Balance
var level: LevelData
var difficulty: Balance.Difficulty
var pieces: Array[Piece] = []
var walkers: Array[Walker] = []
var props: Array[Prop] = []
## Quedas que a equipe ainda pode ter. Só quem hospeda conta.
var lives: int = 0
var result: Result = Result.NONE
## Quem apertou agarrar desde o último passo. Só vale em quem hospeda.
var acts: Array[int] = []
## O mesmo para empurrar.
var pushes: Array[int] = []
## Quem pegou cada pedaço da fase, ou 0.
var taken: PackedInt32Array = []
## Como uma ordem chega a uma pessoa. Sozinho ela vale na hora; na rede, `Arena`
## marca um passo adiante para todos aplicarem no mesmo.
var send_order: Callable = obey
## Passos que uma ordem leva para valer. Até lá, quem está nela não agarra, não
## arremessa e não é agarrado.
var order_wait: int = 0

## A churrasqueira, ou nulo nas fases sem chefe.
var boss: Boss

## Outro lado do elevador ou trava da passagem, por índice; nulo nas outras peças.
var _links: Array[Piece] = []
## Passos que faltam para cada pessoa ficar livre da última ordem.
var _busy: Dictionary[int, int] = {}
## Segundos até cada pessoa poder empurrar de novo, e até poder ser empurrada.
var _tired: Dictionary[int, float] = {}
var _safe: Dictionary[int, float] = {}
## Quem já teve a queda de agora descontada.
var _fallen: Array[int] = []
var _flag: int = -1
## Peso carregado que cada pessoa já foi avisada que tem.
var _burdens: Dictionary[int, int] = {}


func _init(
	in_level: LevelData,
	in_balance: Balance,
	in_difficulty: Balance.Difficulty = Balance.Difficulty.MEDIUM
) -> void:
	level = in_level
	balance = in_balance
	difficulty = in_difficulty
	taken.resize(level.shards.size())
	for data: SolidData in level.solids:
		if data.since <= difficulty:
			pieces.append(Piece.new(data))
	for piece: Piece in pieces:
		_links.append(piece_named(piece.data.link) if piece.data.link != &"" else null)
	if level.has_boss():
		boss = Boss.new(pieces, balance, difficulty)
	for thing: Vector4 in level.things:
		var prop: Prop = Prop.new(int(thing.w), Vector3(thing.x, thing.y, thing.z))
		props.append(prop)
		place(prop, prop.home)


func add_walker(walker: Walker) -> void:
	walker.order = walkers.size()
	walkers.append(walker)
	place(walker, spawn_of(walker.order))
	lives = balance.lives[difficulty] + balance.lives_per_extra * (walkers.size() - 1)


func piece_named(id: StringName) -> Piece:
	for piece: Piece in pieces:
		if piece.data.id == id:
			return piece
	return null


## Lado a lado em volta da bandeira, ou do ponto de partida se `flag` for -1.
func spawn_of(order: int, flag: int = -1) -> Vector3:
	var base: Vector3 = level.start if flag == -1 else level.flags[flag]
	return base + Vector3(0, 0, [0.0, 1.0, -1.0, 2.0][order % 4])


func walker_with(id: int) -> Walker:
	for walker: Walker in walkers:
		if walker.id == id:
			return walker
	return null


## O que a pessoa carrega, ou nulo. Poder não ocupa as mãos.
func load_of(id: int) -> Body:
	for body: Body in all_bodies():
		if body.held_by == id and not _is_power(body):
			return body
	return null


func power_of(id: int) -> Prop:
	for prop: Prop in props:
		if prop.held_by == id and prop.is_power():
			return prop
	return null


## Peso do que a pessoa carrega.
func carried_by(id: int) -> int:
	var body: Body = load_of(id)
	return 0 if body == null else weight_alone(body)


func weight_alone(body: Body) -> int:
	if body is Prop:
		return balance.thing_weight[(body as Prop).kind]
	var own: int = balance.who_weight[(body as Walker).who]
	var power: Prop = power_of((body as Walker).id)
	if power == null:
		return own
	var is_light: bool = power.kind == Balance.Thing.BALLOON
	return balance.balloon_weight if is_light else own + balance.corn_weight


## Peso que a pessoa põe no chão, com o que carrega e a pancada.
func weight_of(walker: Walker) -> int:
	var slam: int = balance.slam_weight if walker.slam_for > 0.0 else 0
	return weight_alone(walker) + carried_by(walker.id) + slam


func world_of(body: Body) -> Vector3:
	var base: Body = body
	var lift: float = 0.0
	# Com limite: um erro que fechasse um ciclo de carregadores travaria a partida.
	for _hop: int in walkers.size():
		var carrier: Walker = walker_with(base.held_by) if base.held_by != 0 else null
		if carrier == null:
			break
		base = carrier
		lift += CARRY
	var at: Vector3 = base.pos if base.on == Body.AIR else pieces[base.on].frame() * base.pos
	return at + Vector3.UP * lift


## Peso em cima de uma peça. Só quem hospeda guarda a conta na peça.
func load_on(index: int) -> int:
	var total: int = 0
	for walker: Walker in walkers:
		total += weight_of(walker) if walker.on == index else 0
	for prop: Prop in props:
		total += weight_alone(prop) if prop.on == index else 0
	return total


## Com chefe não há chegada: a fase acaba quando ele cai.
func is_home(walker: Walker) -> bool:
	if boss != null:
		return false
	return walker.on != Body.AIR and world_of(walker).distance_to(level.goal) <= level.goal_radius


func step(delta: float) -> void:
	for walker: Walker in walkers:
		step_walker(walker, delta)
	step_world(delta)


func step_walker(walker: Walker, delta: float) -> void:
	walker.step(delta, self)


func step_world(delta: float) -> void:
	for id: int in _busy.keys():
		_busy[id] -= 1
		if _busy[id] <= 0:
			_busy.erase(id)
	_drop_lost()
	for id: int in acts:
		_act(walker_with(id))
	acts.clear()
	_step_pushes(delta)
	for prop: Prop in props:
		_step_prop(prop, delta)
	_tell_burdens()
	_step_pieces(delta)
	_step_boss(delta)
	_raise_flag()
	_take_shards()
	_count_falls()
	var is_won: bool = boss.is_down() if boss != null else walkers.all(is_home)
	if result == Result.NONE and not walkers.is_empty() and is_won:
		result = Result.WON


## O que estava solto na borda cai na brasa quando a grelha vira, para um objeto
## esquecido não fazer a virada seguinte sozinho.
func _step_boss(delta: float) -> void:
	if boss == null:
		return
	var rim: int = pieces.find(boss.asked())
	if boss.step(delta):
		for prop: Prop in props:
			if prop.on == rim:
				prop.on = Body.AIR
				prop.out_for = delta


## A bandeira vale para o grupo assim que uma pessoa encosta, e nunca volta atrás.
func _raise_flag() -> void:
	for index: int in level.flags.size():
		var spot: Vector3 = level.flags[index]
		var is_reached: bool = walkers.any(
			func(walker: Walker) -> bool:
				var off: Vector3 = world_of(walker) - spot
				var is_near: bool = Vector2(off.x, off.z).length() <= balance.flag_reach
				return walker.on != Body.AIR and absf(off.y) < HEIGHT and is_near
		)
		if not is_reached or index <= _flag:
			continue
		_flag = index
		for walker: Walker in walkers:
			send_order.call(walker, [Order.FLAG, index])


## Fica com quem estiver mais perto.
func _take_shards() -> void:
	for index: int in taken.size():
		if taken[index] != 0:
			continue
		var distance: float = balance.shard_reach
		for walker: Walker in walkers:
			var away: float = world_of(walker).distance_to(level.shards[index])
			if not walker.is_out() and away <= distance:
				taken[index] = walker.id
				distance = away


## Índices dos pedaços que o grupo pegou.
func found_shards() -> PackedInt32Array:
	var found: PackedInt32Array = []
	for index: int in taken.size():
		if taken[index] != 0:
			found.append(index)
	return found


## Quem pegou mais pedaços, com todos os empatados. Sozinho não há disputa.
func crowned() -> PackedInt32Array:
	var best: PackedInt32Array = []
	var most: int = 1
	for walker: Walker in walkers:
		var count: int = taken.count(walker.id)
		if count > most:
			best.clear()
			most = count
		if count == most:
			best.append(walker.id)
	return best if walkers.size() > 1 else PackedInt32Array()


func _step_pushes(delta: float) -> void:
	for timers: Dictionary[int, float] in [_tired, _safe]:
		for id: int in timers.keys():
			timers[id] -= delta
			if timers[id] <= 0.001:
				timers.erase(id)
	for walker: Walker in walkers:
		if walker.is_out():
			_safe[walker.id] = balance.push_grace
	for id: int in pushes:
		var walker: Walker = walker_with(id)
		if walker == null or walker.is_out() or walker.held_by != 0 or _tired.has(id):
			continue
		var target: Walker = _in_front_of(walker)
		if target != null:
			_tired[id] = balance.push_every
			var velocity: Vector2 = walker.facing * balance.push_distance / balance.push_seconds
			send_order.call(target, [Order.PUSH, velocity])
	pushes.clear()


## A pessoa mais perto que dá para empurrar, até 60 graus para cada lado.
func _in_front_of(walker: Walker) -> Walker:
	var best: Walker = null
	var distance: float = balance.push_reach
	for other: Walker in walkers:
		if other == walker or other.held_by != 0 or other.is_out() or _safe.has(other.id):
			continue
		var off: Vector3 = world_of(other) - world_of(walker)
		var flat: Vector2 = Vector2(off.x, off.z)
		var is_ahead: bool = flat.dot(walker.facing) >= flat.length() * 0.5
		if is_ahead and absf(off.y) < HEIGHT and flat.length() <= distance:
			best = other
			distance = flat.length()
	return best


func _count_falls() -> void:
	for walker: Walker in walkers:
		if not walker.is_out():
			_fallen.erase(walker.id)
		elif not _fallen.has(walker.id):
			_fallen.append(walker.id)
			if result == Result.NONE:
				lives -= 1
				if lives <= 0:
					result = Result.LOST


func _step_pieces(delta: float) -> void:
	for piece: Piece in pieces:
		piece.clear_load()
	for walker: Walker in walkers:
		if walker.on != Body.AIR:
			pieces[walker.on].add_load(weight_of(walker), walker.pos)
	for prop: Prop in props:
		if prop.on != Body.AIR:
			pieces[prop.on].add_load(weight_alone(prop), prop.pos)
	for walker: Walker in walkers:
		if walker.on != Body.AIR and walker.slam_for > 0.0:
			pieces[walker.on].snap(balance)
	for index: int in pieces.size():
		pieces[index].step(delta, _links[index], balance.seesaw_stiffness[difficulty], balance)


## Põe o corpo parado num lugar do mundo, já apoiado se houver chão.
func place(body: Body, at: Vector3) -> void:
	body.pos = at
	body.on = Body.AIR
	body.rise = 0.0
	body.drift = Vector2.ZERO
	body.out_for = 0.0
	body.held_by = 0
	_stand(body, at)


## Aplica uma ordem de quem hospeda. A situação pode ter mudado desde que ela saiu,
## então a que não cabe mais é ignorada.
func obey(walker: Walker, order: Array) -> void:
	match order[0]:
		Order.HOLD:
			var carrier: Walker = walker_with(order[1])
			var is_free: bool = walker.held_by == 0 and not walker.is_out()
			# Quem ia carregar pode ter caído da fase enquanto a ordem viajava.
			if carrier == null or carrier == walker or carrier.is_out():
				return
			if is_free and carrier.held_by == 0:
				walker.held_by = carrier.id
				walker.on = Body.AIR
				walker.drift = Vector2.ZERO
		Order.LAUNCH:
			if walker.held_by == order[1] and not walker.is_out():
				launch(walker, order[2].y, Vector2(order[2].x, order[2].z))
		Order.BURDEN:
			walker.burden = order[1]
		Order.FLAG:
			walker.flag = maxi(walker.flag, order[1])
		Order.PUSH:
			if walker.held_by == 0 and not walker.is_out():
				walker.shove = order[1]
				walker.shove_for = balance.push_seconds


## Solta no ar com uma velocidade, de onde o corpo estiver.
func launch(body: Body, rise: float, drift: Vector2) -> void:
	lift_off(body, rise)
	body.held_by = 0
	body.drift = drift


## Quem carrega larga tudo ao cair da fase, ao ser agarrado ou ao sair do jogo.
func _drop_lost() -> void:
	for body: Body in all_bodies():
		if body.held_by == 0 or _is_power(body):
			continue
		var carrier: Walker = walker_with(body.held_by)
		if _busy.has((body as Walker).id if body is Walker else 0):
			continue
		if carrier == null or carrier.is_out() or carrier.held_by != 0:
			_release(body, Vector3.ZERO)


## Um toque agarra o que estiver mais perto; o seguinte arremessa. Sem nada à mão
## nem por perto, arremessa o poder.
func _act(walker: Walker) -> void:
	if walker == null or walker.is_out() or walker.held_by != 0 or _busy.has(walker.id):
		return
	var held: Body = load_of(walker.id)
	if held == null:
		var found: Body = _nearest_to(walker)
		if found is Prop:
			found.held_by = walker.id
			found.on = Body.AIR
		elif found is Walker:
			_send(found as Walker, [Order.HOLD, walker.id], walker.id)
		var power: Prop = power_of(walker.id)
		if found != null or power == null:
			return
		power.thrown_by = walker.id
		held = power
	var rise: float = balance.rise_for(balance.throw_height)
	# Tempo da mão até o chão de quem arremessa: assim cai na distância da tabela.
	var fall: float = sqrt(2.0 * balance.gravity * (balance.throw_height + CARRY))
	var seconds: float = (rise + fall) / balance.gravity
	var drift: Vector2 = walker.facing * balance.throw_distance[walker.who] / seconds
	_release(held, Vector3(drift.x, rise, drift.y))


func _release(body: Body, velocity: Vector3) -> void:
	if body is Walker:
		_send(body as Walker, [Order.LAUNCH, body.held_by, velocity], body.held_by)
	else:
		launch(body, velocity.y, Vector2(velocity.x, velocity.z))


func _send(walker: Walker, order: Array, carrier: int) -> void:
	if order_wait > 0:
		_busy[walker.id] = order_wait
		_busy[carrier] = order_wait
	send_order.call(walker, order)


func _tell_burdens() -> void:
	for walker: Walker in walkers:
		var weight: int = carried_by(walker.id)
		if _burdens.get(walker.id, 0) != weight:
			_burdens[walker.id] = weight
			send_order.call(walker, [Order.BURDEN, weight])


func _nearest_to(walker: Walker) -> Body:
	var from: Vector3 = world_of(walker)
	var best: Body = null
	var distance: float = balance.grab_reach
	for body: Body in all_bodies():
		if body == walker or _is_power(body) or body.held_by != 0 or body.is_out():
			continue
		if body is Walker and _busy.has((body as Walker).id):
			continue
		var away: float = world_of(body).distance_to(from)
		if away <= distance:
			best = body
			distance = away
	return best


func all_bodies() -> Array[Body]:
	var bodies: Array[Body] = []
	bodies.append_array(props)
	bodies.append_array(walkers)
	return bodies


func _is_power(body: Body) -> bool:
	return body is Prop and (body as Prop).is_power()


## Poder gasto, ou de quem caiu ou saiu, some e volta ao lugar como um objeto caído.
func _step_power(power: Prop, delta: float) -> void:
	if power.is_out():
		power.left = 0.0
		power.thrown_by = 0
		return
	if power.on != Body.AIR:
		power.thrown_by = 0
	var owner: Walker = walker_with(power.held_by)
	var is_lost: bool = power.held_by != 0 and (owner == null or owner.is_out())
	if power.left > 0.0:
		power.left -= delta
		is_lost = is_lost or power.left <= 0.0
	if is_lost:
		power.held_by = 0
		power.left = 0.0
		power.out_for = delta
	elif power.held_by == 0:
		_catch(power)


## Veste a pessoa mais perto que ainda não tem um. Em voo, passa por cima de quem o
## arremessou e serve a qualquer altura até a que o arremesso alcança.
func _catch(power: Prop) -> void:
	var best: Walker = null
	var distance: float = balance.power_reach
	for walker: Walker in walkers:
		if walker.is_out() or walker.id == power.thrown_by or power_of(walker.id) != null:
			continue
		var off: Vector3 = world_of(power) - world_of(walker)
		var away: float = Vector2(off.x, off.z).length()
		if away <= distance and off.y > -1.0 and off.y <= CARRY + balance.throw_height:
			best = walker
			distance = away
	if best != null:
		power.held_by = best.id
		power.on = Body.AIR
		power.drift = Vector2.ZERO
		if power.left == 0.0:
			power.left = balance.power_seconds


func _step_prop(prop: Prop, delta: float) -> void:
	if prop.is_power():
		_step_power(prop, delta)
	if prop.held_by != 0:
		# Se quem carrega sair do jogo, o objeto cai daqui.
		prop.pos = world_of(prop)
		return
	if prop.is_out():
		prop.out_for += delta
		if prop.out_for >= balance.thing_back_after:
			place(prop, prop.home)
		return
	var was_thrown: bool = prop.on == Body.AIR and not prop.drift.is_zero_approx()
	move_body(prop, prop.drift, delta)
	# Só objeto arremessado quebra tábua: o que alguém deixou cair pousa nela.
	if was_thrown and prop.on != Body.AIR and not prop.is_power():
		pieces[prop.on].snap(balance)


func lift_off(body: Body, rise: float) -> void:
	body.pos = world_of(body)
	body.on = Body.AIR
	body.rise = rise


func move_body(body: Body, velocity: Vector2, delta: float) -> void:
	if body.on != Body.AIR:
		_walk(body, velocity, delta)
	else:
		_fly(body, velocity, delta)
	if world_of(body).y < level.fall_line:
		body.out_for = maxf(delta, body.out_for)


func _walk(body: Body, velocity: Vector2, delta: float) -> void:
	var piece: Piece = pieces[body.on]
	var along: Vector3 = Vector3(velocity.x, 0, velocity.y)
	if piece.data.kind == SolidData.Kind.SEESAW:
		along.x += balance.slide_at(piece.value)
	elif piece.data.kind == SolidData.Kind.SPIT:
		along.x += piece.value
	var from: Vector3 = world_of(body)
	body.pos += along * delta
	var to: Vector3 = _out_of_walls(world_of(body), from)
	if not _stand(body, to):
		body.pos = to
		body.on = Body.AIR
		body.rise = 0.0


## Apoia na peça mais alta que está à altura do pé, se houver.
func _stand(body: Body, at: Vector3) -> bool:
	var best: int = Body.AIR
	var height: float = -INF
	for index: int in pieces.size():
		var surface: float = pieces[index].surface_at(at, FOOTING)
		if absf(surface - at.y) <= balance.step_up and surface > height:
			best = index
			height = surface
	if best == Body.AIR:
		return false
	body.on = best
	body.pos = pieces[best].rest_of(at)
	return true


func _fly(body: Body, velocity: Vector2, delta: float) -> void:
	var from: Vector3 = body.pos
	var to: Vector3 = from + Vector3(velocity.x, 0, velocity.y) * delta
	to.y += body.rise * delta - 0.5 * balance.gravity * delta * delta
	body.rise -= balance.gravity * delta
	# Pouso antes da parede: numa queda rápida o pé passa do topo num passo só, e a
	# parede jogaria para fora quem já tinha chegado.
	body.pos = to
	if to.y < from.y and _land(body, from):
		return
	var free: Vector3 = _out_of_walls(to, from)
	if not is_equal_approx(free.x, to.x):
		body.drift.x = 0.0
	if not is_equal_approx(free.z, to.z):
		body.drift.y = 0.0
	body.pos = free
	if to.y < from.y:
		_land(body, from)


func _land(body: Body, from: Vector3) -> bool:
	var best: int = Body.AIR
	var height: float = -INF
	for index: int in pieces.size():
		var surface: float = pieces[index].surface_at(body.pos, FOOTING)
		var crossed: bool = from.y >= surface - balance.step_up and body.pos.y <= surface
		if crossed and surface > height:
			best = index
			height = surface
	if best == Body.AIR:
		return false
	# O ponto em que o pé cruzou o chão, e não o fim do passo: um arremesso anda
	# quase 40 cm por passo.
	var touch: Vector3 = from.lerp(
		body.pos, clampf((from.y - height) / (from.y - body.pos.y), 0.0, 1.0)
	)
	if pieces[best].surface_at(touch, FOOTING) == -INF:
		touch = body.pos
	body.on = best
	body.pos = pieces[best].rest_of(touch)
	body.rise = 0.0
	body.drift = Vector2.ZERO
	return true


## Empurra para fora de quem está no caminho, pelo lado mais perto. Volta pelo
## lado de onde veio quando ele ainda estava livre, para não atravessar parede fina.
func _out_of_walls(at: Vector3, from: Vector3) -> Vector3:
	for piece: Piece in pieces:
		if not piece.is_wall():
			continue
		var box: SolidData = piece.data
		var top: float = box.top.y + piece.frame().origin.y
		if at.y >= top - balance.step_up or at.y + HEIGHT <= top - box.size.y:
			continue
		var reach_x: float = box.size.x / 2.0 + RADIUS
		var reach_z: float = box.size.z / 2.0 + RADIUS
		var off: Vector2 = Vector2(at.x - box.top.x, at.z - box.top.z)
		if absf(off.x) >= reach_x or absf(off.y) >= reach_z:
			continue
		var before: Vector2 = Vector2(from.x - box.top.x, from.z - box.top.z)
		var by_x: bool = reach_x - absf(off.x) < reach_z - absf(off.y)
		if absf(before.x) >= reach_x - 0.001:
			by_x = true
		elif absf(before.y) >= reach_z - 0.001:
			by_x = false
		if by_x:
			at.x = box.top.x + reach_x * (signf(before.x) if before.x != 0.0 else 1.0)
		else:
			at.z = box.top.z + reach_z * (signf(before.y) if before.y != 0.0 else 1.0)
	return at


## Onde a pessoa vai pousar se mantiver os comandos, ou `Vector3.INF` se vai cair
## da fase. Repete a conta do próprio movimento, então não pode discordar dele.
func landing_of(walker: Walker) -> Vector3:
	var ghost: Walker = Walker.new(walker.id, walker.who)
	ghost.unpack(walker.pack())
	ghost.move = walker.move
	ghost.jump = walker.jump
	ghost.skill = walker.skill
	ghost.push = walker.push
	for _tick: int in LOOK_AHEAD:
		if ghost.on != Body.AIR:
			return world_of(ghost)
		if ghost.is_out():
			break
		step_walker(ghost, 1.0 / 30.0)
	return Vector3.INF


## Chão logo abaixo de um ponto, para a sombra, ou `-INF` sobre o vazio.
func floor_below(at: Vector3) -> float:
	var height: float = -INF
	for piece: Piece in pieces:
		var surface: float = piece.surface_at(at, FOOTING)
		if surface <= at.y + balance.step_up:
			height = maxf(height, surface)
	return height
