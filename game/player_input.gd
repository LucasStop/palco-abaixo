class_name PlayerInput
extends Node

## Comandos de uma pessoa. Pertence a quem joga; o resto é de quem hospeda.

const TAPS: Array[StringName] = [&"jump", &"act", &"skill", &"push"]

## Com menu ou diálogo por cima, o personagem fica parado.
static var blocked: bool = false:
	set(value):
		if blocked and not value:
			_hold_over()
		blocked = value
## Botões que fecharam o menu e ainda estão apertados: só valem depois de soltos.
static var _stale: Dictionary[StringName, bool] = {}

## No plano do chão: x é o rumo da fase, y vem na direção da câmera.
var move: Vector2 = Vector2.ZERO
## Botão segurado. `Walker` percebe o toque.
var jump: bool = false
## Agarrar e arremessar. `Player` percebe o toque.
var act: bool = false
## Pancada do pedreiro. As outras habilidades usam o pulo.
var skill: bool = false
var push: bool = false
## Se a pessoa carrega algo, para o modo de segurar e soltar. Quem responde é `Player`.
var is_loaded: Callable = func() -> bool: return false

var _tapped: Dictionary[StringName, bool] = {}
var _was_holding: bool = false
## Toques de agarrar que faltam mandar no modo de segurar e soltar.
var _grabs: int = 0


func _ready() -> void:
	Controls.register()
	set_process(is_multiplayer_authority())
	if is_multiplayer_authority():
		NetworkTime.before_tick_loop.connect(gather)


## Guarda o toque até o próximo passo da rede, que é mais lento que a tela.
func _process(_delta: float) -> void:
	for action: StringName in TAPS:
		if not Input.is_action_pressed(action):
			_stale.erase(action)
		elif not blocked and Input.is_action_just_pressed(action):
			_tapped[action] = true


func gather() -> void:
	if blocked:
		move = Vector2.ZERO
		jump = false
		act = false
		skill = false
		push = false
		_was_holding = false
		_grabs = 0
		_tapped.clear()
		return
	move = Input.get_vector(&"left", &"right", &"up", &"down")
	jump = _is_down(&"jump")
	act = _grab()
	skill = _is_down(&"skill")
	push = _is_down(&"push")
	_tapped.clear()


func _is_down(action: StringName) -> bool:
	return _tapped.has(action) or (Input.is_action_pressed(action) and not _stale.has(action))


## `Walker` agarra e arremessa no toque. No modo de segurar, apertar manda um toque
## e soltar manda outro, se houver o que arremessar. Entre dois toques vai sempre um
## passo solto, senão o segundo não seria percebido.
func _grab() -> bool:
	var down: bool = _is_down(&"act")
	if not Options.current.hold_grab:
		return down
	if down and not _was_holding:
		_grabs += 1
	elif _was_holding and not down and is_loaded.call():
		_grabs += 1
	_was_holding = down
	if act or _grabs == 0:
		return false
	_grabs -= 1
	return true


static func _hold_over() -> void:
	for action: StringName in TAPS:
		if Input.is_action_pressed(action):
			_stale[action] = true
