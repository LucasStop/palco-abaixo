class_name Music
extends AudioStreamPlayer

## A faixa do menu ou da cidade. A mesma faixa segue tocando de uma tela para outra.

const PATH: String = "res://assets/audio/music/%s.ogg"
## A música foi gravada mais alta que os efeitos.
const LEVEL: float = -9.0
const FADE: float = 0.6

var track: StringName = &""

var _fade: Tween


func _init() -> void:
	bus = &"Music"
	volume_db = LEVEL


## Vazio, ou nome sem faixa, silencia.
func change(to: StringName) -> void:
	if to == track:
		return
	track = to
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	if playing:
		_fade.tween_property(self, "volume_db", -60.0, FADE)
	_fade.tween_callback(_start)


func _start() -> void:
	stop()
	volume_db = LEVEL
	if track != &"" and ResourceLoader.exists(PATH % track):
		stream = load(PATH % track)
		play()
