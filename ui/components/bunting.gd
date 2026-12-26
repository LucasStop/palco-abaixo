class_name Bunting
extends Panel

## Fundo liso com bandeirinhas no alto, das telas que cobrem a fase inteira.

const SPACING: float = 60.0
const FLAG: Vector2 = Vector2(40, 44)
const NOTCH: float = 14.0
## Cada volta do cordão tem esta largura e desce este tanto.
const SWAG: float = 960.0
const DROP: float = 21.0
const TOP: float = 8.0
const TOKENS: Array[StringName] = [&"red", &"highlight", &"primary", &"surface"]


func _init() -> void:
	theme_type_variation = &"Plain"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var ink: Color = get_theme_color(&"outline", &"Tokens")
	var rope: PackedVector2Array = []
	for step: int in ceili(size.x / 20.0) + 1:
		rope.append(Vector2(step * 20.0, _rope_at(step * 20.0)))
	draw_polyline(rope, ink, 4.0, true)
	for index: int in ceili(size.x / SPACING):
		var x: float = index * SPACING + TOP
		var at: Vector2 = Vector2(x, _rope_at(x))
		var flag: PackedVector2Array = [
			at,
			at + Vector2(FLAG.x, 0),
			at + FLAG,
			at + Vector2(FLAG.x / 2.0, FLAG.y - NOTCH),
			at + Vector2(0, FLAG.y),
			at,
		]
		var color: Color = get_theme_color(TOKENS[index % TOKENS.size()], &"Tokens")
		draw_colored_polygon(flag.slice(0, 5), color)
		draw_polyline(flag, ink, 3.0, true)


func _rope_at(x: float) -> float:
	return TOP + DROP * sin(fmod(x, SWAG) / SWAG * PI)
