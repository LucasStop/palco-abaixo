class_name StateMap
extends Control

## O contorno do Rio Grande do Sul com a trilha das cidades, desenhado para 1000 x 900
## e reduzido em tela estreita (A10).

const DRAWN: Vector2 = Vector2(1000, 900)
const LAND: Color = Color("#9CC48A")
const LAGOON: Color = Color("#8FD0E0")
const BORDER: PackedVector2Array = [
	Vector2(50, 435),
	Vector2(112, 379),
	Vector2(173, 297),
	Vector2(235, 236),
	Vector2(275, 173),
	Vector2(332, 137),
	Vector2(384, 94),
	Vector2(475, 37),
	Vector2(544, 45),
	Vector2(598, 63),
	Vector2(651, 59),
	Vector2(696, 80),
	Vector2(747, 104),
	Vector2(809, 137),
	Vector2(876, 208),
	Vector2(922, 234),
	Vector2(899, 287),
	Vector2(941, 323),
	Vector2(896, 407),
	Vector2(820, 566),
	Vector2(676, 683),
	Vector2(618, 787),
	Vector2(544, 884),
	Vector2(516, 890),
	Vector2(550, 813),
	Vector2(530, 744),
	Vector2(442, 653),
	Vector2(392, 605),
	Vector2(288, 526),
	Vector2(235, 547),
	Vector2(184, 461),
]
const WATER: PackedVector2Array = [
	Vector2(775, 442),
	Vector2(837, 462),
	Vector2(792, 566),
	Vector2(679, 663),
	Vector2(668, 631),
	Vector2(736, 553),
]
const PLACES: Dictionary[StringName, Vector2] = {
	&"torres": Vector2(923, 327),
	&"gramado": Vector2(812, 323),
	&"bento": Vector2(707, 268),
	&"sao_miguel": Vector2(398, 222),
	&"porto_alegre": Vector2(764, 436),
}

var stops: Dictionary[StringName, MapStop] = {}

var _won: Dictionary[StringName, Vector2i] = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_place)


func show_progress(won: Dictionary[StringName, Vector2i]) -> void:
	_won = won
	for stop: MapStop in stops.values():
		remove_child(stop)
		stop.queue_free()
	stops.clear()
	for city: StringName in Journey.STATE:
		var state: StringName = &"free" if Journey.is_free(city, won) else &"locked"
		var stop: MapStop = MapStop.new(city, &"won" if won.has(city) else state)
		stops[city] = stop
		add_child(stop)
	_place()
	queue_redraw()


func _place() -> void:
	for city: StringName in stops:
		stops[city].position = PLACES[city] * _ratio() - stops[city].size / 2.0


func _ratio() -> float:
	return minf(size.x / DRAWN.x, size.y / DRAWN.y)


func _draw() -> void:
	var ink: Color = get_theme_color(&"outline", &"Tokens")
	var ratio: Vector2 = Vector2.ONE * _ratio()
	draw_set_transform(Vector2(0, 14) * ratio, 0.0, ratio)
	draw_colored_polygon(BORDER, ink)
	_outline(BORDER, ink, 8.0)
	draw_set_transform(Vector2.ZERO, 0.0, ratio)
	draw_colored_polygon(BORDER, LAND)
	_outline(BORDER, ink, 8.0)
	draw_colored_polygon(WATER, LAGOON)
	_outline(WATER, ink, 4.0)
	for index: int in Journey.STATE.size() - 1:
		var from: Vector2 = PLACES[Journey.STATE[index]]
		var to: Vector2 = PLACES[Journey.STATE[index + 1]]
		if _won.has(Journey.STATE[index]):
			draw_line(from, to, ink, 12.0, true)
			continue
		# O trecho à frente fica pontilhado.
		for step: int in floori(from.distance_to(to) / 22.0):
			draw_circle(from.move_toward(to, 22.0 * step), 5.0, ink, true, -1.0, true)


func _outline(points: PackedVector2Array, ink: Color, width: float) -> void:
	var closed: PackedVector2Array = points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, ink, width, true)
	for point: Vector2 in points:
		draw_circle(point, width / 2.0, ink, true, -1.0, true)
