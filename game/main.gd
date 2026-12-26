class_name Main
extends Node

## Cena principal: junta a fase, a sala e a interface. Sem argumentos abre o menu.
##
## Com argumentos, só para testes, a fase abre direto e recomeça sozinha.
## Na rede local: `-- --host --players=2` em quem hospeda e
## `-- --join=ENDEREÇO` nos outros. `--who=0..3`, `--port=N` e, em quem hospeda,
## `--difficulty=0..2` são opcionais. A fase é a cinza, ou a de `--level=NOME`.
##
## Pela internet, com as chaves da Epic: `-- --online --players=2` cria a sala e
## mostra o código na tela, e `-- --code=CÓDIGO` entra nela. `--relay` esconde o IP.
##
## `-- --enet[=ENDEREÇO] --port=N` mantém o menu e abre a sala dele na rede local, com
## o código `ENET_CODE`, para testar as telas sem as chaves da Epic.

## Quanto o resultado fica na tela antes de recomeçar.
const END_SECONDS: float = 1.5
## Quanto o jogo espera a Epic apagar a sala antes de fechar assim mesmo.
const CLOSE_SECONDS: float = 2.0
## Do silêncio até sair.
const HUSH_SECONDS: float = 0.2
## Código da sala do menu quando ela é na rede local.
const ENET_CODE: String = "TESTE"
## O que a câmera mira atrás do menu, a partir do começo da fase.
const MENU_AIM: Vector3 = Vector3(6, 0.5, 0)
const ROOM_OPTIONS: Array[String] = ["--host", "--join", "--online", "--code"]
## Os argumentos que abrem a fase direto.
const START_OPTIONS: Array[String] = [
	"--host", "--join", "--online", "--code", "--who", "--difficulty"
]
const ENDINGS: Dictionary[Session.Reason, String] = {
	Session.Reason.HOST_LEFT: "Quem hospedava saiu. Você segue sozinho.",
	Session.Reason.DROPPED: "Quem hospedava saiu ou a conexão caiu. Você segue sozinho.",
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
## Fase escolhida, uma de `LevelData.CITIES`.
var level: StringName = LevelData.CITIES[0]
## Abre a fase direto, sem menu nem tela de fim. Para os testes.
var direct: bool = false
var who: Balance.Who = Balance.Who.SEAMSTRESS
var difficulty: Balance.Difficulty = Balance.Difficulty.MEDIUM
var session: Session
## Sala pela Epic, ou nulo na rede local. Vive até o jogo fechar: depois do fim da
## sessão ela ainda espera a Epic responder.
var room: EosRoom
var lobby: GameLobby = GameLobby.new()
var pings: Pings = Pings.new(self)
var music: Music = Music.new()
## Aviso sobre a sala. Fica na tela até a fase seguinte.
var notice: String = ""
## Quantas vezes a fase começou.
var rounds: int = 0

var _quitting: bool = false
## Sala da Epic que já não é nossa e ainda espera a resposta dela.
var _closing: EosRoom
## Muda a cada `leave_room`, para as esperas da sala anterior desistirem.
var _attempt: int = 0
## Endereço do `--enet`, ou vazio para o menu usar a Epic.
var _enet: String = ""
var _port: int = Session.PORT
## Quem já saiu da sala. Os ids da rede não se repetem.
var _gone: Array[int] = []
## Última tela de quem hospeda que o convidado acompanhou.
var _followed: StringName = &""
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
	add_child(lobby)
	add_child(pings)
	add_child(music)
	lobby.changed.connect(_follow)
	ClockGuard.install()
	Options.current.load_file()
	var options: Dictionary[String, String] = {}
	for argument: String in OS.get_cmdline_user_args():
		var key: String = argument.get_slice("=", 0)
		options[key] = argument.substr(key.length() + 1)
	if options.has("--close"):
		# O `--quit-after` da Godot corta a música no meio e acusa recurso preso.
		get_tree().create_timer(options["--close"].to_float()).timeout.connect(quit)
	if options.has("--who"):
		who = clampi(options["--who"].to_int(), 0, 3) as Balance.Who
	if options.has("--difficulty"):
		difficulty = clampi(options["--difficulty"].to_int(), 0, 2) as Balance.Difficulty
	if START_OPTIONS.any(func(option: String) -> bool: return options.has(option)):
		direct = true
		level = LevelData.GRAY
	if options.has("--level"):
		level = options["--level"]
	if options.has("--enet"):
		_enet = options["--enet"] if options["--enet"] != "" else "127.0.0.1"
		_port = options.get("--port", str(Session.PORT)).to_int()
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
	# Até abrir a primeira sala da Epic, a Godot fecha sozinha.
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not get_tree().auto_accept_quit:
		quit()


## Fecha o jogo. Sair direto deixaria na Epic uma sala sem ninguém, que o código
## ainda acha: o login sai da árvore antes de a sala conseguir se apagar.
func quit(code: int = 0) -> void:
	if _quitting:
		return
	_quitting = true
	var finish: Callable = _finish_quit.bind(code)
	var last: EosRoom = room
	if last == null and is_instance_valid(_closing):
		last = _closing
	if last == null or (last == room and room.code == "" and not room.is_busy()):
		finish.call()
		return
	last.closed.connect(finish, CONNECT_ONE_SHOT)
	get_tree().create_timer(CLOSE_SECONDS).timeout.connect(finish)
	if last == room:
		room.leave()


func _finish_quit(code: int) -> void:
	# A thread de áudio leva um instante para soltar o que tocava; sair antes deixa
	# recurso preso, e a Godot acusa erro.
	process_mode = Node.PROCESS_MODE_DISABLED
	for player: AudioStreamPlayer in find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	await get_tree().create_timer(HUSH_SECONDS).timeout
	get_tree().quit(code)


## Começa a fase escolhida. Em sala, só quem hospeda, com quem está pronto.
func play() -> void:
	if not lobby.is_open():
		_crowned = []
		_begin({1: who}, level, difficulty, rounds + 1)
	elif can_start():
		_begin_with_room()


## Da escolha para a fase, passando pela cena.
func enter() -> void:
	if lobby.is_open() and not can_start():
		return
	if CityStory.of(level) == null:
		play()
	else:
		open_place(&"before")


## A cena acabou. Em sala, só quem hospeda segue adiante e leva os outros.
func end_scene() -> void:
	if not multiplayer.is_server():
		return
	if ui.screen_id == &"after":
		open_map()
	elif lobby.is_open():
		# Quem entrou durante a cena fica com o personagem que a sala deu.
		_begin_with_room()
	else:
		play()


func can_start() -> bool:
	return multiplayer.is_server() and lobby.undecided() == null


func choose(wanted: Balance.Who) -> void:
	if lobby.is_open():
		lobby.choose(wanted)
	else:
		who = wanted


## Só cidade livre no mapa de quem escolhe.
func set_level(city: StringName) -> void:
	if not Journey.is_free(city, progress()):
		return
	level = city
	if lobby.is_open() and multiplayer.is_server():
		lobby.set_level(city)


## As cidades vencidas que valem agora: em sala, as de quem a abriu.
func progress() -> Dictionary[StringName, Vector2i]:
	return lobby.won if lobby.is_open() else Journey.saved()


func set_difficulty(how_hard: Balance.Difficulty) -> void:
	difficulty = how_hard
	if lobby.is_open() and multiplayer.is_server():
		lobby.set_difficulty(how_hard)


## Abre a sala do menu. O código aparece na tela da sala.
func create_room() -> void:
	if not await _new_session():
		return
	var attempt: int = _attempt
	session.peer_joined.connect(lobby.add)
	NetworkTime.after_client_sync.connect(lobby.mark_ready)
	var failure: EosRoom.Failure = EosRoom.Failure.NONE
	if _enet == "":
		failure = await _ask_epic("")
	else:
		session.ended.connect(_on_ended)
		if session.host(_port) != OK:
			failure = EosRoom.Failure.SERVICE
	if attempt != _attempt:
		return
	if failure != EosRoom.Failure.NONE:
		_give_up_room(failure)
		return
	lobby.open(who, difficulty, level)
	open_place(&"room")


## Entra numa sala. A tela muda quando chega a lista de quem está nela.
func join_room(code: String) -> void:
	if not await _new_session():
		return
	var attempt: int = _attempt
	var failure: EosRoom.Failure = EosRoom.Failure.NONE
	if _enet == "":
		failure = await _ask_epic(code)
	else:
		session.ended.connect(_on_ended)
		if EosRoom.normalize_code(code) != ENET_CODE:
			failure = EosRoom.Failure.WRONG_CODE
		elif session.join(_enet, _port) != OK:
			failure = EosRoom.Failure.SERVICE
	if attempt == _attempt and failure != EosRoom.Failure.NONE:
		_give_up_room(failure)


## Vazio em quem hospeda, com a sala aberta: a Epic a desfez e ninguém mais entra.
func room_code() -> String:
	if room != null:
		return room.code
	return ENET_CODE if _enet != "" else ""


## Sai da sala, ou desiste de entrar. Para quem hospeda, ela acaba para todos.
func leave_room() -> void:
	_attempt += 1
	# Quem sai não vê os outros partirem, e o próximo a hospedar também será o 1.
	NetworkIdentityServer.erase_peer(1)
	for peer: int in multiplayer.get_peers():
		NetworkIdentityServer.erase_peer(peer)
	if NetworkTime.after_client_sync.is_connected(lobby.mark_ready):
		NetworkTime.after_client_sync.disconnect(lobby.mark_ready)
	if session != null:
		# Antes de tudo: sair pela `EosRoom` também encerra a sessão.
		session.ended.disconnect(_on_ended)
	if room != null:
		room.leave()
		# Com um pedido no ar, quem aposenta o nó é quem espera a resposta.
		_closing = room
		if not room.is_busy():
			_retire(room)
		room = null
	if session != null:
		session.leave()
		# Fora da árvore já, para o nome `Session` ficar livre.
		remove_child(session)
		session.queue_free()
		session = null
	_gone.clear()
	pings.clear()
	_crowned = []
	_followed = &""
	lobby.clear()
	if arena != null and not arena.players.is_empty():
		_show_backdrop()
	_restart_clock()


## Muda a tela de quem hospeda e leva os convidados junto.
func open_place(place: StringName) -> void:
	_clear_level()
	lobby.go_to(place)
	ui.go(place)


## O mapa, já na próxima cidade a vencer.
func open_map() -> void:
	set_level(Journey.next(progress()))
	open_place(&"map")


## Depois da vitória: a cena de depois, que termina no mapa.
func next() -> void:
	if CityStory.of(level) == null:
		open_map()
	else:
		open_place(&"after")


## A mesma fase com as mesmas pessoas, do começo e com as vidas cheias.
func retry() -> void:
	if lobby.is_open():
		_begin_with_room()
		return
	var crew: Dictionary[int, int] = {}
	for player: Player in arena.players:
		crew[player.walker.id] = player.walker.who
	_begin.rpc(crew, level, difficulty, rounds + 1, _crowned)


## Da fase para o mapa ou, em grupo, para fora da sala.
func leave_level() -> void:
	if session != null:
		leave_room()
		ui.go(&"menu")
		return
	open_place(&"map")


## Com menu por cima, sozinho, a fase para.
func hold(on: bool) -> void:
	if arena != null:
		arena.halted = on and session == null


## Chave do nome da fase; com `_WON`, a frase de quando ela é vencida.
func level_key() -> String:
	return "CITY_" + level.to_upper()


## Para onde a câmera aponta sem ninguém jogando; sem argumento, a vista do menu.
func look(at: Vector3 = Vector3.INF) -> void:
	if arena.players.is_empty():
		_aim = at if at.is_finite() else arena.stage.level.start + MENU_AIM


## A fase sem ninguém, atrás do menu e das cenas.
func _show_backdrop() -> void:
	_set_arena(Arena.new(_load_level(), Balance.Difficulty.EASY, {}))
	look()
	music.change(&"menu")


## Tira quem jogava e mostra a cidade escolhida, se já não for ela.
func _clear_level() -> void:
	if not arena.players.is_empty() or arena.stage.level != _load_level():
		_show_backdrop()


func _set_arena(next: Arena) -> void:
	if arena != null:
		# Não usar `queue_free`: o netfox registra por chamada adiada e acusaria nó
		# fora da árvore.
		arena.free()
	arena = next
	arena.name = "Arena%d" % rounds
	view.world.add_child(arena)
	# A saída pode chegar antes do começo da fase que ainda conta com quem saiu.
	for id: int in _gone:
		arena.remove_player(id)


func _load_level() -> LevelData:
	return load(LevelData.path_of(level))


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
	if not which in LevelData.CITIES and which != LevelData.GRAY:
		push_error("fase desconhecida")
		return
	_say("")
	level = which
	rounds = number
	_ended_for = 0.0
	_set_arena(Arena.new(_load_level(), how_hard, crew, crowned))
	_aim = Vector3.INF
	music.change(level)
	ui.go(&"hud")


## Só a quem joga: quem espera na sala montaria uma fase sem a própria pessoa.
func _begin_with_room() -> void:
	var crew: Dictionary[int, int] = lobby.begin(level)
	for id: int in crew:
		if id != 1:
			_begin.rpc_id(id, crew, level, difficulty, rounds + 1, _crowned)
	_begin(crew, level, difficulty, rounds + 1, _crowned)


## O convidado vai para onde quem hospeda estiver. Quem chega no meio da fase espera
## na sala. `_begin` cuida de quem joga.
func _follow() -> void:
	var me: GameLobby.Member = lobby.me()
	if me == null:
		return
	who = me.who
	if multiplayer.is_server():
		return
	difficulty = lobby.difficulty
	if lobby.level in LevelData.CITIES:
		level = lobby.level
	var to: StringName = lobby.place
	if to == &"level" and not me.playing:
		to = &"room"
	elif not to in [&"level", &"room", &"map", &"pick", &"before", &"after"]:
		return
	if to == _followed:
		return
	_followed = to
	if to != &"level":
		_clear_level()
		ui.go(to)


## Falso se outro pedido, ou a desistência, passou na frente durante a espera.
func _new_session() -> bool:
	leave_room()
	var attempt: int = _attempt
	# Na sala, o netfox liga o relógio sozinho.
	NetworkTime.stop()
	# O laço do relógio anterior só morre quando acorda. Se achasse a sala nova aberta,
	# mediria a hora de quem hospeda antes de recebê-la.
	await get_tree().create_timer(NetworkTimeSynchronizer.sync_interval).timeout
	# Dois pedidos de login ao mesmo tempo atrapalham a Epic.
	while attempt == _attempt and is_instance_valid(_closing) and _closing.is_busy():
		await get_tree().process_frame
	if attempt != _attempt:
		return false
	session = Session.new()
	add_child(session)
	session.peer_left.connect(_on_left)
	return true


## Cria a sala, sem código, ou procura a do código.
func _ask_epic(code: String) -> EosRoom.Failure:
	var opening: EosRoom = EosRoom.new(session)
	# Depois da `EosRoom`: ela precisa saber do fim enquanto a sessão existe.
	session.ended.connect(_on_ended)
	var attempt: int = _attempt
	room = opening
	add_child(opening)
	get_tree().auto_accept_quit = false
	# Quem caiu ainda ocupa lugar na Epic por um tempo; com folga, volta logo. O teto
	# de verdade é o da `Session`.
	opening.max_players = Session.MAX_PLAYERS + Session.SPARE_SLOTS
	var failure: EosRoom.Failure
	if code == "":
		failure = await opening.host()
	else:
		failure = await opening.join(code)
	if attempt != _attempt:
		_retire(opening)
	return failure


## A Epic pode ainda estar apagando a sala: liberado agora, o nó não ouviria a resposta.
func _retire(old: EosRoom) -> void:
	if is_inside_tree():
		get_tree().create_timer(CLOSE_SECONDS).timeout.connect(old.queue_free)


func _give_up_room(failure: EosRoom.Failure) -> void:
	leave_room()
	ui.room_ended(failure, Session.Reason.CONNECT_FAILED)


func _restart_clock() -> void:
	NetworkTime.stop()
	# Quem sai antes de acertar o relógio deixa o `NetworkTime.start` esperando, e ele
	# acordaria junto com o da próxima sala.
	for pending: Dictionary in NetworkTimeSynchronizer.on_initial_sync.get_connections():
		NetworkTimeSynchronizer.on_initial_sync.disconnect(pending["callable"])
	# O netfox só notaria o fim da sala no quadro seguinte, e pararia o relógio ligado
	# aqui.
	NetworkEvents._process(0.0)
	NetworkTime.start()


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
	_gone.append(id)
	if multiplayer.is_server():
		lobby.remove(id)
	if ui.screen is HudScreen and arena.player_with(id) != null:
		(ui.screen as HudScreen).show_left(arena.player_with(id).walker.who)
	if arena != null:
		arena.remove_player(id)


## Sem quem hospeda, a sala acaba. Aberta por argumento, cada um segue sozinho.
func _on_ended(reason: Session.Reason) -> void:
	# Fechar o jogo também encerra a sala, com a árvore já sendo desmontada.
	if reason == Session.Reason.LEFT:
		return
	if not direct:
		leave_room()
		ui.room_ended(EosRoom.Failure.NONE, reason)
		return
	_go_alone(ENDINGS[reason])


func _go_alone(why: String) -> void:
	session.queue_free()
	session = null
	_restart_clock()
	play()
	_say(why)


## Venceu ou acabaram as vidas: a tela de fim ou, sem menu, a fase de novo.
func _watch_end(delta: float) -> void:
	if arena.stage.result == Stage.Result.NONE:
		return
	var hosting: bool = multiplayer.is_server()
	if hosting and _ended_for == 0.0 and arena.stage.result == Stage.Result.WON:
		_crowned = arena.stage.crowned()
		for id: int in arena.guests():
			_save_victory.rpc_id(id, arena.stage.found_shards())
		_save_victory(arena.stage.found_shards())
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
	if arena.is_boss_time() and arena.stage.result == Stage.Result.NONE:
		music.change(&"boss")
	var target: Vector3 = _focus()
	_aim = _aim.lerp(target, 1.0 - exp(-8.0 * delta)) if _aim.is_finite() else target
	view.look_at_point(_aim)


## Um pouco à frente de quem joga, para ver onde vai pousar.
func _focus() -> Vector3:
	var mine: Player = arena.player_with(multiplayer.get_unique_id())
	if mine == null:
		return _aim if _aim.is_finite() else arena.stage.level.start
	# Em cima da churrasqueira as duas bordas cabem na tela, porque a pedida se alterna.
	if arena.is_boss_time() and mine.position.x > arena.stage.boss.rims[0].data.top.x - 1.0:
		return arena.stage.boss.middle() + Vector3(0, 1.4, 0)
	return mine.position + Vector3(2, 0.5, 0)


func _setting(key: String) -> String:
	return ProjectSettings.get_setting("application/config/" + key)
