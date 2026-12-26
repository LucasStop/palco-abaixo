class_name Main
extends Node

## Cena principal. No protótipo a fase abre direto, sem menu: 1 a 4 trocam o
## personagem e F1 a F3 a dificuldade, recomeçando a fase.
##
## Na rede local, para testar: `-- --host --players=2` em quem hospeda e
## `-- --join=ENDEREÇO` nos outros. `--who=0..3`, `--port=N` e, em quem hospeda,
## `--difficulty=0..2` são opcionais.

## Quanto o resultado fica na tela antes de recomeçar.
const END_SECONDS: float = 1.5
const LEVEL: String = "res://data/gray.tres"
const WHO_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4]
## Texto de depuração, na ordem de `Balance.Who` e das teclas 1 a 4.
const WHO_NOTES: Array[String] = [
	"1 Costureira: segure pular no ar para planar",
	"2 Sanfoneiro: pule de novo no ar",
	"3 Feirante: arremessa mais longe",
	"4 Pedreiro: Ctrl ou B no chão dá a pancada que afunda",
]
const DIFFICULTY_KEYS: Array[Key] = [KEY_F1, KEY_F2, KEY_F3]

var arena: Arena
var who: Balance.Who = Balance.Who.SEAMSTRESS
var difficulty: Balance.Difficulty = Balance.Difficulty.MEDIUM
var session: Session
## Quantas vezes a fase começou.
var rounds: int = 0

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
	if options.has("--host") or options.has("--join"):
		_open_room(options)
	else:
		NetworkTime.start()
		play_alone()


func _exit_tree() -> void:
	NetworkTime.stop()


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
	rounds = number
	_ended_for = 0.0
	arena = Arena.new(load(LEVEL), how_hard, crew, crowned)
	arena.name = "Arena%d" % number
	add_child(arena)


func _open_room(options: Dictionary[String, String]) -> void:
	session = Session.new()
	add_child(session)
	session.ended.connect(_on_ended)
	session.peer_left.connect(_on_left)
	var port: int = options.get("--port", str(Session.PORT)).to_int()
	if options.has("--join"):
		session.join(options["--join"], port)
		return
	_players = clampi(options.get("--players", "2").to_int(), 2, Session.MAX_PLAYERS)
	session.capacity = _players
	NetworkTime.after_client_sync.connect(func(_id: int) -> void: _gather())
	if session.host(port) != OK:
		push_error("porta %d ocupada" % port)
		get_tree().quit(1)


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
