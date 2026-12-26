class_name Awning
extends Control

## Toldo listrado no alto de um painel. Pinta sobre a borda, dentro do respiro que
## o tema deixa em cima.

const HEIGHT: float = 44.0
const STRIPE: float = 48.0
const LINE: float = 3.0
const CORNER: int = 16


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var margin: StyleBox = (get_parent() as Control).get_theme_stylebox(&"panel")
	var corner: Vector2 = -Vector2(margin.get_margin(SIDE_LEFT), margin.get_margin(SIDE_TOP))
	var area: Rect2 = Rect2(corner, Vector2((get_parent() as Control).size.x, HEIGHT))
	var red: Color = get_theme_color(&"red", &"Tokens")
	var pale: Color = get_theme_color(&"background", &"Tokens")
	# Uma sobra mais fina que o canto redondo entra na última faixa inteira.
	var stripes: int = maxi(1, ceili((area.size.x - CORNER) / STRIPE))
	for index: int in stripes:
		var from: float = index * STRIPE
		var piece: Rect2 = Rect2(
			area.position + Vector2(from, 0),
			Vector2(area.size.x - from if index == stripes - 1 else STRIPE, HEIGHT)
		)
		var fill: StyleBoxFlat = StyleBoxFlat.new()
		fill.bg_color = red if index % 2 == 0 else pale
		fill.corner_radius_top_left = CORNER if index == 0 else 0
		fill.corner_radius_top_right = CORNER if index == stripes - 1 else 0
		draw_style_box(fill, piece)
	var frame: StyleBoxFlat = StyleBoxFlat.new()
	frame.draw_center = false
	frame.border_color = get_theme_color(&"outline", &"Tokens")
	frame.set_border_width_all(int(LINE))
	frame.corner_radius_top_left = CORNER
	frame.corner_radius_top_right = CORNER
	draw_style_box(frame, area)
