class_name SolidData
extends Resource

## Uma caixa da fase: chão fixo ou peça que reage ao peso. A fase corre em +x. `RIM` é a
## borda da grelha do chefe, e `SPIT`, o espeto que gira e arrasta quem pisa nele.

enum Kind { FIXED, BUOY, LIFT, SEESAW, PLATE, GATE, PLANK, RIM, SPIT }

@export var id: StringName
@export var kind: Kind
## Centro da face de cima, com a peça em repouso.
@export var top: Vector3
@export var size: Vector3
## Elevador: o outro lado. Passagem: a trava que a abre.
@export var link: StringName
## Trava: peso que a abre.
@export var need: int
## Obstáculo: dificuldade a partir da qual ele existe. O caminho em si é `EASY`.
@export var since: Balance.Difficulty
