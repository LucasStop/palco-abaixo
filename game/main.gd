class_name Main
extends Node

## Cena principal: junta a fase, a sala e a interface. Sem argumentos abre o menu.
##
## Com argumentos, só para testes, a fase abre direto e recomeça sozinha.
## Na rede local: `-- --host --players=2` em quem hospeda e
## `-- --join=ENDEREÇO` nos outros. `--who=0..3`, `--port=N` e, em quem hospeda,
## `--difficulty=0..2` são opcionais.
##
## Pela internet, com as chaves da Epic: `-- --online --players=2` cria a sala e
## mostra o código na tela, e `-- --code=CÓDIGO` entra nela. `--relay` esconde o IP.

## Quanto o resultado fica na tela antes de recomeçar.
const END_SECONDS: float = 1.5
## Quanto o jogo espera a Epic apagar a sala antes de fechar assim mesmo.
const CLOSE_SECONDS: float = 2.0
const LEVELS: Array[StringName] = [&"gray"]
## O que a câmera mira atrás do menu, a partir do começo da fase.
const MENU_AIM: Vector3 = Vector3(6, 0.5, 0)
const ROOM_OPTIONS: Array[String] = ["--host", "--join", "--online", "--code"]
## Os argumentos que abrem a fase direto.
const START_OPTIONS: Array[String] = [
	"--host", "--join", "--online", "--code", "--who", "--difficulty"
]
const ENDINGS: Dictionary[Session.Reason, String] = {
	Session.Reason.HOST_LEFT: "Quem hospedava saiu. Você segue sozinho.",
	Session.Reason.CONNECT_FAILED: "Não deu para conectar. Você segue sozinho.",
	Session.Reason.REFUSED: "A sala está cheia ou já começou. Você segue sozinho.",
}
const FAILURES: Dictionary[EosRoom.Failure, String] = {
	EosRoom.Failure.NO_ADDON: "falta a biblioteca da Epic",
	EosRoom.Failure.NO_CREDENTIALS: "faltam as chaves da Epic",
	EosRoom.Failure.NO_INTERNET: "sem internet",
	EosRoom.Failure.WRONG_CODE: "nenhuma sala com esse código",
	EosRoom.Failure.ROOM_FULL: "sala cheia",
	EosRoom.Failure.OLD_VERSION: "as versões do jogo são diferentes",
	EosRoom.Failure.SAME_PLAYER: "essa sala é deste mesmo computador",
	EosRoom.Failure.BUSY: "já existe uma sala aberta",
	EosRoom.Failure.CANCELED: "cancelado",
	EosRoom.Failure.SERVICE: "a Epic não respondeu como esperado",
}

var arena: Arena
var ui: Interface
var view: PixelView = PixelView.new()
## Fase escolhida, uma de `LEVELS`.
var level: StringName = LEVELS[0]
## Abre a fase direto, sem menu nem tela de fim. Para os testes.
var direct: bool = false
var who: Balance.Who = Balance.Who.SEAMSTRESS
var difficulty: Balance.Difficulty = Balance.Difficulty.MEDIUM
var session: Session
## Sala pela Epic, ou nulo na rede local. Vive até o jogo fechar: depois do fim da
## sessão ela ainda espera a Epic responder.
var room: EosRoom
## Aviso sobre a sala. Fica na tela até a fase seguinte.
var notice: String = ""
## Quantas vezes a fase começou.
var rounds: int = 0

var _quitting: bool = false
## Ponto da fase no meio da tela, que segue quem joga com atraso.
var _aim: Vector3 = Vector3.INF
var _players: int = 2
var _ended_for: float = 0.0
## Quem está de coroa. Só quem hospeda decide.
var _crowned: PackedInt32Array = []
## Aviso sobre a sala, de quando a fase abre por argumento.
var _notes: Label = Label.new()


func _ready() -> void:
	print("%s %s" % [_setting("name"), _setting("version")])
	add_child(view)
	add_child(_notes)
	ClockGuard.install()
	Options.current.load_file()
	var options: Dictionary[String, String] = {}
	for argument: String in OS.get_cmdline_user_args():
		var key: String = argument.get_slice("=", 0)
		options[key] = argument.substr(key.length() + 1)
	if options.has("--who"):
		who = clampi(options["--who"].to_int(), 0, 3) as Balance.Who
	if options.has("--difficulty"):
		difficulty = clampi(options["--difficulty"].to_int(), 0, 2) as Balance.Difficulty
	direct = direct or START_OPTIONS.any(func(option: String) -> bool: return options.has(option))
	if not direct:
		_show_backdrop()
	ui = Interface.new(self, not direct)
	add_child(ui)
	if ROOM_OPTIONS.any(func(option: String) -> bool: return options.has(option)):
		_open_room(options)
		return
	NetworkTime.start()
	if direct:
		play()


func _exit_tree() -> void:
	NetworkTime.stop()


func _notification(what: int) -> void:
	# Sem sala, a Godot fecha sozinha: `auto_accept_quit` só muda quando ela abre.
	if what == NOTIFICATION_WM_CLOSE_REQUEST and room != null:
		quit()


## Fecha o jogo. Sair direto deixaria na Epic uma sala sem ninguém, que o código
## ainda acha: o login sai da árvore antes de a sala conseguir se apagar.
func quit(code: int = 0) -> void:
	if _quitting:
		return
	_quitting = true
	var finish: Callable = _finish_quit.bind(code)
	if room == null or (room.code == "" and not room.is_busy()):
		finish.call()
		return
	room.closed.connect(finish, CONNECT_ONE_SHOT)
	get_tree().create_timer(CLOSE_SECONDS).timeout.connect(finish)
	room.leave()


func _finish_quit(code: int) -> void:
	get_tree().quit(code)


## Começa a fase escolhida, sozinho.
func play() -> void:
	_crowned = []
	_begin({1: who}, level, difficulty, rounds + 1)


## A mesma fase com as mesmas pessoas, do começo e com as vidas cheias.
func retry() -> void:
	var crew: Dictionary[int, int] = {}
	for player: Player in arena.players:
		crew[player.walker.id] = player.walker.who
	_begin.rpc(crew, level, difficulty, rounds + 1, _crowned)


## Da fase para a escolha.
func leave_level() -> void:
	_show_backdrop()
	ui.go(&"pick")


## Com menu por cima, sozinho, a fase para.
func hold(on: bool) -> void:
	if arena != null:
		arena.halted = on and session == null


## Chave do nome da fase; com `_WON`, a frase de quando ela é vencida.
func level_key() -> String:
	return "CITY_" + level.to_upper()


## A fase sem ninguém, atrás do menu.
func _show_backdrop() -> void:
	_set_arena(Arena.new(_load_level(), Balance.Difficulty.EASY, {}))
	_aim = arena.stage.level.start + MENU_AIM


func _set_arena(next: Arena) -> void:
	if arena != null:
		# Não usar `queue_free`: o netfox registra por chamada adiada e acusaria nó
		# fora da árvore.
		arena.free()
	arena = next
	arena.name = "Arena%d" % rounds
	view.world.add_child(arena)


func _load_level() -> LevelData:
	return load("res://data/%s.tres" % level)


## O nome da arena muda a cada vez, para a rede não confundir a nova com a velha.
@rpc("authority", "call_local", "reliable")
func _begin(
	crew: Dictionary[int, int],
	which: StringName,
	how_hard: Balance.Difficulty,
	number: int,
	crowned: PackedInt32Array = []
) -> void:
	# O nome vira caminho de arquivo: só os que existem.
	if not which in LEVELS:
		push_error("fase desconhecida")
		return
	_say("")
	level = which
	rounds = number
	_ended_for = 0.0
	_set_arena(Arena.new(_load_level(), how_hard, crew, crowned))
	_aim = Vector3.INF
	ui.go(&"hud")


func _open_room(options: Dictionary[String, String]) -> void:
	session = Session.new()
	add_child(session)
	if options.has("--online") or options.has("--code"):
		# Antes dos sinais abaixo: a sala precisa saber do fim enquanto a sessão existe.
		room = EosRoom.new(session)
		add_child(room)
		get_tree().auto_accept_quit = false
	session.ended.connect(_on_ended)
	session.peer_left.connect(_on_left)
	var port: int = options.get("--port", str(Session.PORT)).to_int()
	if options.has("--code"):
		_say("Entrando na sala")
		_answer(await room.join(options["--code"], options.has("--relay")))
		return
	if options.has("--join"):
		session.join(options["--join"], port)
		return
	_players = clampi(options.get("--players", "2").to_int(), 2, Session.MAX_PLAYERS)
	session.capacity = _players
	NetworkTime.after_client_sync.connect(func(_id: int) -> void: _gather())
	if room != null:
		room.max_players = _players
		_say("Criando a sala")
		_answer(await room.host(options.has("--relay")))
		return
	if session.host(port) != OK:
		push_error("porta %d ocupada" % port)
		get_tree().quit(1)


## O que a Epic respondeu ao pedido de criar ou de entrar na sala.
func _answer(failure: EosRoom.Failure) -> void:
	if failure != EosRoom.Failure.NONE:
		_go_alone("Sem sala: %s. Você segue sozinho." % FAILURES[failure])
	elif arena == null and session != null:
		_say("Sala %s: esperando a turma" % room.code)


func _say(text: String) -> void:
	notice = text
	_notes.text = text


## Quem hospeda começa quando a sala enche e todos acertaram o relógio.
func _gather() -> void:
	var guests: Array = Array(multiplayer.get_peers()).filter(NetworkTime.is_client_synced)
	if arena != null or guests.size() < _players - 1:
		return
	session.locked = true
	var free: Array = Balance.Who.values()
	free.erase(who)
	var crew: Dictionary[int, int] = {1: who}
	for guest: int in guests:
		crew[guest] = free.pop_front()
	_begin.rpc(crew, level, difficulty, 1)


func _on_left(id: int) -> void:
	if arena != null:
		arena.remove_player(id)


## Sem quem hospeda, cada um segue sozinho.
func _on_ended(reason: Session.Reason) -> void:
	# Fechar o jogo também encerra a sala, com a árvore já sendo desmontada.
	if reason == Session.Reason.LEFT:
		return
	_go_alone(ENDINGS[reason])


func _go_alone(why: String) -> void:
	session.queue_free()
	session = null
	# O netfox só notaria o fim da sala no quadro seguinte, e pararia o relógio
	# ligado aqui.
	NetworkEvents._process(0.0)
	NetworkTime.start()
	play()
	_say(why)


## Venceu ou acabaram as vidas: a tela de fim ou, sem menu, a fase de novo.
func _watch_end(delta: float) -> void:
	if arena.stage.result == Stage.Result.NONE:
		return
	var hosting: bool = multiplayer.is_server()
	if hosting and _ended_for == 0.0 and arena.stage.result == Stage.Result.WON:
		_crowned = arena.stage.crowned()
		_save_victory.rpc(arena.stage.found_shards())
	_ended_for += delta
	if _ended_for < END_SECONDS:
		return
	if direct:
		if hosting:
			retry()
	elif ui.screen_id == &"hud":
		ui.go(&"result")


## Cada computador grava a própria vitória. A mensagem é confiável: quem travasse no
## fim poderia nunca ver o resultado, que vai com o estado e pode se perder.
@rpc("authority", "call_local", "reliable")
func _save_victory(shards: PackedInt32Array) -> void:
	ProgressFile.record(level, arena.stage.difficulty, shards)


func _process(delta: float) -> void:
	if arena == null:
		return
	_watch_end(delta)
	var target: Vector3 = _focus()
	_aim = _aim.lerp(target, 1.0 - exp(-8.0 * delta)) if _aim.is_finite() else target
	view.look_at_point(_aim)


## Um pouco à frente de quem joga, para ver onde vai pousar.
func _focus() -> Vector3:
	var mine: Player = arena.player_with(multiplayer.get_unique_id())
	if mine == null:
		return _aim if _aim.is_finite() else arena.stage.level.start
	return mine.position + Vector3(2, 0.5, 0)


func _setting(key: String) -> String:
	return ProjectSettings.get_setting("application/config/" + key)
