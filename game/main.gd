class_name Main
extends Node

## Cena principal. No protótipo a fase abre direto, sem menu: 1 a 4 trocam o
## personagem e F1 a F3 a dificuldade, recomeçando a fase.

const LEVEL: String = "res://data/gray.tres"
const WHO_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4]
const DIFFICULTY_KEYS: Array[Key] = [KEY_F1, KEY_F2, KEY_F3]

var arena: Arena
var who: Balance.Who = Balance.Who.SEAMSTRESS
var difficulty: Balance.Difficulty = Balance.Difficulty.MEDIUM

var _camera: Camera3D = Camera3D.new()


func _ready() -> void:
	print("%s %s" % [_setting("name"), _setting("version")])
	_add_view()
	NetworkTime.start()
	play_alone()


func _exit_tree() -> void:
	NetworkTime.stop()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode in WHO_KEYS:
		who = WHO_KEYS.find(key.keycode) as Balance.Who
	elif key.keycode in DIFFICULTY_KEYS:
		difficulty = DIFFICULTY_KEYS.find(key.keycode) as Balance.Difficulty
	else:
		return
	play_alone()


func play_alone() -> void:
	if arena != null:
		arena.free()
	arena = Arena.new(load(LEVEL), difficulty, {1: who})
	add_child(arena)


func _process(delta: float) -> void:
	var target: Vector3 = _focus()
	_camera.position = _camera.position.lerp(target, 1.0 - exp(-8.0 * delta))


## Um pouco à frente de quem joga, para ver onde vai pousar.
func _focus() -> Vector3:
	var at: Vector3 = arena.players[0].position + Vector3(2, 0.5, 0)
	return at + _camera.basis.z * 30.0


func _add_view() -> void:
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 11.0
	_camera.rotation_degrees = Vector3(-35, -20, 0)
	add_child(_camera)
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
