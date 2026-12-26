class_name MapStop
extends Button

## Uma cidade no mapa: círculo com o ícone do estado dela. O foco escolhe.

const SIDE: float = 72.0
const SIDE_CHOSEN: float = 92.0
const ICONS: Dictionary[StringName, String] = {
	&"won": "ok", &"free": "pedaco", &"locked": "cadeado"
}
const TOKENS: Dictionary[StringName, StringName] = {
	&"won": &"highlight", &"free": &"red", &"locked": &"disabled"
}

var city: StringName
var state: StringName = &"locked"
var chosen: bool = false


func _init(which: StringName, now: StringName) -> void:
	city = which
	state = now
	theme_type_variation = &"MapStop"
	disabled = state == &"locked"
	focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	custom_minimum_size = Vector2(SIDE_CHOSEN, SIDE_CHOSEN)
	size = custom_minimum_size
	var icon_box: PixelIcon = PixelIcon.new(ICONS[state], UiKit.ICON_LARGE)
	icon_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(icon_box)


func show_chosen(is_chosen: bool) -> void:
	chosen = is_chosen
	queue_redraw()


func _draw() -> void:
	var middle: Vector2 = size / 2.0
	var side: float = SIDE_CHOSEN if chosen else SIDE
	var edge: float = 6.0 if chosen else 3.0
	draw_circle(middle, side / 2.0, get_theme_color(&"outline", &"Tokens"), true, -1.0, true)
	var fill: Color = get_theme_color(TOKENS[state], &"Tokens")
	draw_circle(middle, side / 2.0 - edge, fill, true, -1.0, true)
