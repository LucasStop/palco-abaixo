class_name Prop
extends Body

## Objeto solto da fase: saco, caixa ou barril. Só quem hospeda o move.

var kind: Balance.Thing
var home: Vector3


func _init(in_kind: Balance.Thing, in_home: Vector3) -> void:
	kind = in_kind
	home = in_home


func pack() -> Array:
	return [pos, on, held_by, out_for]


func unpack(state: Array) -> void:
	pos = state[0]
	on = state[1]
	held_by = state[2]
	out_for = state[3]
