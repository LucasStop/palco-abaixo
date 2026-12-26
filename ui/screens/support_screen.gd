class_name SupportScreen
extends UiScreen

## T10: abre o formulário de suporte no navegador. Só o jogo e a versão vão junto.

const FORM: String = "tally.so/r/OQ0x98"
const WIDTH: float = 1000.0

## Os testes trocam, para não abrir o navegador nem mexer no que a pessoa copiou.
static var opener: Callable = OS.shell_open
static var copier: Callable = DisplayServer.clipboard_set

var copy_button: Button
var back_button: Button
var retry_button: Button
var opened: UiLabel
var failed: Notice


static func address() -> String:
	var version: String = ProjectSettings.get_setting("application/config/version")
	return "https://%s?game=stage-down&version=%s" % [FORM, version.uri_encode()]


func build() -> void:
	var inside: VBoxContainer = UiKit.panel(self, WIDTH)
	inside.add_child(_left(UiLabel.new("HELP_TITLE", [], &"TitleLabel")))
	opened = _left(UiLabel.new("HELP_OPENED"))
	inside.add_child(opened)
	failed = Notice.new(Notice.Kind.WARNING, "HELP_FAILED")
	inside.add_child(failed)
	var line: HFlowContainer = HFlowContainer.new()
	inside.add_child(line)
	var tag: PanelContainer = PanelContainer.new()
	tag.theme_type_variation = &"Tag"
	tag.add_child(UiKit.one_line("", [FORM]))
	line.add_child(tag)
	copy_button = UiKit.button("HELP_COPY", _copy)
	line.add_child(copy_button)
	inside.add_child(_left(UiLabel.new("HELP_PRIVACY", [], &"MutedLabel")))
	var actions: HFlowContainer = HFlowContainer.new()
	inside.add_child(actions)
	back_button = UiKit.button("COMMON_BACK", leave, &"PrimaryButton")
	actions.add_child(back_button)
	retry_button = UiKit.button("HELP_RETRY", _open)
	actions.add_child(retry_button)
	_open()


func main_focus() -> Control:
	return copy_button if failed.visible else back_button


func back() -> bool:
	leave()
	return true


func leave() -> void:
	PauseDialog.leave_to(ui, data)


func _open() -> void:
	var worked: bool = opener.call(address()) == OK
	opened.visible = worked
	failed.visible = not worked
	retry_button.visible = not worked
	back_button.theme_type_variation = &"PrimaryButton" if worked else &""
	main_focus().grab_focus()


func _copy() -> void:
	copier.call(address())
	copy_button.text = "HELP_COPIED"


func _left(label: UiLabel) -> UiLabel:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label
