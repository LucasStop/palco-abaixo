class_name MapScreen
extends UiScreen

## T02: o caminho pelo estado. Em sala, vale o progresso de quem a abriu, e só essa
## pessoa escolhe a cidade.

const PANEL_WIDTH: float = 560.0
const GAP: int = 32

var map: StateMap = StateMap.new()
var play_button: Button
var leave_button: Button

var _lobby: GameLobby
var _step: UiLabel
var _title: UiLabel
var _story: UiLabel
var _best: VBoxContainer = UiKit.column(&"TightColumn")
var _whole: Notice


func build() -> void:
	_lobby = ui.main.lobby
	add_child(Bunting.new())
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", GAP)
	UiKit.safe_area(self).add_child(line)
	line.add_child(map)
	resized.connect(_fit)
	_fit()
	var inside: VBoxContainer = UiKit.poster(line)
	var box: Control = inside.get_parent()
	box.custom_minimum_size.x = PANEL_WIDTH
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_step = UiLabel.new("MAP_STEP", [1, Journey.STATE.size()], &"SmallLabel")
	inside.add_child(_step)
	_title = UiLabel.new("", [], &"TitleLabel")
	inside.add_child(_title)
	_story = UiLabel.new("")
	inside.add_child(_story)
	inside.add_child(_best)
	_whole = Notice.new(Notice.Kind.INFO, "MAP_WHOLE")
	inside.add_child(_whole)
	_add_actions(inside)
	_lobby.changed.connect(refresh)
	map.show_progress(ui.main.progress())
	for stop: MapStop in map.stops.values():
		if _is_guest():
			stop.focus_mode = Control.FOCUS_NONE
			stop.mouse_filter = Control.MOUSE_FILTER_IGNORE
			continue
		stop.focus_entered.connect(ui.main.set_level.bind(stop.city))
		stop.focus_entered.connect(refresh)
		UiKit.on_press(stop, _accept)
	refresh()


func main_focus() -> Control:
	return leave_button if _is_guest() else map.stops[ui.main.level]


func back() -> bool:
	if not _lobby.is_open():
		ui.go(&"menu")
	elif _is_guest():
		ui.main.leave_level()
	else:
		ui.main.open_place(&"room")
	return true


func refresh() -> void:
	if not is_inside_tree():
		return
	var won: Dictionary[StringName, Vector2i] = ui.main.progress()
	var city: StringName = ui.main.level
	for stop: MapStop in map.stops.values():
		stop.show_chosen(stop.city == city)
	var key: String = ui.main.level_key()
	_step.show_text("MAP_STEP", [Journey.STATE.find(city) + 1, Journey.STATE.size()])
	_title.show_text(key)
	_story.show_text(key + ("_BACK" if won.has(city) else "_LOST"))
	_show_best(won.get(city, Vector2i(-1, 0)))
	_whole.visible = won.size() == Journey.STATE.size()
	if play_button != null:
		play_button.text = "RESULT_AGAIN" if won.has(city) else "MAP_PLAY"


## Clicar numa cidade só a escolhe; o foco vai para o botão que segue adiante.
func _accept() -> void:
	play_button.grab_focus()


func _add_actions(inside: VBoxContainer) -> void:
	if _is_guest():
		var host: GameLobby.Member = _lobby.find(1)
		var who: String = WhoCard.called_first(host.who if host != null else 0)
		inside.add_child(UiLabel.new("MAP_GUEST", [who], &"MutedLabel"))
		leave_button = UiKit.button("ROOM_LEAVE", back)
	else:
		play_button = UiKit.button("MAP_PLAY", _play, &"PrimaryButton")
		inside.add_child(play_button)
		leave_button = UiKit.button("COMMON_BACK", back)
	inside.add_child(leave_button)


func _play() -> void:
	if _lobby.is_open():
		ui.main.open_place(&"pick")
	else:
		ui.go(&"pick")


func _show_best(record: Vector2i) -> void:
	for old: Node in _best.get_children():
		_best.remove_child(old)
		old.queue_free()
	if record.x < 0:
		_best.add_child(UiLabel.new("MAP_NOT_YET", [], &"MutedLabel"))
		return
	var total: int = (load(LevelData.path_of(ui.main.level)) as LevelData).shards.size()
	_best.add_child(_pair("MAP_PIECES", UiKit.pieces(record.y, total)))
	var tag: PanelContainer = PanelContainer.new()
	tag.theme_type_variation = &"Tag"
	tag.add_child(UiKit.one_line(PickScreen.LEVELS[clampi(record.x, 0, 2)][1]))
	_best.add_child(_pair("MAP_BEST", tag))


func _pair(key: String, value: Control) -> HFlowContainer:
	var row: HFlowContainer = HFlowContainer.new()
	var name_label: UiLabel = UiKit.one_line(key)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(name_label)
	row.add_child(value)
	return row


func _fit() -> void:
	var room: Vector2 = size - Vector2(PANEL_WIDTH + GAP + 2.0 * UiKit.MARGINS, 180.0)
	var ratio: float = minf(1.0, minf(room.x / StateMap.DRAWN.x, room.y / StateMap.DRAWN.y))
	map.custom_minimum_size = StateMap.DRAWN * maxf(0.3, ratio)


func _is_guest() -> bool:
	return _lobby.is_open() and not multiplayer.is_server()
