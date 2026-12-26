extends Node

## Abre o jogo numa janela com o robô jogando e grava imagens, para olhar o que o
## teste não vê, e mede os quadros:
## `godot --path . res://tests/support/shots.tscn -- <pasta> [0 a 3] [--level=torres]`.

const EVERY: float = 1.0
## Quadro que passa disto é atraso visível, a 60 por segundo.
const LATE: float = 0.025
## Quadros ignorados no começo e depois de cada imagem, que trava para gravar.
const SKIP: int = 5

var _main: Main
var _bot: Bot
var _shots: int = 0
var _since: float = 0.0
var _skip: int = 60
var _frames: PackedFloat32Array = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_main = load("res://game/main.tscn").instantiate()
	_main.who = (args[1].to_int() if args.size() > 1 else 3) as Balance.Who
	_main.direct = true
	add_child(_main)
	var player: Player = _main.arena.players[0]
	NetworkTime.before_tick_loop.disconnect(player.input.gather)
	_bot = Bot.new(_main.arena.stage, player.walker)
	NetworkTime.before_tick.connect(_play)


func _play(_delta: float, _tick: int) -> void:
	_bot.think()
	_main.arena.players[0].input.move = _bot.move
	_main.arena.players[0].input.jump = _bot.jump
	_main.arena.players[0].input.act = _bot.act


func _process(delta: float) -> void:
	_skip -= 1
	if _skip < 0:
		_frames.append(delta)
	_since += delta
	if _since < EVERY:
		return
	_since = 0.0
	_skip = maxi(_skip, SKIP)
	var folder: String = OS.get_cmdline_user_args()[0]
	get_viewport().get_texture().get_image().save_png("%s/shot_%02d.png" % [folder, _shots])
	_shots += 1
	var is_over: bool = _main.arena.stage.result != Stage.Result.NONE
	if _shots >= 60 or is_over or _main.arena.stage.is_home(_bot.walker):
		_report()
		get_tree().quit()


func _report() -> void:
	var total: float = 0.0
	var late: int = 0
	for frame: float in _frames:
		total += frame
		late += int(frame > LATE)
	print(
		(
			"quadros: %d, média %.1f por segundo, atrasados %d, desenhos %d"
			% [
				_frames.size(),
				_frames.size() / total,
				late,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			]
		)
	)
