class_name Main
extends Node

## Cena principal. No protótipo a fase abre direto, sem menu: 1 a 4 trocam o
## personagem e F1 a F3 a dificuldade, recomeçando a fase.
##
## Na rede local, para testar: `-- --host --players=2` em quem hospeda e
## `-- --join=ENDEREÇO` nos outros. `--who=0..3`, `--port=N` e, em quem hospeda,
## `--difficulty=0..2` são opcionais.
##
## Pela internet, com as chaves da Epic: `-- --online --players=2` cria a sala e
## mostra o código na tela, e `-- --code=CÓDIGO` entra nela. `--relay` esconde o IP.

## Quanto o resultado fica na tela antes de recomeçar.
const END_SECONDS: float = 1.5
## Quanto o jogo espera a Epic apagar a sala antes de fechar assim mesmo.
const CLOSE_SECONDS: float = 2.0
const LEVEL: String = "res://data/gray.tres"
const ROOM_OPTIONS: Array[String] = ["--host", "--join", "--online", "--code"]
const WHO_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4]
## Texto de depuração, na ordem de `Balance.Who` e das teclas 1 a 4.
const WHO_NOTES: Array[String] = [
	"1 Costureira: segure pular no ar para planar",
	"2 Sanfoneiro: pule de novo no ar",
	"3 Feirante: arremessa mais longe",
	"4 Pedreiro: Ctrl ou B no chão dá a pancada que afunda",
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
const DIFFICULTY_KEYS: Array[Key] = [KEY_F1, KEY_F2, KEY_F3]

var arena: Arena
var who: Balance.Who = Balance.Who.SEAMSTRESS
var difficulty: Balance.Difficulty = Balance.Difficulty.MEDIUM
var session: Session
## Sala pela Epic, ou nulo na rede local. Vive até o jogo fechar: depois do fim da
## sessão ela ainda espera a Epic responder.
var room: EosRoom
## Aviso sobre a sala. Fica na tela até a pessoa trocar de personagem ou dificuldade.
var notice: String = ""
## Quantas vezes a fase começou.
var rounds: int = 0

var _quitting: bool = false
var _camera: Camera3D = Camera3D.new()
var _players: int = 2
var _ended_for: float = 0.0
## Quem está de coroa. Só quem hospeda decide.
var _crowned: PackedInt32Array = []
## Texto de depuração do protótipo, não é o HUD do jogo.
var _notes: Label = Label.new()


func _ready() -> void:
	print("%s %s" % [_setting("name"), _setting("version")])
	_add_view()
	ClockGuard.install()
	var options: Dictionary[String, String] = {}
	for argument: String in OS.get_cmdline_user_args():
		var key: String = argument.get_slice("=", 0)
		options[key] = argument.substr(key.length() + 1)
	if options.has("--who"):
		who = clampi(options["--who"].to_int(), 0, 3) as Balance.Who
	if options.has("--difficulty"):
		difficulty = clampi(options["--difficulty"].to_int(), 0, 2) as Balance.Difficulty
	if ROOM_OPTIONS.any(func(option: String) -> bool: return options.has(option)):
		_open_room(options)
	else:
		NetworkTime.start()
		play_alone()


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


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if session != null or key == null or not key.pressed or key.echo:
		return
	if key.keycode in WHO_KEYS:
		who = WHO_KEYS.find(key.keycode) as Balance.Who
	elif key.keycode in DIFFICULTY_KEYS:
		difficulty = DIFFICULTY_KEYS.find(key.keycode) as Balance.Difficulty
	else:
		return
	notice = ""
	play_alone()


func play_alone() -> void:
	_crowned = []
	_begin({1: who}, difficulty, rounds + 1)


## O nome da arena muda a cada vez, para a rede não confundir a nova com a velha.
@rpc("authority", "call_local", "reliable")
func _begin(
	crew: Dictionary[int, int],
	how_hard: Balance.Difficulty,
	number: int,
	crowned: PackedInt32Array = []
) -> void:
	if arena != null:
		# Não usar `queue_free`: o netfox registra por chamada adiada e acusaria nó
		# fora da árvore.
		arena.free()
	if session != null:
		notice = ""
	rounds = number
	_ended_for = 0.0
	arena = Arena.new(load(LEVEL), how_hard, crew, crowned)
	arena.name = "Arena%d" % number
	add_child(arena)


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
	_begin.rpc(crew, difficulty, 1)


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
	_say(why)
	session.queue_free()
	session = null
	# O netfox só notaria o fim da sala no quadro seguinte, e pararia o relógio
	# ligado aqui.
	NetworkEvents._process(0.0)
	NetworkTime.start()
	play_alone()


## Venceu ou acabaram as vidas: a fase recomeça, com as vidas cheias.
func _watch_end(delta: float) -> void:
	if arena.stage.result == Stage.Result.NONE or not multiplayer.is_server():
		return
	if _ended_for == 0.0 and arena.stage.result == Stage.Result.WON:
		_crowned = arena.stage.crowned()
		_save_victory.rpc(arena.stage.found_shards())
	_ended_for += delta
	if _ended_for < END_SECONDS:
		return
	var crew: Dictionary[int, int] = {}
	for player: Player in arena.players:
		crew[player.walker.id] = player.walker.who
	_begin.rpc(crew, difficulty, rounds + 1, _crowned)


## Cada computador grava a própria vitória. A mensagem é confiável: quem travasse no
## fim poderia nunca ver o resultado, que vai com o estado e pode se perder.
@rpc("authority", "call_local", "reliable")
func _save_victory(shards: PackedInt32Array) -> void:
	ProgressFile.record(_level_id(), arena.stage.difficulty, shards)


func _level_id() -> StringName:
	return LEVEL.get_file().get_basename()


func _process(delta: float) -> void:
	if arena == null:
		return
	_watch_end(delta)
	_notes.text = _describe()
	var target: Vector3 = _focus()
	_camera.position = _camera.position.lerp(target, 1.0 - exp(-8.0 * delta))


func _describe() -> String:
	return _state() if notice == "" else "%s\n%s" % [notice, _state()]


func _state() -> String:
	var stage: Stage = arena.stage
	match stage.result:
		Stage.Result.WON:
			return "Todos na chegada"
		Stage.Result.LOST:
			return "Acabaram as vidas"
	var mine: Player = arena.player_with(multiplayer.get_unique_id())
	var flag: int = 0 if mine == null else mine.walker.flag + 1
	var numbers: Array[int] = [stage.lives, flag, stage.level.flags.size()]
	numbers.append_array([stage.found_shards().size(), stage.taken.size()])
	var text: String = "Vidas %d   Bandeira %d de %d   Pedaços %d de %d" % numbers
	if mine == null:
		return text
	var kind: int = mine.walker.who
	return "%s\n%s (peso %d)" % [text, WHO_NOTES[kind], stage.balance.who_weight[kind]]


## Um pouco à frente de quem joga, para ver onde vai pousar.
func _focus() -> Vector3:
	var mine: Player = arena.player_with(multiplayer.get_unique_id())
	if mine == null:
		return _camera.position
	var at: Vector3 = mine.position + Vector3(2, 0.5, 0)
	return at + _camera.basis.z * 30.0


func _add_view() -> void:
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 11.0
	_camera.rotation_degrees = Vector3(-35, -20, 0)
	add_child(_camera)
	_notes.position = Vector2(16, 12)
	add_child(_notes)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, -50, 0)
	add_child(sun)
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.08, 0.08, 0.1)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.4
	add_child(world)


func _setting(key: String) -> String:
	return ProjectSettings.get_setting("application/config/" + key)
