class_name Journey
extends RefCounted

## Quais cidades estão livres (GDD §10): em ordem, e a vencida pode ser repetida.
## `won` é a melhor dificuldade e os pedaços por cidade; em sala, é o de quem a abriu.

## As cidades do estado, na ordem do mapa.
const STATE: Array[StringName] = [&"torres", &"gramado", &"bento", &"sao_miguel", &"porto_alegre"]


## O que está gravado neste computador: cidade para [dificuldade, pedaços].
static func saved() -> Dictionary[StringName, Vector2i]:
	var won: Dictionary[StringName, Vector2i] = {}
	for city: StringName in STATE:
		if ProgressFile.best(city) >= 0:
			won[city] = Vector2i(ProgressFile.best(city), ProgressFile.shards(city).size())
	return won


static func is_free(city: StringName, won: Dictionary[StringName, Vector2i]) -> bool:
	var at: int = STATE.find(city)
	if at < 0 or not city in LevelData.CITIES:
		return false
	return at == 0 or won.has(city) or won.has(STATE[at - 1])


## A primeira livre ainda não vencida ou, com tudo vencido, a última livre.
static func next(won: Dictionary[StringName, Vector2i]) -> StringName:
	var last: StringName = STATE[0]
	for city: StringName in STATE:
		if not is_free(city, won):
			continue
		last = city
		if not won.has(city):
			return city
	return last
