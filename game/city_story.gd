class_name CityStory
extends Resource

## A história de uma cidade: as páginas de antes e de depois da fase.

@export var before: Array[StoryShot]
@export var after: Array[StoryShot]


## A história da cidade, ou nulo na fase cinza.
static func of(city: StringName) -> CityStory:
	var path: String = "res://data/stories/%s.tres" % city
	return load(path) if ResourceLoader.exists(path) else null


func pages(which: StringName) -> Array[StoryShot]:
	return after if which == &"after" else before


static func text_key(city: StringName, which: StringName, page: int) -> String:
	return ("CITY_%s_%s_%d" % [city, which, page + 1]).to_upper()
