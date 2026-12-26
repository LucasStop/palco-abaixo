class_name Interface
extends CanvasLayer

## Única dona de qual tela e qual diálogo estão abertos. `main` é guardado como
## `Node` para que um dublê sirva no lugar do `Main` nos testes e nas capturas.
## As telas são desenhadas para 1080 linhas e a raiz inteira é escalada; o
## `stretch` da janela fica como está, porque o `PixelView` depende do tamanho dela.

const THEME: Theme = preload("res://ui/theme.tres")
const DESIGN_HEIGHT: float = 1080.0
## Largura mínima que o desenho precisa: janela estreita encolhe tudo.
const DESIGN_WIDTH: float = 1440.0
## Uma linha por tela.
const SCREENS: Dictionary[StringName, String] = {
	&"license": "res://ui/screens/license_screen.gd",
	&"menu": "res://ui/screens/menu_screen.gd",
	&"friends": "res://ui/screens/friends_screen.gd",
	&"room": "res://ui/screens/room_screen.gd",
	&"map": "res://ui/screens/map_screen.gd",
	&"pick": "res://ui/screens/pick_screen.gd",
	&"before": "res://ui/screens/scene_screen.gd",
	&"hud": "res://ui/screens/hud_screen.gd",
	&"options": "res://ui/screens/options_screen.gd",
	&"read": "res://ui/screens/read_screen.gd",
	&"support": "res://ui/screens/support_screen.gd",
	&"result": "res://ui/screens/result_screen.gd",
	&"after": "res://ui/screens/scene_screen.gd",
}
## Teto do texto dos cartões, que não têm para onde crescer.
const CARD_TEXT_MAX: float = 1.1
const ENTER_SECONDS: float = 0.2
const ENTER_OFFSET: float = 24.0

var main: Node
var screen: UiScreen
var screen_id: StringName = &""
var dialog: UiDialog

var _menu: bool
var _root: Control = Control.new()
var _options: Options = Options.current
var _scale: float = 0.0
var _return_focus: Control


func _init(game: Node, menu: bool) -> void:
	main = game
	_menu = menu
	name = "Interface"
	layer = 1


func _ready() -> void:
	TranslationServer.set_locale("pt_BR")
	_add_pad_actions()
	add_child(UiSound.new())
	_root.name = "Root"
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_apply_options()
	_options.changed.connect(_apply_options)
	get_window().size_changed.connect(_fit)
	_fit()
	if _menu:
		go(&"menu" if _options.license == LicenseScreen.VERSION else &"license")


func _exit_tree() -> void:
	_options.changed.disconnect(_apply_options)
	get_window().size_changed.disconnect(_fit)
	PlayerInput.blocked = false
	get_window().oversampling_override = 0.0


## Quanto a interface desenhada para 1080 linhas é ampliada nesta janela.
static func scale_for(window: Vector2i) -> float:
	return minf(window.y / DESIGN_HEIGHT, window.x / DESIGN_WIDTH)


## Cópia do tema com o texto maior. Parte sempre do original, para não acumular.
static func theme_for(text_scale: float) -> Theme:
	var scaled: Theme = THEME.duplicate()
	scaled.default_font_size = roundi(THEME.default_font_size * text_scale)
	for type: String in THEME.get_font_size_type_list():
		for item: String in THEME.get_font_size_list(type):
			var size: int = THEME.get_font_size(item, type)
			var by: float = minf(text_scale, CARD_TEXT_MAX) if type == "CardLabel" else text_scale
			scaled.set_font_size(item, type, roundi(size * by))
	return scaled


## Troca a tela aberta. Falso, sem mudar nada, se ela ainda não existe.
func go(id: StringName, data: Dictionary = {}) -> bool:
	if not SCREENS.has(id):
		return false
	close()
	screen_id = id
	screen = (load(SCREENS[id]) as GDScript).new()
	screen.ui = self
	screen.data = data
	_root.add_child(screen)
	screen.build()
	_hold_game()
	_enter(screen)
	_focus_main()
	return true


## Fecha a tela e o diálogo.
func close() -> void:
	close_dialog()
	if screen != null:
		_drop(screen)
		screen = null
	screen_id = &""
	_hold_game()


## Sobre a tela aberta, que fica sem foco e sem mouse até o diálogo fechar.
func show_dialog(box: UiDialog) -> void:
	close_dialog()
	_return_focus = get_viewport().gui_get_focus_owner()
	_block_screen(true)
	dialog = box
	dialog.ui = self
	_root.add_child(dialog)
	_hold_game()
	_enter(dialog)
	_focus_main()


func close_dialog() -> void:
	if dialog == null:
		return
	_drop(dialog)
	dialog = null
	_hold_game()
	_block_screen(false)
	if is_instance_valid(_return_focus) and _return_focus.is_visible_in_tree():
		_return_focus.grab_focus()
	else:
		_focus_main()


## T11: a sala acabou ou não abriu. O formulário mostra o próprio erro; de qualquer
## outra tela, volta ao menu com o aviso.
func room_ended(failure: EosRoom.Failure, reason: Session.Reason) -> void:
	if screen != null and screen.handle_end(failure, reason):
		return
	go(&"menu")
	var kind: String = "HOST" if reason == Session.Reason.HOST_LEFT else "DROP"
	var box: UiDialog = UiDialog.new("ENDED_%s_TITLE" % kind, "ENDED_%s_TEXT" % kind)
	box.add_action("ENDED_NEW", go.bind(&"friends", {"create": true}), &"PrimaryButton")
	box.add_action("ENDED_MENU")
	show_dialog(box)


## Com tela ou diálogo por cima, o personagem para. Sozinho, a fase para junto.
func _hold_game() -> void:
	PlayerInput.blocked = dialog != null or (screen != null and screen_id != &"hud")
	main.call(&"hold", PlayerInput.blocked)


## Esc ou B. Falso quando não há o que voltar, e o evento segue para o jogo.
func back() -> bool:
	if dialog != null:
		dialog.back()
		return true
	return screen != null and screen.back()


func _input(event: InputEvent) -> void:
	# Um clique no vazio solta o foco: a primeira direção o devolve.
	if get_viewport().gui_get_focus_owner() != null or (screen == null and dialog == null):
		return
	for action: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_accept"]:
		if event.is_action_pressed(action):
			# No HUD não há o que focar, e a direção segue para o jogo.
			if _focus_main():
				get_viewport().set_input_as_handled()
			return


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and back():
		UiSound.ring(&"back")
		get_viewport().set_input_as_handled()


## A Godot só dá direção ao controle nas ações `ui_*`: falta confirmar e voltar.
func _add_pad_actions() -> void:
	var buttons: Dictionary[StringName, JoyButton] = {
		&"ui_accept": JOY_BUTTON_A, &"ui_cancel": JOY_BUTTON_B
	}
	for action: StringName in buttons:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.device = Controls.ANY_GAMEPAD
		event.button_index = buttons[action]
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)


func _fit() -> void:
	var window: Vector2i = get_window().size
	# Minimizada, a janela pode não ter tamanho.
	if window.x <= 0 or window.y <= 0:
		return
	_scale = scale_for(window)
	_root.scale = Vector2(_scale, _scale)
	_root.size = Vector2(window) / _scale
	# Sem isto as letras seriam desenhadas no tamanho de 1080 e depois esticadas.
	get_window().oversampling_override = _scale


func _apply_options() -> void:
	_root.theme = theme_for(_options.text_scale)


func _enter(control: Control) -> void:
	if _options.reduce_motion:
		return
	control.modulate.a = 0.0
	control.position.y = ENTER_OFFSET
	var tween: Tween = control.create_tween().set_parallel()
	tween.tween_property(control, "modulate:a", 1.0, ENTER_SECONDS)
	tween.tween_property(control, "position:y", 0.0, ENTER_SECONDS)


func _drop(control: Control) -> void:
	_root.remove_child(control)
	control.queue_free()


func _block_screen(blocked: bool) -> void:
	if screen == null:
		return
	var inherit: Control.FocusBehaviorRecursive = Control.FOCUS_BEHAVIOR_INHERITED
	screen.focus_behavior_recursive = (Control.FOCUS_BEHAVIOR_DISABLED if blocked else inherit)


func _focus_main() -> bool:
	var target: Control = null
	if dialog != null:
		target = dialog.main_focus()
	elif screen != null:
		target = screen.main_focus()
	if target != null:
		target.grab_focus()
	return target != null
