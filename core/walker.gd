class_name Walker
extends Body

## Uma pessoa em jogo. `step` só depende do estado, dos comandos e da fase, para a
## rede poder repetir um passo.

var id: int
var who: Balance.Who
## Lugar na fila, para ninguém nascer em cima do outro.
var order: int = 0
var facing: Vector2 = Vector2.RIGHT
## Muda a cada volta de uma queda: o desenho não desliza de um lugar ao outro.
var returns: int = 0

## Peso que carrega, para a conta da velocidade. Fica aqui, e não é lido do objeto,
## para um passo repetido pela rede dar o mesmo resultado.
var burden: int = 0
## Última bandeira do grupo, ou -1. Fica aqui, e não só na fase, para todos os
## computadores preverem a mesma volta.
var flag: int = -1
## Segundos que faltam para a pancada parar de pesar.
var slam_for: float = 0.0
## Empurrão que recebeu: velocidade, e quanto ainda dura.
var shove: Vector2 = Vector2.ZERO
var shove_for: float = 0.0
## Passo da última ordem de quem hospeda que já valeu.
var obeyed: int = -1

## Comandos: botão segurado. O toque é percebido aqui.
var move: Vector2 = Vector2.ZERO
var jump: bool = false
var act: bool = false
var skill: bool = false
var push: bool = false
## Verdadeiro só no passo em que o botão de agarrar desceu, e o de empurrar.
var acted: bool = false
var pushed: bool = false

var _jump_was: bool = false
var _act_was: bool = false
var _skill_was: bool = false
var _push_was: bool = false
## Já gastou o segundo pulo desde que saiu do chão.
var _leapt: bool = false


func _init(in_id: int = 1, in_who: Balance.Who = Balance.Who.SEAMSTRESS) -> void:
	id = in_id
	who = in_who


## Tudo que muda num passo, num valor só: lugar e apoio nunca chegam separados.
func pack() -> Array:
	return [
		pos,
		on,
		rise,
		drift,
		out_for,
		facing,
		returns,
		held_by,
		burden,
		obeyed,
		_jump_was,
		_act_was,
		flag,
		slam_for,
		_skill_was,
		_leapt,
		shove,
		shove_for,
		_push_was,
	]


func unpack(state: Array) -> void:
	pos = state[0]
	on = state[1]
	rise = state[2]
	drift = state[3]
	out_for = state[4]
	facing = state[5]
	returns = state[6]
	held_by = state[7]
	burden = state[8]
	obeyed = state[9]
	_jump_was = state[10]
	_act_was = state[11]
	flag = state[12]
	slam_for = state[13]
	_skill_was = state[14]
	_leapt = state[15]
	shove = state[16]
	shove_for = state[17]
	_push_was = state[18]


## Já deu o segundo pulo, e está com o botão de empurrar apertado: vêm no estado,
## então o desenho os vê também em quem outro computador simula.
func has_leapt() -> bool:
	return _leapt


func is_pushing() -> bool:
	return _push_was


func step(delta: float, stage: Stage) -> void:
	var pressed: bool = jump and not _jump_was
	_jump_was = jump
	acted = act and not _act_was
	_act_was = act
	var slammed: bool = skill and not _skill_was
	_skill_was = skill
	slam_for = maxf(0.0, slam_for - delta)
	pushed = push and not _push_was
	_push_was = push
	var shoved: float = minf(shove_for, delta)
	shove_for -= shoved
	if is_out():
		_wait_outside(delta, stage)
		return
	if held_by != 0:
		_wait_in_arms(pressed, stage)
		return
	var wish: Vector2 = move.limit_length(1.0) if move.is_finite() else Vector2.ZERO
	if not wish.is_zero_approx():
		facing = wish.normalized()
	var velocity: Vector2 = wish * stage.balance.speed_with(burden)
	if not drift.is_zero_approx():
		velocity = drift
	elif shoved > 0.0:
		# O último pedaço de passo anda só o que falta, para a distância ser exata.
		velocity = shove * shoved / delta
	if on != AIR:
		_leapt = false
		if pressed:
			stage.lift_off(self, stage.balance.rise_for(stage.balance.jump_height))
		elif slammed and who == Balance.Who.MASON and slam_for == 0.0:
			slam_for = stage.balance.slam_seconds
	elif who == Balance.Who.ACCORDIONIST and pressed and not _leapt:
		_leapt = true
		rise = stage.balance.rise_for(stage.balance.second_jump_height)
	elif who == Balance.Who.SEAMSTRESS and jump:
		# Meio passo de gravidade de volta: `_fly` ainda vai somar o dele.
		rise = maxf(rise, stage.balance.gravity * delta / 2.0 - stage.balance.glide_fall)
	stage.move_body(self, velocity, delta)


## Guarda o lugar a cada passo: se quem carrega sumir, é dali que se cai.
func _wait_in_arms(pressed: bool, stage: Stage) -> void:
	if pressed:
		stage.launch(self, stage.balance.rise_for(stage.balance.jump_height), Vector2.ZERO)
	else:
		pos = stage.world_of(self)


func _wait_outside(delta: float, stage: Stage) -> void:
	out_for += delta
	if out_for < stage.balance.respawn_after:
		return
	stage.place(self, stage.spawn_of(order, flag))
	returns += 1
