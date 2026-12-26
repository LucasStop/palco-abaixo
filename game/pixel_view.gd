class_name PixelView
extends SubViewportContainer

## Imagem de 360 linhas ampliada por número inteiro. Janela fora de 16:9 mostra mais
## cenário; nunca estica (DESIGN.md §3).

const LINES: int = 360
const HEIGHT_IN_METERS: float = 11.0
const ANGLE: Vector3 = Vector3(-35, -20, 0)
const FAR: float = 160.0
const BACK: float = 60.0

var world: SubViewport = SubViewport.new()
var camera: Camera3D = Camera3D.new()


func _init() -> void:
	stretch = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.own_world_3d = true
	add_child(world)
	_add_camera()
	_add_light()


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


static func zoom_for(window: Vector2i) -> int:
	return maxi(1, mini(floori(window.x / 480.0), floori(window.y / float(LINES))))


## Mira um ponto da fase. Anda de pixel em pixel, para o cenário parado não tremer.
func look_at_point(at: Vector3) -> void:
	var pixel: float = HEIGHT_IN_METERS / LINES
	var view: Vector3 = camera.basis.inverse() * at
	view.x = snappedf(view.x, pixel)
	view.y = snappedf(view.y, pixel)
	camera.position = camera.basis * view + camera.basis.z * BACK


## O pixel da janela onde aparece um ponto da fase.
func on_screen(at: Vector3) -> Vector2:
	return camera.unproject_position(at) * stretch_shrink


## De onde sai e para onde vai a linha de visão de um pixel da janela.
func ray_at(pixel: Vector2) -> Array[Vector3]:
	var at: Vector2 = pixel / stretch_shrink
	return [camera.project_ray_origin(at), camera.project_ray_normal(at)]


## A última coluna e a última linha podem passar da janela: melhor que esticar.
func _fit() -> void:
	var window: Vector2i = get_window().size
	var zoom: int = zoom_for(window)
	stretch_shrink = zoom
	size = (Vector2(window) / zoom).ceil() * zoom
	camera.size = HEIGHT_IN_METERS * (size.y / zoom) / LINES


func _add_camera() -> void:
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = FAR
	camera.rotation_degrees = ANGLE
	world.add_child(camera)
	look_at_point(Vector3.ZERO)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(2, 2)
	var ink: ShaderMaterial = ShaderMaterial.new()
	ink.shader = preload("res://game/shaders/outline.gdshader")
	ink.set_shader_parameter("ink", Color("#2B1A2F"))
	ink.render_priority = 100
	var outline: MeshInstance3D = MeshInstance3D.new()
	outline.mesh = quad
	outline.material_override = ink
	outline.extra_cull_margin = 16000.0
	outline.position.z = -2.0
	camera.add_child(outline)


func _add_light() -> void:
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color("#8FD0E0")
	world.add_child(sky)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("#FFF0D0")
	sun.light_energy = 0.8
	sun.rotation_degrees = Vector3(-52, 28, 0)
	sun.shadow_enabled = true
	sun.shadow_blur = 0.0
	sun.shadow_bias = 0.1
	sun.shadow_normal_bias = 2.0
	sun.directional_shadow_max_distance = 120.0
	world.add_child(sun)
