extends Node

## Fotografa os estados das telas numa janela de verdade, com o jogo de verdade, e
## acusa texto ou botão fora da tela. Rodar por `tests/visual/capturas.sh`.
## `--out=PASTA --size=LxA --text=100|150 [--only=PARTE DO NOME]`.

## Até a entrada do painel terminar e as peças assentarem.
const SETTLE_SECONDS: float = 0.5

var _main: Main
var _failures: int = 0


## Nome do estado, o mesmo de `design/prototypes/telas.html`, e como chegar nele.
func _states() -> Dictionary[String, Callable]:
	return {
		"t00-licenca": func() -> void: _main.ui.go(&"license"),
		"t01-menu": func() -> void: _main.ui.go(&"menu"),
		"t03-sozinho": func() -> void: _main.ui.go(&"pick"),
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
		"t05-chefe":
		func() -> void:
			_level(Balance.Who.VENDOR)
			_hud().show_boss(1, 0.0),
		"t05-chefe-virando":
		func() -> void:
			_level(Balance.Who.MASON)
			_hud().show_boss(2, 0.6),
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
	for id: String in states:
		if args["only"] == "" or id.contains(args["only"]):
			await _shoot(id, states[id], args["out"], wanted)
	# Uma função deste arquivo guardada em `static` derruba a Godot na saída.
	SupportScreen.opener = OS.shell_open
	# A thread de áudio solta o último som só depois de a cena sair.
	_main.queue_free()
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	get_tree().quit(mini(_failures, 1))


func _shoot(id: String, prepare: Callable, folder: String, wanted: Vector2i) -> void:
	HudScreen.learned = {&"jump": true, &"act": true, &"skill": true}
	LastDevice.last_used = InputDevice.Kind.KEYBOARD
	prepare.call()
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	# O macOS não desenha janela coberta por outra: esperar o quadro travaria aqui.
	RenderingServer.force_draw(false)
	var image: Image = get_window().get_texture().get_image()
	image.save_png(folder.path_join(id + ".png"))
	if image.get_size() != wanted:
		_fail(id, "imagem de %s, pedido %s" % [image.get_size(), wanted])
	_check(id, Rect2(Vector2.ZERO, wanted))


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
	stage.props = stage.props.filter(func(prop: Prop) -> bool: return prop.kind != kind)
	# O lugar do desenho é por índice: troca o poder no mesmo lugar da lista.
	stage.props.append(power)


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
