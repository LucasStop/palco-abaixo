class_name PlayerInput
extends Node

## Comandos de uma pessoa. Pertence a quem joga; o resto é de quem hospeda.

## No plano do chão: x é o rumo da fase, y vem na direção da câmera.
var move: Vector2 = Vector2.ZERO
## Botão segurado. `Walker` percebe o toque.
var jump: bool = false
## Agarrar e arremessar. `Player` percebe o toque.
var act: bool = false
## Pancada do pedreiro. As outras habilidades usam o pulo.
var skill: bool = false
var push: bool = false

var _tapped: Dictionary[StringName, bool] = {}


func _ready() -> void:
	Controls.register()
	set_process(is_multiplayer_authority())
	if is_multiplayer_authority():
		NetworkTime.before_tick_loop.connect(gather)


## Guarda o toque até o próximo passo da rede, que é mais lento que a tela.
func _process(_delta: float) -> void:
	for action: StringName in [&"jump", &"act", &"skill", &"push"]:
		if Input.is_action_just_pressed(action):
			_tapped[action] = true


func gather() -> void:
	move = Input.get_vector(&"left", &"right", &"up", &"down")
	jump = _is_down(&"jump")
	act = _is_down(&"act")
	skill = _is_down(&"skill")
	push = _is_down(&"push")
	_tapped.clear()


func _is_down(action: StringName) -> bool:
	return Input.is_action_pressed(action) or _tapped.has(action)
