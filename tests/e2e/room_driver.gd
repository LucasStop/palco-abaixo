extends Node

## Uma das três pessoas do `rooms.sh`: vai do menu à sala, à fase e de volta pela
## interface de verdade, só com botões, sobre ENet. `host` usa o teclado; `guest` e
## `late`, o controle. `epic_host` e `epic_guest` são o caminho curto do `online.py rooms`,
## pela Epic, com o código em `--room=`. Sai com 1 no primeiro passo que não acontecer.

const STEP_SECONDS: float = 30.0

var _main: Main
var _ui: Interface
var _role: String = ""
var _pad: bool = false
var _code: String = Main.ENET_CODE


func _ready() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--role="):
			_role = argument.get_slice("=", 1)
		elif argument.begins_with("--room="):
			_code = argument.get_slice("=", 1)
	_pad = not _role.ends_with("host")
	# Nunca ler nem gravar as opções e o progresso de quem joga.
	Options.path = ""
	ProgressFile.path = ""
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	add_child(_main)
	_ui = _main.ui
	# Sem janela de verdade, a Godot começa com 64 x 64.
	get_window().size = Vector2i(1440, 1080)
	Options.current.license = LicenseScreen.VERSION
	Options.current.reduce_motion = true
	_ui.go(&"menu")
	await call("_" + _role)
	# A Epic só apaga a sala se o jogo esperar.
	await _until("a sala fechada", func() -> bool: return not is_instance_valid(_main._closing))
	print("SALA %s ok" % _role)
	# A thread de áudio solta o último som só depois de a cena sair.
	_main.queue_free()
	await _wait(0.5)
	get_tree().quit()


func _host() -> void:
	await _open_friends()
	await _accept()
	await _at(&"room")
	print("SALA aberta")
	await _until("o convidado pronto", func() -> bool: return _main.lobby.count_ready() == 2)
	await _until("o foco em escolher", func() -> bool: return _focus() == _room().pick_button)
	await _accept()
	await _choose_city()
	await _until("a escolha do convidado", _main.can_start)
	await _go_to(_pick().start_button)
	await _accept()
	await _skip(&"before")
	await _at(&"hud")
	print("SALA fase 1")
	await _until("o lugar do convidado", func() -> bool: return _hud().pins.size() == 1)
	_check("aviso do lugar", _hud().notices.has(&"ping"))
	await _until("a terceira pessoa", func() -> bool: return _main.lobby.count_ready() == 3)
	_check("a fase segue com dois", _main.arena.players.size() == 2)
	await _wait(1.0)
	await _win()
	await _accept()
	await _skip(&"after")
	await _choose_city()
	print("SALA escolha 2")
	await _until("a escolha da terceira", _main.can_start)
	await _go_to(_pick().start_button)
	await _accept()
	await _skip(&"before")
	await _at(&"hud")
	_check("a fase 2 tem três", _main.arena.players.size() == 3)
	await _until("a saída da terceira", func() -> bool: return _hud().notices.has(&"left"))
	_check("a fase segue sem ela", _main.arena.players.size() == 2)
	await _wait(1.0)
	await _leave_level()
	# Outra sala, com a rede já usada uma vez.
	await _open_friends()
	await _accept()
	await _at(&"room")
	print("SALA aberta de novo")
	await _until("o convidado de volta", func() -> bool: return _main.lobby.count_ready() == 2)
	await _back()
	await _at(&"menu")


func _guest() -> void:
	await _open_friends()
	await _type_code("22222")
	await _accept()
	await _until("o erro", func() -> bool: return _friends().error_key == "ROOM_ERROR_CODE")
	await _go_to(_friends().erase_button)
	for letter: int in EosRoom.CODE_LENGTH:
		await _accept()
	await _join()
	await _at(&"pick")
	await _until("a escolha pedida", func() -> bool: return _pick()._waiting.key == "PICK_CONFIRM")
	await _accept()
	await _until("a escolha feita", func() -> bool: return _pick()._waiting.key == "PICK_WAIT")
	await _skip(&"before")
	await _at(&"hud")
	await _wait(1.0)
	await _press(KEY_NONE, JOY_BUTTON_DPAD_UP)
	await _until("o próprio lugar", func() -> bool: return _hud().pins.size() == 1)
	await _at(&"result")
	_check("só dá para sair", _focus() == (_ui.screen as ResultScreen).main_button)
	await _skip(&"after")
	await _at(&"pick")
	await _skip(&"before")
	await _at(&"hud")
	await _until("o fim da sala", func() -> bool: return _ui.dialog != null)
	_check("o aviso certo", _ui.dialog.title.key == "ENDED_HOST_TITLE")
	await _press(KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT)
	await _accept()
	_check("de volta ao menu", _ui.dialog == null and _ui.screen_id == &"menu")
	# A segunda sala só existe depois de quem cria sair da primeira.
	await _wait(4.0)
	await _open_friends()
	await _join()
	await _until("o fim da outra sala", func() -> bool: return _ui.dialog != null)


func _epic_host() -> void:
	await _open_friends()
	await _accept()
	await _at(&"room")
	print("E2E code %s" % _main.room_code())
	await _until("o convidado pronto", func() -> bool: return _main.lobby.count_ready() == 2)
	await _until("o foco em escolher", func() -> bool: return _focus() == _room().pick_button)
	await _accept()
	await _choose_city()
	await _until("a escolha do convidado", _main.can_start)
	await _go_to(_pick().start_button)
	await _accept()
	await _skip(&"before")
	await _at(&"hud")
	await _until("o lugar do convidado", func() -> bool: return _hud().pins.size() == 1)
	await _win()
	await _accept()
	await _skip(&"after")
	await _at(&"map")
	await _back()
	await _at(&"room")
	await _wait(2.0)
	await _back()
	await _at(&"menu")


func _epic_guest() -> void:
	await _open_friends()
	await _join()
	await _at(&"pick")
	await _accept()
	await _until("a escolha feita", func() -> bool: return _pick()._waiting.key == "PICK_WAIT")
	await _skip(&"before")
	await _at(&"hud")
	await _wait(1.0)
	await _press(KEY_NONE, JOY_BUTTON_DPAD_UP)
	await _at(&"result")
	await _skip(&"after")
	await _at(&"map")
	_check("só dá para sair", _focus() == (_ui.screen as MapScreen).leave_button)
	await _at(&"room")
	await _until("o fim da sala", func() -> bool: return _ui.dialog != null)
	_check("o aviso certo", _ui.dialog.title.key == "ENDED_HOST_TITLE")


## Chega no meio da fase, e pede a personagem que o convidado já tem.
func _late() -> void:
	await _open_friends()
	await _join()
	_check("a turma está jogando", _main.lobby.place == &"level")
	_check("sem fase aqui", _main.arena.players.is_empty())
	# Não jogou a fase, mas já está na sala: vê a cena e vota como os outros.
	await _skip(&"after")
	await _at(&"pick")
	var taken: Balance.Who = _main.lobby.members[1].who
	_check("cartão ocupado", _pick().cards[taken].disabled)
	_main.lobby.choose(taken)
	await _until("a recusa", func() -> bool: return _pick().note.visible)
	await _go_to(_pick().cards[_main.who])
	await _accept()
	await _skip(&"before")
	await _at(&"hud")
	_check("três na fase", _main.arena.players.size() == 3)
	await _wait(1.0)
	await _leave_level()


## A cidade em foco e, no painel, jogar.
func _choose_city() -> void:
	await _at(&"map")
	await _accept()
	await _accept()
	await _at(&"pick")


## Aceita pular; a cena só acaba quando todos aceitarem, antes do limite de tempo.
func _skip(which: StringName) -> void:
	await _at(which)
	var from: int = Time.get_ticks_msec()
	await _back()
	await _until("o fim da cena", func() -> bool: return _ui.screen_id != which)
	var spent: float = (Time.get_ticks_msec() - from) / 1000.0
	_check("a cena acabou pelos votos", spent < SceneScreen.SECONDS / 2.0)


func _open_friends() -> void:
	await _press(KEY_DOWN, JOY_BUTTON_DPAD_DOWN)
	await _accept()
	await _at(&"friends")


func _join() -> void:
	await _type_code(_code)
	_check("foco em entrar", _focus() == _friends().join_button)
	await _accept()
	await _at(&"room")


func _type_code(code: String) -> void:
	for letter: String in code:
		await _go_to(_friends().letters.get_child(EosRoom.ALPHABET.find(letter)))
		await _accept()


## Põe todos na chegada: aqui se prova a sala, não a fase.
func _win() -> void:
	for walker: Walker in _main.arena.stage.walkers:
		_main.arena.stage.place(walker, _main.arena.stage.level.goal)
	_main.arena.stage.result = Stage.Result.WON
	await _at(&"result")
	# Os outros chegam a esta tela um instante depois.
	await _wait(2.0)


func _leave_level() -> void:
	await _press(KEY_ESCAPE, JOY_BUTTON_START)
	_check("a pausa", _ui.dialog is PauseDialog)
	await _press(KEY_UP, JOY_BUTTON_DPAD_UP)
	for step: int in 3:
		await _press(KEY_DOWN, JOY_BUTTON_DPAD_DOWN)
	await _accept()
	_check("a pergunta", _ui.dialog != null and _ui.dialog.title.key == "LEAVE_TITLE")
	await _press(KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT)
	await _accept()
	await _at(&"menu")


func _friends() -> FriendsScreen:
	return _ui.screen as FriendsScreen


func _room() -> RoomScreen:
	return _ui.screen as RoomScreen


func _pick() -> PickScreen:
	return _ui.screen as PickScreen


func _hud() -> HudScreen:
	return _ui.screen as HudScreen


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


## Anda com as setas até o botão, uma direção por vez.
func _go_to(target: Control) -> void:
	for step: int in 40:
		if _focus() == target:
			return
		var from: Vector2 = _focus().get_global_rect().get_center()
		var way: Vector2 = target.get_global_rect().get_center() - from
		var before: Control = _focus()
		if absf(way.y) > 30.0:
			await _step_y(way.y)
		if _focus() == before:
			await _step_x(way.x)
		if _focus() == before:
			await _step_y(way.y)
	await _fail("foco em '%s', parou em '%s'" % [target.get("text"), _focus().get("text")])


func _step_x(way: float) -> void:
	if way > 0.0:
		await _press(KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT)
	else:
		await _press(KEY_LEFT, JOY_BUTTON_DPAD_LEFT)


func _step_y(way: float) -> void:
	if way > 0.0:
		await _press(KEY_DOWN, JOY_BUTTON_DPAD_DOWN)
	else:
		await _press(KEY_UP, JOY_BUTTON_DPAD_UP)


func _accept() -> void:
	await _press(KEY_ENTER, JOY_BUTTON_A)


func _back() -> void:
	await _press(KEY_ESCAPE, JOY_BUTTON_B)


func _press(key: Key, button: JoyButton) -> void:
	# O foco anda pela posição dos botões, que só existe depois de um quadro.
	await _frames(2)
	for pressed: bool in [true, false]:
		var event: InputEvent
		if _pad:
			var push: InputEventJoypadButton = InputEventJoypadButton.new()
			push.button_index = button
			push.pressed = pressed
			event = push
		else:
			var tap: InputEventKey = InputEventKey.new()
			tap.keycode = key
			tap.physical_keycode = key
			tap.pressed = pressed
			event = tap
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _at(id: StringName) -> void:
	await _until("a tela %s" % id, func() -> bool: return _ui.screen_id == id)


func _until(what: String, condition: Callable) -> void:
	var limit: int = Time.get_ticks_msec() + int(STEP_SECONDS * 1000)
	while not condition.call():
		if Time.get_ticks_msec() > limit:
			await _fail(what)
		await get_tree().process_frame


func _check(what: String, is_right: bool) -> void:
	if not is_right:
		_fail(what)


func _fail(what: String) -> void:
	var dialog: String = _ui.dialog.title.key if _ui.dialog != null else "nenhum"
	print("SALA %s FALHOU: %s (tela %s, diálogo %s)" % [_role, what, _ui.screen_id, dialog])
	get_tree().quit(1)
	# Parado até o processo sair.
	await _wait(STEP_SECONDS)
