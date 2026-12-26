class_name LevelData
extends Resource

## Uma fase inteira: chão, peças, objetos, bandeiras e chegada. Corre em +x.

## As cidades, na ordem do mapa. O jogo e as provas de rota leem esta lista.
const CITIES: Array[StringName] = [&"torres", &"gramado", &"bento", &"sao_miguel", &"porto_alegre"]
## Fase cinza com as peças que mexem, só para teste. O jogador nunca chega nela.
const GRAY: StringName = &"gray"

@export var start: Vector3
@export var goal: Vector3
@export var goal_radius: float
## Abaixo desta altura, caiu da fase.
@export var fall_line: float
@export var flags: PackedVector3Array
## Pedaços da festa, à altura do pé de quem os pega.
@export var shards: PackedVector3Array
## Objetos soltos: x, y, z e o tipo (`Balance.Thing`).
@export var things: Array[Vector4]
@export var solids: Array[SolidData]
## Caminho obrigatório, na ordem em que se pisa.
@export var path: Array[StringName]
@export var passages: Array[PassageData]


func solid(id: StringName) -> SolidData:
	for data: SolidData in solids:
		if data.id == id:
			return data
	return null


func has_boss() -> bool:
	return solids.any(func(data: SolidData) -> bool: return data.kind == SolidData.Kind.RIM)


static func path_of(level: StringName) -> String:
	return "res://data/%s.tres" % level
