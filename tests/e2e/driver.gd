extends Node

## Joga uma instância do `two_players.py`: a cena `driver.tscn` abre `main.gd` com
## um robô no lugar da pessoa, mede saltos e imprime em linhas `E2E` o que o script
## compara. Em cada travessia os dois se agarram e se arremessam, um arremessa um
## objeto, e depois todos vão à chegada.
## `--e2e-rounds=N` travessias. `--e2e-jump`, em quem hospeda, desloca um objeto 3 m
## para o lado e depois 3 m para cima, para provar que o medidor pega.
## `--e2e-idle` não joga nem mede: só diz quantas pessoas há, para provar quedas.

const SECONDS_PER_ROUND: float = 60.0
## Quando começa a vez de cada um no aquecimento, e quando começa a travessia.
const TURNS: Array[float] = [0.5, 4.5, 8.5]
## Quando cada um usa a habilidade: pulo segurado (a costureira plana) e pancada.
const SKILLS_AT: float = 12.5
## Quando quem hospeda empurra o convidado, rumo ao meio do chão.
const PUSH_AT: float = 15.0
const CROSSING_AT: float = 18.0

var _main: Main
var _arena: Arena
var _bot: Bot
var _meter: JumpMeter
## Mede o estado antes da suavização: quanto a rede corrigiu de verdade.
var _raw: JumpMeter
var _raw_worst: float = 0.0
var _rounds: int = 1
var _age: float = 0.0
var _round_age: float = 0.0
var _worst: float = 0.0
var _jumps: int = 0
var _alone_for: float = 0.0
var _done: bool = false
## Maior intervalo entre quadros, para saber se um salto veio de travada da máquina.
var _frame_usec: int = 0
var _last_usec: int = 0
var _holders: Dictionary[Body, int] = {}
## Vez já cumprida no aquecimento, e desde quando carrega algo nela.
var _turn_done: int = -1
var _carried_for: float = 0.0
## Resultado da travessia que acabou de sair de cena.
var _last: Stage.Result = Stage.Result.NONE
var _way: Vector2 = Vector2.RIGHT
var _tapped: bool = false
var _was_shoved: bool = false
var _jump_ticks: int = 0
var _idle: bool = false
var _crew: int = 0
var _code: String = ""


func _ready() -> void:
	# O pacote só abre esta cena; a sala pelos botões é outro robô.
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--role="):
			set_process(false)
			add_child((load("res://tests/e2e/room_driver.tscn") as PackedScene).instantiate())
			return
	# Um arquivo por instância, nunca o de quem joga.
	ProgressFile.path = OS.get_temp_dir().path_join("palco_e2e_%d.json" % OS.get_process_id())
	_main = load("res://game/main.tscn").instantiate()
	add_child(_main)
	# Depois de tudo: a medida é feita no que já foi desenhado.
	process_priority = 1000
	Engine.max_fps = 60
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--e2e-rounds="):
			_rounds = argument.get_slice("=", 1).to_int()
	if OS.get_cmdline_user_args().has("--e2e-jump"):
		NetworkTime.on_tick.connect(_inject_jump)
	_idle = OS.get_cmdline_user_args().has("--e2e-idle")
	if not _idle:
		NetworkTime.before_tick_loop.connect(_play)
	if _main.session == null:
		print("E2E FAIL sem sala: ", _main.notice)
		get_tree().quit(1)
		return
	_main.session.ended.connect(_on_ended)
	print("E2E up")


func _on_ended(reason: Session.Reason) -> void:
	print("E2E ended ", Session.Reason.keys()[reason])
	print("E2E notice ", _main.notice)
	# Quem sai por conta própria já está fechando pelo `Main.quit`.
	if not _done and reason != Session.Reason.LEFT:
		get_tree().quit(1)


func _inject_jump(_delta: float, _tick: int) -> void:
	if _arena == null:
		return
	_jump_ticks += 1
	if _jump_ticks == 30:
		_arena.stage.props[3].pos.x += 3.0
	elif _jump_ticks == 60:
		_arena.stage.props[3].pos.y += 3.0


func _process(delta: float) -> void:
	_age += delta
	if _main.room != null and _main.room.code != _code:
		_code = _main.room.code
		print("E2E code ", _code)
	if _main.session == null and not _done:
		print("E2E FAIL sem sala: ", _main.notice)
		get_tree().quit(1)
		return
	if _idle:
		if _main.arena != null and _main.arena.players.size() != _crew:
			_crew = _main.arena.players.size()
			print("E2E crew %d" % _crew)
		return
	if _done:
		# Quem hospeda sai por último: quem ficasse sem a sala falharia.
		_alone_for += delta if multiplayer.get_peers().is_empty() else 0.0
		if not multiplayer.is_server() or _alone_for > 1.0:
			_main.quit()
		return
	if _age > SECONDS_PER_ROUND * _rounds + 20.0:
		if _arena != null:
			for walker: Walker in _arena.stage.walkers:
				var facts: Array = [
					walker.id, _arena.stage.world_of(walker), walker.on, walker.held_by
				]
				print("E2E preso: pessoa %d em %s, peça %d, no colo de %d" % facts)
			for prop: Prop in _arena.stage.props:
				print(
					"E2E preso: objeto em %s, peça %d, com %d" % [prop.pos, prop.on, prop.held_by]
				)
		print("E2E FAIL tempo estourado na travessia %d" % _main.rounds)
		_age = -INF
		_main.quit(1)
		return
	if _main.arena == null:
		return
	if _main.arena != _arena:
		_enter()
	if not _done:
		_watch(delta)


func _enter() -> void:
	if _main.rounds > 1 and _last != Stage.Result.WON:
		print("E2E FAIL a travessia %d acabou sem chegada" % (_main.rounds - 1))
	elif _main.rounds > 1:
		print("E2E crossed %d" % (_main.rounds - 1))
	if _main.rounds > _rounds:
		_finish()
		return
	_arena = _main.arena
	_round_age = 0.0
	_last_usec = 0
	_turn_done = -1
	_carried_for = 0.0
	_holders.clear()
	_meter = JumpMeter.new()
	_raw = JumpMeter.new()
	_raw.drawn = false
	var me: Player = _arena.player_with(multiplayer.get_unique_id())
	NetworkTime.before_tick_loop.disconnect(me.input.gather)
	_bot = Bot.new(_arena.stage, me.walker)
	print("E2E round %d players=%d" % [_main.rounds, _arena.players.size()])


func _watch(delta: float) -> void:
	_round_age += delta
	_last = _arena.stage.result
	var now: int = Time.get_ticks_usec()
	# O `delta` da Godot corta as travadas longas, e o medidor acusaria como salto o
	# que se andou nelas.
	var elapsed: float = delta
	if _last_usec > 0:
		_frame_usec = maxi(_frame_usec, now - _last_usec)
		elapsed = (now - _last_usec) / 1e6
	_last_usec = now
	_meter.sample(_arena, elapsed)
	_worst = maxf(_worst, _meter.worst)
	_raw.sample(_arena, elapsed)
	_raw_worst = maxf(_raw_worst, _raw.worst)
	for jump: String in _meter.jumps:
		_jumps += 1
		print("E2E JUMP travessia %d aos %.2f s: %s" % [_main.rounds, _round_age, jump])
	_meter.jumps.clear()
	for body: Body in _arena.stage.all_bodies():
		var before: int = _holders.get(body, 0)
		if body.held_by != before:
			var kind: String = "colega" if body is Walker else "objeto"
			print("E2E %s %s" % ["agarrou" if body.held_by != 0 else "soltou", kind])
		_holders[body] = body.held_by

	var is_shoved: bool = _arena.stage.walkers.any(
		func(walker: Walker) -> bool: return walker.shove_for > 0.0
	)
	if is_shoved and not _was_shoved:
		print("E2E empurrou")
	_was_shoved = is_shoved


func _play() -> void:
	if _arena == null or _arena != _main.arena or _done:
		return
	var me: Player = _arena.player_with(multiplayer.get_unique_id())
	_bot.move = Vector2.ZERO
	_bot.jump = false
	_bot.act = false
	_bot.skill = false
	_bot.push = false
	if _round_age >= CROSSING_AT:
		_bot.think()
	else:
		_warm_up(me.walker)
	me.input.move = _bot.move
	me.input.jump = _bot.jump
	me.input.act = _bot.act
	me.input.skill = _bot.skill
	me.input.push = _bot.push


## Primeiro quem hospeda arremessa o convidado, depois o contrário, e por fim quem
## hospeda arremessa a caixa.
func _warm_up(me: Walker) -> void:
	if _round_age >= PUSH_AT:
		if multiplayer.is_server():
			_go_push(me)
		return
	if _round_age >= SKILLS_AT:
		_bot.jump = _round_age < SKILLS_AT + 1.2
		_bot.skill = not _bot.jump
		return
	var turn: int = -1
	for index: int in TURNS.size():
		if _round_age >= TURNS[index]:
			turn = index
	var order: int = _arena.stage.walkers.find(me)
	if turn == -1 or turn % 2 != order or _turn_done == turn or me.held_by != 0:
		return
	var at: Vector3 = _arena.stage.world_of(me)
	var target: Body = _arena.stage.walkers[1 - order] if turn < 2 else _arena.stage.props[2]
	if _arena.stage.load_of(me.id) != null:
		# Anda carregando, para o arremesso sair em movimento, rumo ao lado com chão.
		if _carried_for == 0.0:
			_way = Vector2.RIGHT if at.x < 0.0 else Vector2.LEFT
		_carried_for += NetworkTime.ticktime
		_bot.move = _way
		if _carried_for > 0.8:
			_bot.act = true
			_turn_done = turn
			_carried_for = 0.0
		return
	var off: Vector3 = _arena.stage.world_of(target) - at
	if Vector2(off.x, off.z).length() > 0.8:
		_bot.move = Vector2(off.x, off.z).normalized()
		return
	# A ordem leva alguns passos para valer: um toque a cada meio segundo.
	_tapped = int(_round_age * 4.0) % 2 == 0
	_bot.act = _tapped


func _go_push(me: Walker) -> void:
	var at: Vector3 = _arena.stage.world_of(me)
	var target: Vector3 = _arena.stage.world_of(_arena.stage.walkers[1])
	var side: float = 1.0 if target.x > 2.0 else -1.0
	var spot: Vector3 = target + Vector3(side, 0, 0)
	var off: Vector2 = Vector2(spot.x - at.x, spot.z - at.z)
	if off.length() > 0.3:
		_bot.move = off.normalized()
		return
	_bot.move = Vector2(-side, 0)
	_bot.push = true


func _finish() -> void:
	var rtt: int = floori(NetworkTimeSynchronizer.rtt * 1000.0)
	var frame: int = floori(_frame_usec / 1000.0)
	var measures: Array = [_worst, _raw_worst, _jumps, rtt, frame]
	print("E2E done worst=%.3f raw=%.3f jumps=%d rtt_ms=%d frame_ms=%d" % measures)
	print("E2E saved %d" % ProgressFile.best(&"gray"))
	for suffix: String in ["", ".bak"]:
		DirAccess.remove_absolute(ProgressFile.path + suffix)
	_done = true
