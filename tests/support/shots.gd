extends Node

## Abre o jogo numa janela com o robô jogando e grava imagens, para olhar o que o
## teste não vê: `godot --path . res://tests/support/shots.tscn -- <pasta> [0 a 3]`.

const EVERY: float = 1.0

var _main: Main
var _bot: Bot
var _shots: int = 0
var _since: float = 0.0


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
	_since += delta
	if _since < EVERY:
		return
	_since = 0.0
	var folder: String = OS.get_cmdline_user_args()[0]
	get_viewport().get_texture().get_image().save_png("%s/shot_%02d.png" % [folder, _shots])
	_shots += 1
	if _shots >= 40 or _main.arena.stage.is_home(_bot.walker):
		get_tree().quit()
