class_name PauseDialog
extends UiDialog

## T09: pausa e confirmação da saída. Sozinho a fase para; em grupo ela segue.


func _init(online: bool) -> void:
	var kind: String = "ONLINE" if online else "ALONE"
	super("PAUSE_TITLE_" + kind, "PAUSE_BODY_" + kind, [], Notice.Kind.INFO)


## Estreito, sem ícone e com os botões um embaixo do outro.
func _build(title_key: String, body_key: String, args: Array, _kind: Notice.Kind) -> void:
	var inside: VBoxContainer = UiKit.panel(self, UiKit.PAUSE_WIDTH, &"DialogPanel")
	title = UiLabel.new(title_key, [], &"TitleLabel")
	inside.add_child(title)
	body = UiLabel.new(body_key, args)
	inside.add_child(body)
	_actions = UiKit.column()
	inside.add_child(_actions)


static func open(ui: Interface) -> void:
	var box: PauseDialog = PauseDialog.new(ui.main.session != null)
	box.add_action("HUD_RESUME", Callable(), &"PrimaryButton")
	box.add_action("PAUSE_LEAVE", ask_leave.bind(ui), &"DangerButton")
	ui.show_dialog(box)


## O que acontece com os outros muda com quem sai.
static func ask_leave(ui: Interface) -> void:
	var body_key: String = "LEAVE_ALONE"
	if ui.main.session != null:
		body_key = "LEAVE_HOST" if ui.multiplayer.is_server() else "LEAVE_GUEST"
	var box: UiDialog = UiDialog.new("LEAVE_TITLE", body_key, [], Notice.Kind.WARNING)
	box.add_action("HUD_STAY", Callable(), &"PrimaryButton")
	box.add_action("PAUSE_LEAVE", ui.main.leave_level, &"DangerButton")
	ui.show_dialog(box)
