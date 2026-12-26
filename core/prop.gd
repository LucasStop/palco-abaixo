class_name Prop
extends Body

## Objeto solto da fase: saco, caixa, barril ou poder. Só quem hospeda o move.

var kind: Balance.Thing
var home: Vector3
## Poder: segundos que restam, ou 0 se ninguém o pegou, e quem o arremessou, até
## ele pousar. Pela rede vão só os segundos inteiros, para a tela de quem o usa.
var left: float = 0.0
var thrown_by: int = 0


func _init(in_kind: Balance.Thing, in_home: Vector3) -> void:
	kind = in_kind
	home = in_home


func is_power() -> bool:
	return kind >= Balance.Thing.BALLOON


func pack() -> Array:
	return [pos, on, held_by, out_for, ceilf(left)]


func unpack(state: Array) -> void:
	pos = state[0]
	on = state[1]
	held_by = state[2]
	out_for = state[3]
	left = state[4]
