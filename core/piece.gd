class_name Piece
extends RefCounted

## Uma caixa da fase em jogo. `value` é todo o estado: altura em metros na boia e
## no elevador, graus na gangorra, 0 ou 1 na trava, metros descidos na passagem, segundos que
## faltam para a tábua quebrada voltar, e metros por segundo que o espeto arrasta em x.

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
		SolidData.Kind.PLANK:
			value = maxf(0.0, value - delta)


## Tábua quebrada não segura ninguém até voltar.
func is_broken() -> bool:
	return data.kind == SolidData.Kind.PLANK and value > 0.0


func snap(balance: Balance) -> void:
	if data.kind == SolidData.Kind.PLANK and value == 0.0:
		value = balance.plank_back_after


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


## Perto do limite: a boia quase no fundo ou a gangorra quase escorregando. O
## desenho e o som avisam; a regra não muda.
func is_strained(balance: Balance) -> bool:
	match data.kind:
		SolidData.Kind.BUOY:
			return value <= -balance.strain * balance.buoy_max
		SolidData.Kind.SEESAW:
			return absf(value) >= balance.strain * balance.slip_angle
	return false


## Altura do chão desta peça sob um ponto do mundo, ou `-INF` fora dela.
func surface_at(at: Vector3, margin: float = 0.0) -> float:
	if is_broken():
		return -INF
	var spot: Vector3 = rest_of(at)
	if absf(spot.x - data.top.x) > data.size.x / 2.0 + margin:
		return -INF
	if absf(spot.z - data.top.z) > data.size.z / 2.0 + margin:
		return -INF
	return (frame() * spot).y


## O ponto da face de cima, em repouso, que está agora na vertical de `at`.
func rest_of(at: Vector3) -> Vector3:
	var along: float = at.x - data.top.x
	if data.kind == SolidData.Kind.SEESAW:
		along /= cos(deg_to_rad(value))
	return Vector3(data.top.x + along, data.top.y, at.z)


## Gangorra e tábua são finas, espeto é roliço e trava é placa rasa: nenhum segura o corpo de lado.
## Assim a tábua que volta não prende quem está embaixo.
func is_wall() -> bool:
	return (
		data.kind
		not in [
			SolidData.Kind.SEESAW, SolidData.Kind.PLANK, SolidData.Kind.PLATE, SolidData.Kind.SPIT
		]
	)
