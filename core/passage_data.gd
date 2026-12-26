class_name PassageData
extends Resource

## Passagem obrigatória que depende de peso. `tests/core/rotas_test.gd` confere
## estes números para os 15 grupos possíveis, nas 3 dificuldades.

## Peça da fase que forma a passagem.
@export var piece: StringName
@export var min_weight: int
@export var max_weight: int
## Peso solto do lado de quem chega.
@export var loose: int
