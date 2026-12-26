class_name WeightScale
extends Control

## O peso em quadradinhos, de 1 a 4, para ler sem contar com o número.

const BOX: Vector2 = Vector2(26, 18)
const GAP: float = 4.0
const MOST: int = 4

var weight: int


func _init(shown: int) -> void:
	weight = shown
	custom_minimum_size = Vector2(MOST * BOX.x + (MOST - 1) * GAP, BOX.y)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.border_color = get_theme_color(&"outline", &"Tokens")
	box.set_border_width_all(3)
	box.set_corner_radius_all(4)
	for index: int in MOST:
		var fill: StringName = &"red" if index < weight else &"surface"
		box.bg_color = get_theme_color(fill, &"Tokens")
		draw_style_box(box, Rect2(Vector2(index * (BOX.x + GAP), 0), BOX))
