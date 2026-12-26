class_name CityLook
extends Resource

## Como uma cidade se parece: pintura do chão, mar e enfeites. Só desenho; a fase em
## si fica em `LevelData`. Pintura é "cima/lados", com nomes de `assets/textures/`.

## Pintura de quem não está em `paints`.
@export var paint: String
@export var paints: Dictionary[StringName, String]
## Altura do mar, ou `INF` se a cidade não tem.
@export var sea: float = INF
## Fundo, raso e espuma do mar, se não forem os do litoral.
@export var sea_colors: PackedColorArray
## O que segura as gangorras: modelo com o topo em y = 0.
@export var pivot: StringName = &"truque"
## Modelo e os lugares dele: x, y, z e o giro em graus.
@export var models: Dictionary[StringName, PackedVector4Array]
## Blocos fora do caminho, por pintura: centro de cima e tamanho, um depois do outro.
@export var hills: Dictionary[String, PackedVector3Array]
## Varais de bandeirinhas: uma ponta e a outra.
@export var bunting: PackedVector3Array


## A aparência da fase, ou nulo na fase cinza.
static func of(level: LevelData) -> CityLook:
	var path: String = "res://data/looks/" + level.resource_path.get_file()
	return load(path) if level.resource_path != "" and ResourceLoader.exists(path) else null
