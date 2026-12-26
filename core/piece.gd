class_name Piece
extends RefCounted

## Uma caixa da fase em jogo. `value` é todo o estado: altura em metros na boia e
## no elevador, graus na gangorra, 0 ou 1 na trava, metros descidos na passagem.

var data: SolidData
var value: float = 0.0
## Peso em cima e soma de peso vezes distância ao centro, recontados a cada passo.
var load: int = 0
var torque: float = 0.0


func _init(in_data: SolidData) -> void:
	data = in_data


func clear_load() -> void:
	load = 0
	torque = 0.0


## `at` em coordenadas da peça em repouso.
func add_load(weight: int, at: Vector3) -> void:
	load += weight
	torque += weight * (at.x - data.top.x)


## `linked` é o outro lado do elevador ou a trava da passagem.
func step(delta: float, linked: Piece, stiffness: float, balance: Balance) -> void:
	match data.kind:
		SolidData.Kind.BUOY:
			var depth: float = minf(balance.buoy_max, balance.buoy_sink * load)
			value = move_toward(value, -depth, balance.buoy_speed * delta)
		SolidData.Kind.LIFT:
			var side: int = signi(linked.load - load)
			value = move_toward(value, side * balance.lift_travel, balance.lift_speed * delta)
		SolidData.Kind.SEESAW:
			var limit: float = balance.seesaw_max
			var goal: float = clampf(stiffness * torque, -limit, limit)
			value = move_toward(value, goal, balance.seesaw_speed * delta)
		SolidData.Kind.PLATE:
			# Aberta, não fecha mais: ninguém fica para trás.
			if load >= data.need:
				value = 1.0
		SolidData.Kind.GATE:
			if linked.value > 0.0:
				value = move_toward(value, data.size.y, balance.gate_speed * delta)


## Do lugar em repouso para o lugar de agora.
func frame() -> Transform3D:
	match data.kind:
		SolidData.Kind.BUOY, SolidData.Kind.LIFT:
			return Transform3D(Basis.IDENTITY, Vector3(0, value, 0))
		SolidData.Kind.GATE:
			return Transform3D(Basis.IDENTITY, Vector3(0, -value, 0))
		SolidData.Kind.SEESAW:
			var turn: Basis = Basis(Vector3.BACK, -deg_to_rad(value))
			return Transform3D(turn, data.top - turn * data.top)
	return Transform3D.IDENTITY
