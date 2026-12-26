class_name OptionsScreen
extends UiScreen

## T08: opções e controles. Tudo vale e é gravado na hora. Abre do menu ou, com
## `data.paused`, da pausa, para onde o Voltar leva. `data.tab` é a aba de entrada.

const WIDTH: float = 1500.0
const TABS: Array = [
	["sound", "OPT_TAB_SOUND"],
	["game", "OPT_TAB_GAME"],
	["keyboard", "OPT_TAB_KEYBOARD"],
	["pad", "OPT_TAB_PAD"],
	["about", "OPT_TAB_ABOUT"],
]
const SIZE_ITEMS: Array = [[1.0, "100%"], [1.25, "125%"], [1.5, "150%"]]
const SWITCH_ITEMS: Array = [[true, "COMMON_ON"], [false, "COMMON_OFF"]]
const GRAB_ITEMS: Array = [[false, "OPT_GRAB_TAP"], [true, "OPT_GRAB_HOLD"]]
const VOLUMES: Dictionary[StringName, String] = {
	&"volume_master": "OPT_VOL_ALL",
	&"volume_sfx": "OPT_VOL_FX",
	&"volume_music": "OPT_VOL_MUSIC",
}
## Na ordem das linhas, em duas colunas.
const ACTIONS: Dictionary[StringName, String] = {
	&"up": "ACTION_UP",
	&"down": "ACTION_DOWN",
	&"left": "ACTION_LEFT",
	&"right": "ACTION_RIGHT",
	&"jump": "ACTION_JUMP",
	&"act": "ACTION_ACT",
	&"skill": "ACTION_SKILL",
	&"push": "ACTION_PUSH",
	&"point": "ACTION_POINT",
	&"pause": "ACTION_PAUSE",
}

var tabs: Segmented
var back_button: Button
var restore_button: Button
var swap_button: Button
var cancel_button: Button
## Botão da linha de cada ação, na aba do teclado ou na do controle.
var keys: Dictionary[StringName, Button] = {}
var notice: Notice
## Ação esperando a tecla nova; vazio quando não está ouvindo.
var listening: StringName = &""
## Ação que já usa a entrada escolhida; vazio sem conflito.
var conflict: StringName = &""

var _inside: VBoxContainer
var _scroll: ScrollContainer = ScrollContainer.new()
var _body: VBoxContainer = UiKit.column()
var _notices: VBoxContainer = UiKit.column()
## Se as linhas são as do controle.
var _pad: bool = false
var _edited: StringName = &""
var _chosen: InputEvent
## Entrada já usada pela escuta e ainda segurada: a repetição dela não navega.
var _held: String = ""


func build() -> void:
	var options: Options = Options.current
	# Quem pôs em tela cheia pelo sistema não pode ser tirado de lá por um volume.
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	options.fullscreen = (
		mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)
	add_child(Bunting.new())
	_inside = UiKit.panel(self, WIDTH)
	var head: HBoxContainer = HBoxContainer.new()
	_inside.add_child(head)
	var title: UiLabel = UiKit.one_line("OPT_TITLE", [], &"TitleLabel")
	head.add_child(title)
	tabs = _segmented(TABS, data.get("tab", "sound"))
	tabs.chosen.connect(show_tab)
	head.add_child(tabs)
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_inside.add_child(_scroll)
	var room: MarginContainer = MarginContainer.new()
	room.theme_type_variation = &"FocusMargin"
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(room)
	room.add_child(_body)
	_inside.add_child(_notices)
	_add_buttons()
	_inside.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	room.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
	resized.connect(_fit, CONNECT_DEFERRED)
	show_tab(tabs.value)


func main_focus() -> Control:
	return swap_button if conflict != &"" else back_button


func back() -> bool:
	if conflict != &"":
		cancel_conflict()
	else:
		leave()
	return true


func leave() -> void:
	PauseDialog.leave_to(ui, data)


func show_tab(tab: String) -> void:
	_end_listening()
	for child: Node in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	keys.clear()
	_scroll.scroll_vertical = 0
	match tab:
		"sound":
			_build_sound()
		"game":
			_build_game()
		"about":
			_build_about()
		_:
			_pad = tab == "pad"
			_build_keys()
	_refresh()


func listen(action: StringName) -> void:
	_end_listening()
	listening = action
	_edited = action
	_refresh()


func swap_conflict() -> void:
	if Controls.rebind(_edited, _chosen, true) == &"":
		conflict = &""
		_commit()
		_after_conflict()


func cancel_conflict() -> void:
	conflict = &""
	_after_conflict()


## Só o lado que está na tela: o outro fica como o jogador deixou.
func restore() -> void:
	_end_listening()
	for action: StringName in Controls.KEYS:
		Controls.assign(action, _pad, Controls.default_codes(action, _pad))
	_commit()
	_refresh()
	_show_notice(Notice.Kind.INFO, "OPT_RESTORED")


## Ouvindo, nada passa adiante: a tecla apertada não navega nem fecha a tela.
## Roda antes da `Interface`, dos botões e do `LastDevice`.
func _input(event: InputEvent) -> void:
	var code: String = Controls.code_of(event)
	if _held != "" and code == _held:
		if not event.is_pressed():
			_held = ""
		get_viewport().set_input_as_handled()
		return
	if listening == &"":
		return
	if not (
		event is InputEventKey
		or event is InputEventMouseButton
		or event is InputEventJoypadButton
		or event is InputEventJoypadMotion
	):
		return
	get_viewport().set_input_as_handled()
	# Só o apertar escolhe: soltar o botão que abriu a escuta não conta.
	if event is InputEventJoypadMotion or not event.is_pressed() or event.is_echo():
		return
	if _cancels(event):
		_held = code
		_end_listening()
		_refresh()
	elif (event is InputEventJoypadButton) == _pad and Controls.event_of(code) != null:
		_held = code
		_choose(event)


## Esc sempre; no controle, Start (e B quando se espera uma tecla).
func _cancels(event: InputEvent) -> bool:
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	if button != null:
		return (
			button.button_index == JOY_BUTTON_START
			or (not _pad and button.button_index == JOY_BUTTON_B)
		)
	return Controls.code_of(event) == "key:%d" % KEY_ESCAPE


func _choose(event: InputEvent) -> void:
	_chosen = event
	listening = &""
	conflict = Controls.rebind(_edited, event)
	if conflict == &"":
		_commit()
	_refresh()
	if conflict != &"":
		swap_button.grab_focus()


func _end_listening() -> void:
	listening = &""
	conflict = &""


func _after_conflict() -> void:
	_refresh()
	keys[_edited].grab_focus()


## Aplica, grava e avisa quem desenha a tecla (`Prompt` e a `Interface`).
func _commit() -> void:
	Options.current.apply()
	Options.current.save()


func _set_option(value: Variant, option: StringName) -> void:
	Options.current.set(option, value)
	_commit()


func _add_buttons() -> void:
	var line: HFlowContainer = HFlowContainer.new()
	_inside.add_child(line)
	back_button = UiKit.button("COMMON_BACK", leave, &"PrimaryButton")
	restore_button = UiKit.button("OPT_RESTORE", restore)
	swap_button = UiKit.button("OPT_SWAP", swap_conflict, &"PrimaryButton")
	cancel_button = UiKit.button("COMMON_CANCEL", cancel_conflict)
	for made: Button in [back_button, restore_button, swap_button, cancel_button]:
		line.add_child(made)


func _build_sound() -> void:
	for option: StringName in VOLUMES:
		_add_volume(option, VOLUMES[option])
	_add_choice("OPT_CAPTIONS", &"captions", SWITCH_ITEMS)


func _build_game() -> void:
	_add_choice("OPT_TEXT_SIZE", &"text_scale", SIZE_ITEMS)
	_add_choice("OPT_REDUCE", &"reduce_motion", SWITCH_ITEMS)
	_add_choice("OPT_FULL", &"fullscreen", SWITCH_ITEMS)
	_add_choice("OPT_GRAB", &"hold_grab", GRAB_ITEMS)


func _build_about() -> void:
	var version: String = ProjectSettings.get_setting("application/config/version")
	_body.add_child(_left(UiLabel.new("OPT_ABOUT_NAME", [version], &"HeadingLabel")))
	_body.add_child(_left(UiLabel.new("OPT_ABOUT")))
	var line: HFlowContainer = HFlowContainer.new()
	_body.add_child(line)
	for file: String in ReadScreen.FILES:
		line.add_child(UiKit.button(ReadScreen.FILES[file], _read.bind(file)))


func _read(file: String) -> void:
	ui.go(&"read", {"file": file, "paused": data.get("paused", false)})


func _build_keys() -> void:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.theme_type_variation = &"KeyGrid"
	_body.add_child(grid)
	if _pad:
		# O analógico não se troca: a linha só informa.
		var stick: HBoxContainer = _add_line(grid, "OPT_WALK")
		stick.add_child(_key_box(Prompt.new(&"left", UiKit.ICON_LARGE, true)))
	for action: StringName in ACTIONS:
		if _pad and Controls.STICK.has(action):
			continue
		var made: Button = UiKit.button("", listen.bind(action))
		# Só com o ícone o botão não teria altura de linha.
		made.custom_minimum_size = Vector2(UiKit.KEY_WIDTH, UiKit.KEY_HEIGHT)
		_add_line(grid, ACTIONS[action]).add_child(made)
		var box: CenterContainer = _key_box(Prompt.new(action, UiKit.ICON_LARGE, true))
		box.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		made.add_child(box)
		keys[action] = made


func _key_box(prompt: Prompt) -> CenterContainer:
	var box: CenterContainer = CenterContainer.new()
	box.custom_minimum_size = Vector2(UiKit.KEY_WIDTH, UiKit.KEY_HEIGHT)
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(prompt)
	return box


func _add_line(parent: Control, key: String) -> HBoxContainer:
	var line: HBoxContainer = HBoxContainer.new()
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_left(UiLabel.new(key)))
	parent.add_child(line)
	return line


func _add_choice(key: String, option: StringName, items: Array) -> void:
	var choice: Segmented = _segmented(items, Options.current.get(option))
	choice.name = option
	choice.chosen.connect(_set_option.bind(option))
	_add_line(_body, key).add_child(choice)


## Encostado à direita e largo o bastante para não empilhar os botões.
func _segmented(items: Array, current: Variant) -> Segmented:
	var choice: Segmented = Segmented.new(items, current)
	choice.alignment = FlowContainer.ALIGNMENT_END
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return choice


func _add_volume(option: StringName, key: String) -> void:
	var line: HBoxContainer = _add_line(_body, key)
	var slider: HSlider = HSlider.new()
	slider.name = option
	slider.step = 10
	slider.value = roundf(float(Options.current.get(option)) * 100.0)
	slider.custom_minimum_size.x = UiKit.SLIDER_WIDTH
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(slider)
	var shown: UiLabel = UiLabel.new("", ["%d%%" % slider.value])
	shown.autowrap_mode = TextServer.AUTOWRAP_OFF
	shown.custom_minimum_size.x = UiKit.PERCENT_WIDTH
	line.add_child(shown)
	slider.value_changed.connect(
		func(value: float) -> void:
			shown.show_text("", ["%d%%" % value])
			_set_option(value / 100.0, option)
	)
	# A Godot não desenha foco no controle deslizante.
	slider.focus_entered.connect(slider.queue_redraw)
	slider.focus_exited.connect(slider.queue_redraw)
	slider.draw.connect(
		func() -> void:
			if slider.has_focus():
				var ring: StyleBox = slider.get_theme_stylebox(&"focus", &"Button")
				slider.draw_style_box(ring, Rect2(Vector2.ZERO, slider.size))
	)


func _left(label: UiLabel) -> UiLabel:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


## Põe na tela o estado da aba de teclas sem refazer as linhas, que têm o foco.
func _refresh() -> void:
	_clear_notice()
	for action: StringName in keys:
		_refresh_row(action)
	back_button.visible = conflict == &""
	restore_button.visible = not keys.is_empty() and conflict == &""
	swap_button.visible = conflict != &""
	cancel_button.visible = conflict != &""
	if listening != &"":
		var help: String = "OPT_LISTEN_HELP_PAD" if _pad else "OPT_LISTEN_HELP"
		_show_notice(Notice.Kind.INFO, help, [Prompt.start_name(LastDevice.last_pad)])
	elif conflict != &"":
		var other: String = tr(ACTIONS[conflict])
		if _pad:
			_show_notice(Notice.Kind.ERROR, "OPT_CONFLICT_PAD", [other])
		else:
			var key: String = tr(Prompt.name_for(Controls.code_of(_chosen)))
			_show_notice(Notice.Kind.ERROR, "OPT_CONFLICT", [key, other])


func _refresh_row(action: StringName) -> void:
	var button: Button = keys[action]
	var clash: bool = conflict != &"" and (action == _edited or action == conflict)
	# A linha editada mostra o que o jogador pediu, ainda não gravado.
	var asked: String = Controls.code_of(_chosen) if clash and action == _edited else ""
	var prompt: Prompt = button.get_child(0).get_child(0)
	prompt.preview = asked
	prompt.visible = _pad and action != listening
	prompt.refresh()
	button.text = ""
	button.theme_type_variation = &"DangerButton" if clash else &""
	if action == listening:
		button.theme_type_variation = &"ListeningButton"
		button.text = "OPT_LISTENING_PAD" if _pad else "OPT_LISTENING"
	elif not _pad:
		button.text = Prompt.name_for(asked if asked else Controls.codes_of(action, false)[0])


func _show_notice(kind: Notice.Kind, key: String, args: Array = []) -> void:
	_clear_notice()
	notice = Notice.new(kind, key, args)
	_notices.add_child(notice)
	_notices.visible = true


func _clear_notice() -> void:
	if notice != null:
		_notices.remove_child(notice)
		notice.queue_free()
		notice = null
	_notices.visible = false


## A rolagem fica com a altura do conteúdo, até o que sobra da tela.
func _fit() -> void:
	var margin: Control = _inside.get_parent().get_parent().get_parent()
	var content: float = (_scroll.get_child(0) as Control).get_combined_minimum_size().y
	var chrome: float = margin.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = minf(content, maxf(size.y - chrome, 0.0))
