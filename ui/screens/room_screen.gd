class_name RoomScreen
extends UiScreen

## T04: a sala aberta, de quem criou, de quem entrou e de quem chegou no meio de uma
## fase. A lista é a `GameLobby`; a tela só guarda o lugar de cada um, para mostrar
## quem caiu até a vaga ser ocupada.

const WIDTH: float = 1400.0
const CARD_ICON: float = 64.0

var copy_button: Button
var pick_button: Button
var leave_button: Button
var cards: HBoxContainer
var status: UiLabel

var _lobby: GameLobby
var _title: UiLabel
var _code_row: HFlowContainer
var _code: UiLabel
var _middle: Notice
## Por vaga: `{id, who, gone}`, ou vazio se ninguém passou por ela.
var _seats: Array[Dictionary] = [{}, {}, {}, {}]
var _had_code: bool = false


func build() -> void:
	_lobby = ui.main.lobby
	var inside: VBoxContainer = UiKit.panel(self, WIDTH)
	_title = UiLabel.new("ROOM_MINE", [], &"TitleLabel")
	inside.add_child(_title)
	_middle = Notice.new(Notice.Kind.INFO, "ROOM_MIDDLE")
	inside.add_child(_middle)
	_code_row = UiKit.row()
	inside.add_child(_code_row)
	_code_row.add_child(UiKit.one_line("ROOM_CODE"))
	_code = UiKit.one_line("", [""], &"CodeLabel")
	_code_row.add_child(_code)
	copy_button = UiKit.button("ROOM_COPY", copy_code)
	_code_row.add_child(copy_button)
	cards = HBoxContainer.new()
	inside.add_child(cards)
	status = UiLabel.new("ROOM_ALONE", [], &"MutedLabel")
	inside.add_child(status)
	var actions: HFlowContainer = UiKit.row()
	inside.add_child(actions)
	pick_button = UiKit.button("ROOM_CITY", _pick)
	actions.add_child(pick_button)
	leave_button = UiKit.button("ROOM_LEAVE", back)
	actions.add_child(leave_button)
	_lobby.changed.connect(refresh)
	refresh()


func main_focus() -> Control:
	if _hosting() and _lobby.members.size() < 2:
		return copy_button
	return pick_button if pick_button.visible else leave_button


func back() -> bool:
	ui.main.leave_level()
	return true


func copy_code() -> void:
	DisplayServer.clipboard_set(ui.main.room_code())
	copy_button.text = "ROOM_COPIED"


func refresh() -> void:
	# Saindo da sala, a lista é zerada antes de a tela trocar.
	if not is_inside_tree() or _lobby.me() == null:
		return
	var hosting: bool = _hosting()
	var many: bool = _lobby.members.size() > 1
	var middle: bool = _lobby.place == &"level"
	_code.show_text("", [ui.main.room_code()])
	_code_row.visible = not middle
	_middle.visible = middle
	copy_button.visible = hosting
	_show_cards()
	var had: Control = main_focus() if status.key != "" else null
	pick_button.visible = hosting or _lobby.place == &"pick"
	pick_button.text = "ROOM_CITY" if hosting else "ROOM_PICK"
	pick_button.theme_type_variation = &"PrimaryButton" if many else &""
	leave_button.text = "ROOM_CLOSE" if hosting else "ROOM_LEAVE"
	if hosting:
		_title.show_text("ROOM_MINE")
		status.show_text("ROOM_READY" if many else "ROOM_ALONE")
	else:
		var host: GameLobby.Member = _lobby.find(1)
		_title.show_text("ROOM_OF", [WhoCard.called(host.who if host != null else 0)])
		status.show_text("ROOM_WAIT_CITY")
	_move_focus(had)


## Quando alguém entra, o foco sai de "Copiar" e vai para "Escolher a cidade".
func _move_focus(had: Control) -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and focused in [had, copy_button] and ui.dialog == null:
		main_focus().grab_focus()


func _process(_delta: float) -> void:
	if not _hosting():
		return
	# A Epic desfez a sala: o código some e ninguém mais entra.
	if ui.main.room_code() != "":
		_had_code = true
	elif _had_code:
		_had_code = false
		ui.main.leave_room()
		ui.room_ended(EosRoom.Failure.NONE, Session.Reason.DROPPED)


func _hosting() -> bool:
	return _lobby.is_open() and multiplayer.is_server()


func _pick() -> void:
	if _hosting():
		ui.main.open_place(&"pick")
	else:
		ui.go(&"pick")


func _show_cards() -> void:
	_seat_members()
	for old: Node in cards.get_children():
		cards.remove_child(old)
		old.queue_free()
	for seat: Dictionary in _seats:
		cards.add_child(_card(seat))


func _card(seat: Dictionary) -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column: VBoxContainer = UiKit.column(&"TightColumn")
	made.add_child(column)
	if seat.is_empty():
		made.theme_type_variation = &"CardEmpty"
		column.add_child(PixelIcon.new("vazio", CARD_ICON))
		column.add_child(UiLabel.new("ROOM_FREE", [], &"CardLabel"))
		column.add_child(UiLabel.new("ROOM_FREE_TEXT", [], &"SmallLabel"))
		return made
	var icon: String = "ok"
	var state: String = "ROOM_IN"
	var member: GameLobby.Member = _lobby.find(seat["id"])
	if seat["gone"]:
		icon = "erro"
		state = "ROOM_GONE"
	elif not member.ready:
		icon = "relogio"
		state = "ROOM_ENTERING"
	elif member == _lobby.me():
		state = "ROOM_YOU"
	elif member.id == 1:
		state = "ROOM_OWNER"
	made.theme_type_variation = &"CardGone" if seat["gone"] else &"Card"
	column.add_child(PixelIcon.new(icon, CARD_ICON))
	column.add_child(UiLabel.new(WhoCard.NAMES[seat["who"]], [], &"CardLabel"))
	column.add_child(UiLabel.new(state, [], &"SmallLabel"))
	return made


## Cada um fica na sua vaga; quem entra ocupa uma livre antes da de quem caiu.
func _seat_members() -> void:
	for seat: Dictionary in _seats:
		if not seat.is_empty():
			seat["gone"] = _lobby.find(seat["id"]) == null
	for member: GameLobby.Member in _lobby.members:
		var at: int = _seat_of(member.id)
		if at >= 0:
			_seats[at] = {"id": member.id, "who": member.who, "gone": false}


func _seat_of(id: int) -> int:
	for wanted: Callable in [
		func(seat: Dictionary) -> bool: return seat.get("id", 0) == id,
		func(seat: Dictionary) -> bool: return seat.is_empty(),
		func(seat: Dictionary) -> bool: return seat.get("gone", false),
	]:
		var at: int = _seats.find_custom(wanted)
		if at >= 0:
			return at
	return -1
