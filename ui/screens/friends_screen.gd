class_name FriendsScreen
extends UiScreen

## T04: criar uma sala ou entrar numa, a espera pela resposta e o erro, que fica no
## próprio formulário. A sala aberta é outra tela, que o `Main` abre.

const WIDTH: float = 1040.0
const WAIT_WIDTH: float = 900.0
const SIDE_WIDTH: float = 380.0
const LETTERS_IN_LINE: int = 11
const LETTER_SIZE: Vector2 = Vector2(66, 58)
## Cabe o código colado com espaços.
const FIELD_LENGTH: int = 11
const FAILURES: Dictionary[EosRoom.Failure, String] = {
	EosRoom.Failure.NO_ADDON: "ROOM_ERROR_ADDON",
	EosRoom.Failure.NO_CREDENTIALS: "ROOM_ERROR_ADDON",
	EosRoom.Failure.NO_INTERNET: "ROOM_ERROR_INTERNET",
	EosRoom.Failure.WRONG_CODE: "ROOM_ERROR_CODE",
	EosRoom.Failure.ROOM_FULL: "ROOM_ERROR_FULL",
	EosRoom.Failure.OLD_VERSION: "ROOM_ERROR_VERSION",
	EosRoom.Failure.SAME_PLAYER: "ROOM_ERROR_SAME",
	EosRoom.Failure.BUSY: "ROOM_ERROR_BUSY",
	EosRoom.Failure.CANCELED: "ROOM_ERROR_TIMEOUT",
	EosRoom.Failure.SERVICE: "ROOM_ERROR_SERVICE",
}

## Vazia sem erro.
var error_key: String = ""
var waiting: bool = false
var field: LineEdit
var create_button: Button
var join_button: Button
var cancel_button: Button
## Letras do código na tela, para quem só tem o controle.
var letters: GridContainer
var erase_button: Button

var _code: String = ""
var _joining: bool = false
var _box: Control


func build() -> void:
	LastDevice.changed.connect(_show_letters.unbind(1))
	_render()
	if data.get("create", false):
		create()


func main_focus() -> Control:
	if waiting:
		return cancel_button
	if error_key == "" or not _joining:
		return create_button
	return letters.get_child(0) if letters.visible else field


func back() -> bool:
	if waiting:
		cancel()
	else:
		ui.go(&"menu")
	return true


func create() -> void:
	_wait(false)
	ui.main.create_room()


func join() -> void:
	if EosRoom.normalize_code(_code) == "":
		field.grab_focus()
		return
	_wait(true)
	ui.main.join_room(_code)


func cancel() -> void:
	waiting = false
	ui.main.leave_room()
	_show_state()


func handle_end(failure: EosRoom.Failure, reason: Session.Reason) -> bool:
	if not waiting:
		return false
	waiting = false
	error_key = "ROOM_ERROR_TIMEOUT"
	if failure != EosRoom.Failure.NONE:
		error_key = FAILURES[failure]
	elif reason == Session.Reason.REFUSED:
		error_key = "ROOM_ERROR_FULL"
	_show_state()
	return true


## A espera vem antes do pedido: a falha pode sair de dentro da própria chamada.
func _wait(joining: bool) -> void:
	_joining = joining
	error_key = ""
	waiting = true
	_show_state()


func _show_state() -> void:
	_render()
	if ui.dialog == null:
		main_focus().grab_focus()


func _render() -> void:
	if _box != null:
		remove_child(_box)
		_box.queue_free()
	_box = Control.new()
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	if waiting:
		_render_wait()
	else:
		_render_form()


func _render_wait() -> void:
	var inside: VBoxContainer = UiKit.panel(_box, WAIT_WIDTH)
	var line: HFlowContainer = UiKit.row()
	inside.add_child(line)
	line.add_child(Spinner.new())
	var title: String = "ROOM_JOINING_TITLE" if _joining else "ROOM_CREATING_TITLE"
	line.add_child(UiKit.one_line(title, [], &"TitleLabel"))
	inside.add_child(UiLabel.new("ROOM_WAIT_TEXT"))
	# O login anônimo da Epic fica guardado nas Chaves do sistema.
	if OS.get_name() == "macOS":
		inside.add_child(UiLabel.new("ROOM_WAIT_MAC", [], &"MutedLabel"))
	cancel_button = UiKit.button("COMMON_CANCEL", cancel)
	cancel_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	inside.add_child(cancel_button)


func _render_form() -> void:
	var inside: VBoxContainer = UiKit.panel(_box, WIDTH)
	inside.add_child(_left("MENU_FRIENDS", &"TitleLabel"))
	var sides: HBoxContainer = HBoxContainer.new()
	sides.add_theme_constant_override("separation", 32)
	inside.add_child(sides)
	var making: VBoxContainer = _side(sides)
	making.add_child(_left("ROOM_CREATE", &"HeadingLabel"))
	var text: UiLabel = _left("ROOM_CREATE_TEXT")
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	making.add_child(text)
	create_button = UiKit.button("ROOM_CREATE_BUTTON", create, &"PrimaryButton")
	making.add_child(create_button)
	var entering: VBoxContainer = _side(sides)
	entering.add_child(_left("ROOM_JOIN", &"HeadingLabel"))
	entering.add_child(_left("ROOM_CODE_LABEL"))
	_add_field(entering)
	join_button = UiKit.button("ROOM_JOIN_BUTTON", join)
	join_button.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	entering.add_child(join_button)
	letters = GridContainer.new()
	letters.columns = LETTERS_IN_LINE
	inside.add_child(letters)
	for letter: String in EosRoom.ALPHABET:
		var made: Button = UiKit.button(letter, _add_letter.bind(letter))
		made.custom_minimum_size = LETTER_SIZE
		letters.add_child(made)
	if error_key != "":
		inside.add_child(Notice.new(Notice.Kind.ERROR, error_key))
	var back_button: Button = UiKit.button("COMMON_BACK", back)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	inside.add_child(back_button)
	_show_letters()


func _add_field(parent: VBoxContainer) -> void:
	var line: HBoxContainer = HBoxContainer.new()
	parent.add_child(line)
	field = UiKit.text_field()
	var wrong: bool = error_key == "ROOM_ERROR_CODE"
	field.theme_type_variation = &"CodeErrorLineEdit" if wrong else &"CodeLineEdit"
	field.max_length = FIELD_LENGTH
	field.text = _code
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.text_changed.connect(_on_typed)
	field.text_submitted.connect(join.unbind(1))
	line.add_child(field)
	erase_button = UiKit.button("ROOM_CODE_ERASE", _erase)
	line.add_child(erase_button)


func _side(parent: HBoxContainer) -> VBoxContainer:
	var made: VBoxContainer = UiKit.column()
	made.custom_minimum_size.x = SIDE_WIDTH
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(made)
	return made


func _left(key: String, variation: StringName = &"") -> UiLabel:
	var made: UiLabel = UiLabel.new(key, [], variation)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return made


func _show_letters() -> void:
	# A tela trocada ainda ouve até o fim do quadro.
	if waiting or not is_inside_tree():
		return
	var pad: bool = LastDevice.last_used != InputDevice.Kind.KEYBOARD
	var focused: Control = get_viewport().gui_get_focus_owner()
	var lost: bool = focused == erase_button
	lost = lost or (focused != null and letters.is_ancestor_of(focused))
	letters.visible = pad
	erase_button.visible = pad
	if not pad and lost:
		field.grab_focus()


## Completo o código, o foco vai para o botão de entrar.
func _add_letter(letter: String) -> void:
	if _code.length() < EosRoom.CODE_LENGTH:
		_code += letter
		field.text = _code
	if _code.length() == EosRoom.CODE_LENGTH:
		join_button.grab_focus()


func _erase() -> void:
	_code = _code.left(-1)
	field.text = _code


func _on_typed(text: String) -> void:
	_code = text.to_upper()
	if _code != text:
		var caret: int = field.caret_column
		field.text = _code
		field.caret_column = caret
