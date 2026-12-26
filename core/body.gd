class_name Body
extends RefCounted

## O que anda, cai e pousa: pessoa ou objeto. Em cima de uma peça, `pos` é o lugar
## com a peça em repouso; no ar, é o lugar no mundo. Assim quem está parado numa
## peça que se move não precisa de correção pela rede (ADR 0002).

const AIR: int = -1

var pos: Vector3
## Índice da peça onde está, ou `AIR`.
var on: int = AIR
## Velocidade para cima, só no ar.
var rise: float = 0.0
## Velocidade de quem foi arremessado: vale até pousar.
var drift: Vector2 = Vector2.ZERO
## Id de quem carrega este corpo, ou 0. Enquanto isso, o lugar vem de quem carrega.
var held_by: int = 0
## Segundos desde que caiu da fase.
var out_for: float = 0.0


func is_out() -> bool:
	return out_for > 0.0
