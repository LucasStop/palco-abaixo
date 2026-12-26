class_name Grill
extends Node3D

## A churrasqueira do chefe: caixa, brasa, letreiro, espetos e a grelha que tomba. Só
## desenho: quem conta o peso e as viradas é `Boss`.

## Altura da grelha e da brasa, a partir de onde se pisa.
const GRATE: float = -1.5
const COALS: float = -2.9
const WALL: float = 0.5
## Quanto a grelha tomba para o lado do peso, em graus, e em quantos segundos volta.
const TIP: float = 24.0
const TIP_SECONDS: float = 1.1
const SPIT_RADIUS: float = 0.7

var _boss: Boss
var _grate: MeshInstance3D = Scenery.still(&"grelha")
var _spits: Dictionary[Piece, Node3D] = {}
var _turned: int = 0
var _tip: float = 0.0
var _side: float = 1.0


func _init(boss: Boss) -> void:
	_boss = boss
	_turned = boss.turned
	var near: SolidData = boss.rims[0].data
	var far: SolidData = boss.rims[1].data
	position = boss.middle()
	var wide: float = far.top.x - near.top.x + near.size.x
	var deep: float = near.size.z + 1.6
	var coals: MeshInstance3D = Scenery.block(Vector3(wide, 0.6, deep), "brasa/brasa")
	coals.position.y = COALS - 0.3
	add_child(coals)
	# A parede da frente é baixa, para a brasa aparecer.
	_wall(Vector3(wide + WALL, 1.4, WALL), Vector3(0, COALS + 0.6, deep / 2.0))
	_wall(Vector3(wide + WALL, 0.6 - COALS, WALL), Vector3(0, 0, -deep / 2.0))
	for side: int in [-1, 1]:
		var foot: float = near.size.y - COALS
		_wall(
			Vector3(near.size.x * 0.7, foot, deep - WALL),
			Vector3(side * (wide - near.size.x) / 2.0, -near.size.y, 0)
		)
	var sign_board: MeshInstance3D = Scenery.still(&"letreiro")
	sign_board.position = Vector3(0.4, -1.0, -deep / 2.0 + 0.5)
	sign_board.rotation_degrees.z = -9.0
	add_child(sign_board)
	_grate.position.y = GRATE
	add_child(_grate)


## `top` é o alto da parede.
func _wall(size: Vector3, top: Vector3) -> void:
	var wall: MeshInstance3D = Scenery.block(size, "tijolo/tijolo")
	wall.position = top + Vector3.DOWN * size.y / 2.0
	add_child(wall)


## O desenho do espeto de `piece`, para prender na peça.
func spit(piece: Piece) -> Node3D:
	var turning: Node3D = Node3D.new()
	turning.position.y = piece.data.size.y / 2.0 - SPIT_RADIUS
	var meat: MeshInstance3D = Scenery.still(&"espeto")
	meat.position.y = SPIT_RADIUS
	turning.add_child(meat)
	_spits[piece] = turning
	return turning


func _process(delta: float) -> void:
	for piece: Piece in _spits:
		_spits[piece].rotation.z -= piece.value / SPIT_RADIUS * delta
	if _boss.turned != _turned:
		# O lado pedido já mudou; o que tombou é o de antes.
		_side = _boss.side_at(_boss.turned - 1)
		_turned = _boss.turned
		_tip = 1.0
	if not _boss.is_down():
		_tip = move_toward(_tip, 0.0, delta / TIP_SECONDS)
	var swing: float = sin(minf(1.0, _tip * 1.5) * PI / 2.0)
	# Antes de virar ela já cede, para o peso aparecer.
	var give: float = 0.2 * _boss.part() * _boss.side_at(_boss.turned)
	_grate.rotation_degrees.z = -TIP * (swing * _side + give)
