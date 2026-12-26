class_name Figure
extends Node3D

## O corpo de um personagem, de frente para +x: modelo e animação. Só desenho.

## Na ordem de `Balance.Who`.
const SCENES: Array[PackedScene] = [
	preload("res://assets/models/costureira.glb"),
	preload("res://assets/models/sanfoneiro.glb"),
	preload("res://assets/models/feirante.glb"),
	preload("res://assets/models/pedreiro.glb"),
]
const BLEND: float = 0.08

var _animation: AnimationPlayer
## Segundos que faltam do gesto em curso.
var _busy: float = 0.0


func _init(who: Balance.Who) -> void:
	var model: Node3D = Models.spawn(self, SCENES[who], Models.PEOPLE_LIGHT)
	model.rotation_degrees.y = -90.0
	_animation = model.find_children("*", "AnimationPlayer", true, false)[0]
	pose(&"idle")


func _process(delta: float) -> void:
	_busy = maxf(0.0, _busy - delta)


## O que a pessoa está fazendo. Espera o gesto acabar, menos no colo de alguém.
func pose(what: StringName, pace: float = 1.0) -> void:
	if _busy > 0.0 and what != &"held":
		return
	_busy = 0.0
	if _animation.assigned_animation != what or not _animation.is_playing():
		_animation.play(what, BLEND)
	_animation.speed_scale = pace


## Um gesto que dura `seconds` e passa na frente do resto.
func gesture(what: StringName, seconds: float) -> void:
	_busy = seconds
	_animation.stop(true)
	_animation.play(what, BLEND)
	_animation.speed_scale = minf(4.0, _animation.current_animation_length / seconds)


func doing() -> StringName:
	return _animation.assigned_animation
