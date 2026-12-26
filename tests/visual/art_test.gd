extends Node

## Teste de arte (issue #12): Costureira, saco, boia e um trecho de Torres. Cena
## solta, sem regra de jogo. Com `-- PASTA` grava uma captura por pose e sai.

const MODELS: String = "res://assets/models/"
const TEXTURES: String = "res://assets/textures/"
const FLAG_COLORS: Array[Color] = [
	Color("#D7263D"), Color("#F9B233"), Color("#1F6F54"), Color("#FFF3DC")
]

var _view: PixelView = PixelView.new()


func _ready() -> void:
	add_child(_view)
	_scenery()
	var who: Node3D = _model("costureira", Vector3(-0.4, 0, 0.6), 0.0, Models.PEOPLE_LIGHT)
	who.rotation_degrees.y = -155
	_disc(Vector3(-0.4, 0.02, 0.6))
	_view.look_at_point(Vector3(2.2, 0.4, 0))
	var folder: String = "".join(OS.get_cmdline_user_args())
	var player: AnimationPlayer = who.find_children("*", "AnimationPlayer", true, false)[0]
	if folder == "":
		player.play("idle")
		return
	for pose: String in ["idle", "walk", "carry", "glide"]:
		player.play(pose)
		player.advance(0.12)
		player.pause()
		who.position.y = 1.4 if pose == "glide" else 0.0
		for frame: int in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, pose])
	get_tree().quit()


func _scenery() -> void:
	var sea: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(200, 200)
	sea.mesh = plane
	sea.position.y = -1.6
	var water: ShaderMaterial = ShaderMaterial.new()
	water.shader = preload("res://game/shaders/sea.gdshader")
	sea.material_override = water
	_view.world.add_child(sea)
	_block(Vector3(-4, 0, 0), Vector3(10, 2, 6), "areia", "areia")
	_block(Vector3(12.5, 0, 0), Vector3(5, 2.6, 6), "areia", "falesia")
	# As falésias ficam atrás do caminho e não entram na conta do pulo.
	_block(Vector3(-7, 3.4, -7.5), Vector3(7, 7, 6), "grama", "falesia")
	_block(Vector3(0.5, 5.0, -9.5), Vector3(5, 9, 5), "grama", "falesia")
	_block(Vector3(13, 4.0, -9), Vector3(7, 8, 6), "grama", "falesia")
	_block(Vector3(5.6, -0.4, -5.2), Vector3(3.4, 2, 2.6), "grama", "falesia")
	_model("farol", Vector3(5.6, -0.4, -5.2)).scale = Vector3.ONE * 0.55
	for x: float in [3.0, 7.4]:
		_buoy(Vector3(x, 0, 0), Vector3(3, 0.6, 4))
	_model("saco", Vector3(-2.6, 0, 1.7))
	_model("saco", Vector3(7.4, 0, 0.8))
	_model("guarda_sol", Vector3(-3.6, 0, -1.6))
	_model("pedaco", Vector3(3.0, 0.7, 0))
	_bunting(Vector3(-6, 3.4, -2.8), Vector3(0.6, 3.4, -2.8))


## Estrado de madeira sobre quatro boias: a madeira diz onde pisar, a boia diz que afunda.
func _buoy(top: Vector3, size: Vector3) -> void:
	_block(top, Vector3(size.x, 0.3, size.z), "madeira", "madeira")
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var ring: Node3D = _model(
			"boia",
			top + Vector3(corner.x * (size.x / 2 - 0.2), -0.04, corner.y * (size.z / 2 - 0.2))
		)
		ring.scale = Vector3.ONE * 0.9


func _block(top: Vector3, size: Vector3, over: String, side: String) -> void:
	var block: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	block.mesh = mesh
	block.position = top + Vector3.DOWN * size.y / 2
	block.material_override = Models.block_paint(
		load(TEXTURES + over + ".png"), load(TEXTURES + side + ".png")
	)
	_view.world.add_child(block)


func _model(
	id: String, at: Vector3, turn: float = 0.0, light: float = Models.SCENERY_LIGHT
) -> Node3D:
	var model: Node3D = Models.spawn(_view.world, load(MODELS + id + ".glb"), light)
	model.position = at
	model.rotation_degrees.y = turn
	return model


## Sombra de pouso: disco escuro sempre embaixo de quem joga.
func _disc(at: Vector3) -> void:
	var disc: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.42
	mesh.bottom_radius = 0.42
	mesh.height = 0.02
	disc.mesh = mesh
	disc.material_override = Models.flat_paint(Color("#6B4A3A"))
	_view.world.add_child(disc)
	disc.position = at


## Dois mastros e um varal de bandeirinhas que cede no meio.
func _bunting(from: Vector3, to: Vector3) -> void:
	for end: Vector3 in [from, to]:
		var pole: MeshInstance3D = MeshInstance3D.new()
		var post: BoxMesh = BoxMesh.new()
		post.size = Vector3(0.14, end.y, 0.14)
		pole.mesh = post
		pole.material_override = Models.flat_paint(Color("#8F5630"))
		_view.world.add_child(pole)
		pole.position = end + Vector3.DOWN * end.y / 2
	var count: int = 11
	for index: int in count:
		var rope: MeshInstance3D = MeshInstance3D.new()
		var line: BoxMesh = BoxMesh.new()
		var one: Vector3 = _hang(from, to, index / float(count))
		var two: Vector3 = _hang(from, to, (index + 1.0) / count)
		line.size = Vector3(0.05, 0.05, one.distance_to(two))
		rope.mesh = line
		rope.material_override = Models.flat_paint(Color("#2B1A2F"))
		_view.world.add_child(rope)
		rope.look_at_from_position((one + two) / 2, two)
	for index: int in count:
		var along: float = (index + 0.5) / count
		var flag: MeshInstance3D = MeshInstance3D.new()
		flag.mesh = _flag_mesh()
		flag.material_override = Models.flat_paint(FLAG_COLORS[index % FLAG_COLORS.size()])
		_view.world.add_child(flag)
		flag.position = _hang(from, to, along)


func _hang(from: Vector3, to: Vector3, along: float) -> Vector3:
	return from.lerp(to, along) + Vector3.DOWN * sin(along * PI) * 0.7


## Bandeirinha de festa: retângulo com o corte em V embaixo, dos dois lados.
func _flag_mesh() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3] = [
		Vector3(-0.22, 0, 0),
		Vector3(0.22, 0, 0),
		Vector3(0.22, -0.6, 0),
		Vector3(0, -0.4, 0),
		Vector3(-0.22, -0.6, 0)
	]
	for index: int in [0, 1, 3, 1, 2, 3, 0, 3, 4, 0, 3, 1, 1, 3, 2, 0, 4, 3]:
		tool.set_normal(Vector3(0, 0.6, 0.8))
		tool.add_vertex(points[index])
	return tool.commit()
