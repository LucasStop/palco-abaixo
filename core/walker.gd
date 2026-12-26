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

## Comandos. `jump` é o botão segurado; o toque é percebido aqui.
var move: Vector2 = Vector2.ZERO
var jump: bool = false

var _jump_was: bool = false


func _init(in_id: int = 1, in_who: Balance.Who = Balance.Who.SEAMSTRESS) -> void:
	id = in_id
	who = in_who


## Tudo que muda num passo, num valor só: lugar e apoio nunca chegam separados.
func pack() -> Array:
	return [pos, on, rise, drift, out_for, facing, returns, _jump_was, held_by]


func unpack(state: Array) -> void:
	pos = state[0]
	on = state[1]
	rise = state[2]
	drift = state[3]
	out_for = state[4]
	facing = state[5]
	returns = state[6]
	_jump_was = state[7]
	held_by = state[8]


func step(delta: float, stage: Stage) -> void:
	var pressed: bool = jump and not _jump_was
	_jump_was = jump
	if is_out():
		_wait_outside(delta, stage)
		return
	if held_by != 0:
		_wait_in_arms(pressed, stage)
		return
	var wish: Vector2 = move.limit_length(1.0) if move.is_finite() else Vector2.ZERO
	if not wish.is_zero_approx():
		facing = wish.normalized()
	var velocity: Vector2 = wish * stage.balance.speed_with(stage.carried_by(id))
	if not drift.is_zero_approx():
		velocity = drift
	if pressed and on != AIR:
		stage.lift_off(self, stage.balance.rise_for(stage.balance.jump_height))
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
	stage.place(self, stage.spawn_of(order))
	returns += 1
