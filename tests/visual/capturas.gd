extends Node

## Fotografa os estados das telas numa janela de verdade, com o jogo de verdade, e
## acusa texto ou botão fora da tela. Rodar por `tests/visual/capturas.sh`.
## `--out=PASTA --size=LxA --text=100|150 [--only=PARTE DO NOME]`.

## Até a entrada do painel terminar e as peças assentarem.
const SETTLE_SECONDS: float = 0.5
## Um por processo: os tamanhos são fotografados ao mesmo tempo.
const SAVE: String = "user://captura_%d.json"
const GUEST: int = 7

var _main: Main
var _failures: int = 0


## Um transporte que só diz quem joga aqui, para ver a sala como quem entrou.
class AsGuest:
	extends MultiplayerPeerExtension

	func _get_unique_id() -> int:
		return GUEST

	func _is_server() -> bool:
		return false

	func _get_connection_status() -> ConnectionStatus:
		return CONNECTION_CONNECTING

	func _poll() -> void:
		pass

	func _get_available_packet_count() -> int:
		return 0

	func _close() -> void:
		pass


## Nome do estado, o mesmo de `design/prototypes/telas.html`, e como chegar nele.
func _states() -> Dictionary[String, Callable]:
	return {
		"t00-licenca": func() -> void: _main.ui.go(&"license"),
		"t01-menu": func() -> void: _main.ui.go(&"menu"),
		"t03-sozinho": func() -> void: _main.ui.go(&"pick"),
		"t03-grupo": _group.bind(1, []),
		"t03-ocupado": _taken,
		"t03-esperando": _group.bind(1, [GUEST]),
		"t03-convidado": _group.bind(GUEST, []),
		"t04-escolher": func() -> void: _main.ui.go(&"friends"),
		"t04-escolher-controle": _form_pad,
		"t04-criar-espera": _form_wait.bind(false),
		"t04-entrar-espera": _form_wait.bind(true),
		"t04-sala-vazia": _room.bind(1, [1], &"room"),
		"t04-sala-copiado":
		func() -> void:
			_room(1, [1], &"room")
			(_main.ui.screen as RoomScreen).copy_button.text = "ROOM_COPIED",
		"t04-sala-grupo": _room.bind(1, [1, GUEST, 8], &"room"),
		"t04-sala-queda":
		func() -> void:
			_room(1, [1, GUEST, 8], &"room")
			_main.lobby.remove(8),
		"t04-sala-convidado": _room.bind(GUEST, [1, GUEST], &"room"),
		"t04-sala-no-meio": _room.bind(GUEST, [1, GUEST], &"level"),
		"t05-lugar-apontado": _pinged,
		"t07-convidado": _guest_result.bind(Stage.Result.WON),
		"t07-convidado-perdeu": _guest_result.bind(Stage.Result.LOST),
		"t09-online": _online_pause.bind(1, false),
		"t09-sair-convidado": _online_pause.bind(GUEST, true),
		"t09-sair-anfitriao": _online_pause.bind(1, true),
		"t11-convidado-saiu":
		func() -> void:
			_level(Balance.Who.SEAMSTRESS)
			_hud().show_left(Balance.Who.VENDOR),
		"t11-anfitriao-saiu": _ended.bind(Session.Reason.HOST_LEFT),
		"t11-conexao-caiu": _ended.bind(Session.Reason.DROPPED),
		"t05-normal": _level.bind(Balance.Who.SEAMSTRESS),
		"t05-dica-teclado": _tip.bind(Balance.Who.SEAMSTRESS, []),
		"t05-dica-controle": _pad_tip,
		"t05-dica-pancada": _tip.bind(Balance.Who.MASON, [&"jump"]),
		"t05-ultima-vida": func() -> void: _level(Balance.Who.MASON).lives = 1,
		"t05-balao": _power.bind(Balance.Who.MASON, Balance.Thing.BALLOON, 6.0),
		"t05-milho": _power.bind(Balance.Who.SEAMSTRESS, Balance.Thing.CORN, 3.0),
		"t05-falta-peso": _plate.bind(Balance.Who.SEAMSTRESS),
		"t05-peso-certo": _plate.bind(Balance.Who.MASON),
		"t05-queda": func() -> void: _level(Balance.Who.VENDOR).walkers[0].out_for = 0.1,
		"t05-bandeira":
		func() -> void:
			_level(Balance.Who.VENDOR)
			_hud()._flash(&"flag", 9.0, "HUD_FLAG"),
		"t05-esperando-chegada": _waiting,
		"t05-coroa": _crowned,
		"t02-comeco": _map.bind(0),
		"t02-vencida": _map.bind(1),
		"t02-convidado":
		func() -> void:
			_fill_room(GUEST, [1, GUEST], &"map")
			_main.lobby.won = {&"torres": Vector2i(1, 3)}
			_main.ui.go(&"map"),
		"t06-grupo": _story_group.bind(false),
		"t06-esperando": _story_group.bind(true),
		"t05-chefe": _boss.bind(Balance.Who.VENDOR, 1, 0.0),
		"t05-chefe-virando": _boss.bind(Balance.Who.MASON, 2, 1.2),
		"t07-venceu": _won.bind([Balance.Who.VENDOR], [1, 1, 0, 1, 1]),
		"t07-grupo": _won.bind([0, 1, 2, 3], [1, 2, 2, 2, 4]),
		"t07-empate": _won.bind([0, 1, 2], [1, 1, 2, 2, 0]),
		"t07-sem-pedaco": _won.bind([0, 1], [0, 0, 0, 0, 0]),
		"t07-vidas-acabaram":
		func() -> void:
			_level(Balance.Who.VENDOR).result = Stage.Result.LOST
			_main.ui.go(&"result"),
		"t09-sozinho":
		func() -> void:
			_level(Balance.Who.SEAMSTRESS)
			PauseDialog.open(_main.ui),
		"t09-sair-sozinho":
		func() -> void:
			_level(Balance.Who.SEAMSTRESS)
			PauseDialog.ask_leave(_main.ui),
		"t08-som": _options.bind("sound"),
		"t08-jogo": _options.bind("game"),
		"t08-teclado": _options.bind("keyboard"),
		"t08-ouvindo": func() -> void: _options("keyboard").listen(&"jump"),
		"t08-conflito": _clash,
		"t08-controle": _options.bind("pad"),
		"t08-sobre": _options.bind("about"),
		"t08-licenca": func() -> void: _main.ui.go(&"read", {"file": "license_pt.txt"}),
		"t08-avisos": func() -> void: _main.ui.go(&"read", {"file": "notices.txt"}),
		"t10-abriu": _support.bind(OK),
		"t10-nao-abriu": _support.bind(ERR_CANT_OPEN),
	}


func _ready() -> void:
	var args: Dictionary[String, String] = {"size": "1920x1080", "text": "100", "only": ""}
	for argument: String in OS.get_cmdline_user_args():
		args[argument.trim_prefix("--").get_slice("=", 0)] = argument.get_slice("=", 1)
	# Nunca ler nem gravar as opções e o progresso de quem joga.
	Options.path = ""
	ProgressFile.path = ""
	Options.current.license = LicenseScreen.VERSION
	_main = load("res://game/main.tscn").instantiate()
	add_child(_main)
	Options.current.text_scale = args["text"].to_float() / 100.0
	Options.current.reduce_motion = true
	Options.current.apply()
	var parts: PackedStringArray = args["size"].split("x")
	var wanted: Vector2i = Vector2i(parts[0].to_int(), parts[1].to_int())
	# Sem borda, para o sistema não encolher a janela do tamanho da tela.
	get_window().borderless = true
	get_window().position = DisplayServer.screen_get_position()
	get_window().size = wanted
	var states: Dictionary[String, Callable] = _states()
	for failure: EosRoom.Failure in FriendsScreen.FAILURES:
		var called: String = FriendsScreen.FAILURES[failure].trim_prefix("ROOM_ERROR_").to_lower()
		states["t04-erro-" + called] = _form_error.bind(failure)
	_add_stories(states)
	for id: String in states:
		if args["only"] == "" or id.contains(args["only"]):
			await _shoot(id, states[id], args["out"], wanted)
	_forget()
	_leave_room()
	# Uma função deste arquivo guardada em `static` derruba a Godot na saída.
	SupportScreen.opener = OS.shell_open
	# A thread de áudio solta o último som só depois de a cena sair.
	_main.queue_free()
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	get_tree().quit(mini(_failures, 1))


func _shoot(id: String, prepare: Callable, folder: String, wanted: Vector2i) -> void:
	HudScreen.learned = {&"jump": true, &"act": true, &"skill": true}
	LastDevice.last_used = InputDevice.Kind.KEYBOARD
	_forget()
	_leave_room()
	prepare.call()
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	# O macOS não desenha janela coberta por outra: esperar o quadro travaria aqui.
	RenderingServer.force_draw(false)
	var image: Image = get_window().get_texture().get_image()
	image.save_png(folder.path_join(id + ".png"))
	if image.get_size() != wanted:
		_fail(id, "imagem de %s, pedido %s" % [image.get_size(), wanted])
	_check(id, Rect2(Vector2.ZERO, wanted))


## Sem citar `CityStory`: um script de cena principal que a cita prende os scripts do
## jogo até a saída, e a Godot acusa erro. No jogo não acontece.
func _add_stories(states: Dictionary[String, Callable]) -> void:
	for city: StringName in LevelData.CITIES:
		for which: StringName in [&"before", &"after"]:
			var story: Resource = load("res://data/stories/%s.tres" % city)
			for page: int in (story.get(which) as Array).size():
				states["t06-%s-%s-%d" % [city, which, page + 1]] = _story.bind(city, which, page)


func _forget() -> void:
	ProgressFile.path = ""
	for suffix: String in ["", ".bak"]:
		DirAccess.remove_absolute(SAVE % OS.get_process_id() + suffix)


## Texto e botão inteiros dentro da janela, e nenhuma palavra maior que o seu lugar.
func _check(id: String, window: Rect2) -> void:
	for control: Control in _main.ui.find_children("*", "Control", true, false):
		if not (control is Label or control is Button) or not control.is_visible_in_tree():
			continue
		var box: Rect2 = (
			control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
		)
		if not window.grow(1.0).encloses(box):
			_fail(id, "fora da tela: %s %s" % [control.get("text"), box])
		var label: Label = control as Label
		if label == null or label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			continue
		for word: String in label.text.split(" "):
			var font: Font = label.get_theme_font(&"font")
			var wide: float = (
				font
				. get_string_size(
					word, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size(&"font_size")
				)
				. x
			)
			if wide > label.size.x + 1.0:
				_fail(id, "palavra cortada: %s" % word)


func _fail(id: String, why: String) -> void:
	_failures += 1
	printerr("FALHOU %s: %s" % [id, why])


func _level(who: Balance.Who) -> Stage:
	_main.who = who
	_main.play()
	_main.arena.halted = true
	_main.arena.stage.taken[1] = 1
	return _main.arena.stage


## Na churrasqueira, com `turned` viradas e a pessoa na borda pedida se já segura peso.
func _boss(who: Balance.Who, turned: int, held: float) -> void:
	_main.level = &"porto_alegre"
	var stage: Stage = _level(who)
	stage.boss.turned = turned
	stage.boss.held = held
	stage.walkers[0].flag = stage.level.flags.size() - 1
	_hud()._flag = stage.walkers[0].flag
	var rim: Piece = stage.boss.asked() if held > 0.0 else stage.boss.rims[1]
	stage.place(stage.walkers[0], rim.data.top)
	_main.arena.players[0].snap()
	_main.arena.players[0].position = rim.data.top
	_main._aim = _main._focus()
	if held > 0.0:
		_hud().show_caption("CAP_GRILL")


func _hud() -> HudScreen:
	return _main.ui.screen as HudScreen


func _options(tab: String) -> OptionsScreen:
	_main.ui.go(&"options", {"tab": tab})
	return _main.ui.screen as OptionsScreen


func _clash() -> void:
	var screen: OptionsScreen = _options("keyboard")
	screen.listen(&"jump")
	var tap: InputEventKey = InputEventKey.new()
	tap.physical_keycode = KEY_E
	tap.pressed = true
	screen._input(tap)


## O mapa com as primeiras `count` cidades vencidas.
func _map(count: int) -> void:
	ProgressFile.path = SAVE % OS.get_process_id()
	for index: int in count:
		ProgressFile.record(Journey.STATE[index], Balance.Difficulty.MEDIUM, [0, 1, 3])
	_main.open_map()


func _story(city: StringName, which: StringName, page: int) -> void:
	_main.level = city
	_main.open_place(which)
	for step: int in page:
		(_main.ui.screen as SceneScreen).turn()
	_main.ui.screen.set_process(false)


func _story_group(waiting: bool) -> void:
	_fill_room(1, [1, GUEST, 8], &"before")
	_main.lobby.find(8).ready = true
	_main.lobby.find(8).skipping = true
	_main.lobby.find(1).skipping = waiting
	_main._show_backdrop()
	_main.ui.go(&"before")
	_main.ui.screen.set_process(false)


## Sem abrir o navegador de verdade.
func _support(answer: Error) -> void:
	SupportScreen.opener = func(_address: String) -> Error: return answer
	_main.ui.go(&"support")


func _tip(who: Balance.Who, known: Array) -> void:
	HudScreen.learned.clear()
	for action: StringName in known:
		HudScreen.learned[action] = true
	_level(who)


func _pad_tip() -> void:
	_tip(Balance.Who.VENDOR, [])
	LastDevice.last_used = InputDevice.Kind.XBOX
	LastDevice.changed.emit(LastDevice.last_used)


func _power(who: Balance.Who, kind: Balance.Thing, seconds: float) -> void:
	var stage: Stage = _level(who)
	var power: Prop = Prop.new(kind, Vector3.ZERO)
	power.held_by = 1
	power.left = seconds
	# O desenho é por índice: o poder entra no lugar de um que a fase já tem.
	var same: Callable = func(prop: Prop) -> bool: return prop.kind == kind
	stage.props[maxi(0, stage.props.find_custom(same))] = power


func _plate(who: Balance.Who) -> void:
	var stage: Stage = _level(who)
	for piece: Piece in stage.pieces:
		if piece.data.kind == SolidData.Kind.PLATE:
			stage.place(stage.walkers[0], piece.data.top)
			piece.value = float(stage.weight_of(stage.walkers[0]) >= piece.data.need)
			break
	_main.arena.players[0].snap()


func _waiting() -> void:
	_main._begin({1: 0, 2: 1, 3: 3}, _main.level, _main.difficulty, _main.rounds + 1, [1])
	_main.arena.halted = true
	_main.arena.stage.place(_main.arena.stage.walkers[0], _main.arena.stage.level.goal)
	_main.arena.players[0].snap()


## A coroa fica acima da cabeça dos quatro, sem cobrir o peso.
func _crowned() -> void:
	_main._begin(
		{1: 0, 2: 1, 3: 2, 4: 3}, _main.level, _main.difficulty, _main.rounds + 1, [1, 2, 3, 4]
	)
	_main.arena.halted = true


func _won(crew: Array, taken: Array) -> void:
	var people: Dictionary[int, int] = {}
	for index: int in crew.size():
		people[index + 1] = crew[index]
	_main._begin(people, _main.level, _main.difficulty, _main.rounds + 1)
	_main.arena.halted = true
	for index: int in _main.arena.stage.taken.size():
		_main.arena.stage.taken[index] = taken[index]
	_main.arena.stage.result = Stage.Result.WON
	_main.ui.go(&"result")


## Volta a jogar sozinho, sem sala de mentira.
func _leave_room() -> void:
	_main._enet = "captura"
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if _main.session != null:
		_main.session.free()
		_main.session = null
	_main.pings.clear()
	_main.lobby.clear()
	_main.who = Balance.Who.SEAMSTRESS


## Uma sala de mentira, sem rede, vista por `me`: 1 é quem criou.
func _fill_room(me: int, ids: Array, place: StringName) -> void:
	for index: int in ids.size():
		_main.lobby.add(ids[index])
		var member: GameLobby.Member = _main.lobby.find(ids[index])
		member.ready = ids[index] != 8 or place == &"pick"
		member.chosen = true
	_main.lobby.place = place
	# Aberta à parte: a sessão de verdade ligaria o transporte.
	_main.session = Session.new()
	if me != 1:
		multiplayer.multiplayer_peer = AsGuest.new()


func _room(me: int, ids: Array, place: StringName) -> void:
	_fill_room(me, ids, place)
	_main._show_backdrop()
	_main.ui.go(&"room")


func _group(me: int, undecided: Array) -> void:
	_fill_room(me, [1, GUEST, 8], &"pick")
	for id: int in undecided:
		_main.lobby.find(id).chosen = false
	_main.who = _main.lobby.find(me).who
	_main.ui.go(&"pick")


func _taken() -> void:
	_group(1, [])
	(_main.ui.screen as PickScreen).choose(Balance.Who.ACCORDIONIST)


func _form_pad() -> void:
	LastDevice.last_used = InputDevice.Kind.XBOX
	_main.ui.go(&"friends")


func _form_wait(joining: bool) -> void:
	_main.ui.go(&"friends")
	(_main.ui.screen as FriendsScreen)._wait(joining)


func _form_error(failure: EosRoom.Failure) -> void:
	_form_wait(true)
	(_main.ui.screen as FriendsScreen)._code = "K7M2Q"
	_main.ui.room_ended(failure, Session.Reason.CONNECT_FAILED)


func _pinged() -> void:
	_waiting()
	var stage: Stage = _main.arena.stage
	stage.place(stage.walkers[0], stage.level.start)
	_main.arena.players[0].snap()
	_main.pings._accept(2, stage.level.start + Vector3(3, 0, 0))


func _guest_result(result: Stage.Result) -> void:
	_won([0, 1, 2], [1, 2, 2, 0, 3])
	_main.arena.stage.result = result
	_main.session = Session.new()
	multiplayer.multiplayer_peer = AsGuest.new()
	_main.ui.go(&"result")


func _online_pause(me: int, leaving: bool) -> void:
	_waiting()
	_main.session = Session.new()
	if me != 1:
		multiplayer.multiplayer_peer = AsGuest.new()
	if leaving:
		PauseDialog.ask_leave(_main.ui)
	else:
		PauseDialog.open(_main.ui)


func _ended(reason: Session.Reason) -> void:
	_main.ui.room_ended(EosRoom.Failure.NONE, reason)
