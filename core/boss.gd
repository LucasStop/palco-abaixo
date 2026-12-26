class_name Boss
extends RefCounted

## A churrasqueira gigante. O peso da turma numa borda, vezes o braço, vira a grelha
## se ficar lá alguns segundos. A borda pedida se alterna, então é preciso atravessar
## os espetos de novo, que giram contra quem atravessa e cada vez mais rápido.

## Quantas vezes já virou, e segundos seguidos com o peso pedido.
var turned: int = 0
var held: float = 0.0

## A borda de quem chega e a do outro lado.
var rims: Array[Piece] = []

var _spits: Array[Piece] = []
var _balance: Balance
var _need: int


func _init(pieces: Array[Piece], balance: Balance, difficulty: Balance.Difficulty) -> void:
	_balance = balance
	_need = balance.boss_need[difficulty]
	for piece: Piece in pieces:
		if piece.data.kind == SolidData.Kind.RIM:
			rims.append(piece)
		elif piece.data.kind == SolidData.Kind.SPIT:
			_spits.append(piece)
	_spin()


func turns() -> int:
	return _balance.spit_speed.size()


func is_down() -> bool:
	return turned >= turns()


## A borda que pede peso agora. Depois de cair, a última.
func asked() -> Piece:
	return rims[1 - mini(turned, turns() - 1) % 2]


## Para que lado do centro fica a borda da virada `turn`: 1 é longe de quem chega.
func side_at(turn: int) -> float:
	return -1.0 if mini(turn, turns() - 1) % 2 == 1 else 1.0


func middle() -> Vector3:
	return (rims[0].data.top + rims[1].data.top) / 2.0


## Peso a juntar na borda, já com o braço na conta.
func weight() -> int:
	return ceili(_need / _balance.boss_arm)


## Parte do tempo que o peso já ficou, de 0 a 1.
func part() -> float:
	return clampf(held / _balance.boss_hold, 0.0, 1.0)


## A conta de peso das peças já foi feita. Verdadeiro no passo em que ela vira.
func step(delta: float) -> bool:
	if is_down():
		return false
	var is_enough: bool = asked().load * _balance.boss_arm >= _need
	held = held + delta if is_enough else 0.0
	# A folga cobre a soma de passos, que não dá o tempo exato.
	if held < _balance.boss_hold - 0.001:
		return false
	held = 0.0
	turned += 1
	_spin()
	return true


## Contra quem vai para a borda pedida. Vencida, a churrasqueira para.
func _spin() -> void:
	var speed: float = 0.0 if is_down() else _balance.spit_speed[turned]
	var side: float = signf(asked().data.top.x - rims[0].data.top.x)
	for spit: Piece in _spits:
		spit.value = speed if side == 0.0 else -speed
