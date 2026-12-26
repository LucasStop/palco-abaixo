class_name Scenery
extends Node3D

## O cenário parado de uma cidade, montado de um `CityLook`. Nada aqui segura ninguém.

const TEXTURES: String = "res://assets/textures/%s.png"
const MODELS: String = "res://assets/models/%s.glb"
const FLAG_COLORS: Array[Color] = [
	Color("#D7263D"), Color("#F9B233"), Color("#1F6F54"), Color("#FFF3DC")
]
const FLAGS_PER_METER: float = 1.6


func _init(look: CityLook) -> void:
	if is_finite(look.sea):
		add_child(_sea(look.sea, look.sea_colors))
	for paint: String in look.hills:
		var spots: PackedVector3Array = look.hills[paint]
		for index: int in range(0, spots.size(), 2):
			var hill: MeshInstance3D = block(spots[index + 1], paint)
			hill.position = spots[index] + Vector3.DOWN * spots[index + 1].y / 2.0
			add_child(hill)
	for id: StringName in look.models:
		for spot: Vector4 in look.models[id]:
			var model: MeshInstance3D = still(id)
			model.position = Vector3(spot.x, spot.y, spot.z)
			model.rotation_degrees.y = spot.w
			add_child(model)
	for index: int in range(0, look.bunting.size(), 2):
		add_child(bunting(look.bunting[index], look.bunting[index + 1]))


static func still(id: StringName) -> MeshInstance3D:
	return Models.still(load(MODELS % id))


## Caixa com o centro na origem. `paint` é "cima/lados".
static func block(size: Vector3, paint: String) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Models.block_paint(
		load(TEXTURES % paint.get_slice("/", 0)), load(TEXTURES % paint.get_slice("/", 1))
	)
	return node


## Dois mastros e um varal de bandeirinhas que cede no meio, numa malha só. `from` e
## `to` são os pés dos mastros.
static func bunting(from: Vector3, to: Vector3, height: float = 3.4) -> MeshInstance3D:
	var count: int = maxi(3, roundi(from.distance_to(to) * FLAGS_PER_METER))
	var wood: SurfaceTool = _tool()
	var rope: SurfaceTool = _tool()
	var cloths: Array[SurfaceTool] = []
	for color: Color in FLAG_COLORS:
		cloths.append(_tool())
	var top: Vector3 = Vector3.UP * height
	for foot: Vector3 in [from, to]:
		_add_box(wood, Vector3(0.14, height, 0.14), Transform3D(Basis.IDENTITY, foot + top / 2.0))
	for index: int in count:
		var one: Vector3 = _hang(from + top, to + top, index / float(count))
		var two: Vector3 = _hang(from + top, to + top, (index + 1.0) / count)
		var along: Transform3D = Transform3D(Basis.IDENTITY, (one + two) / 2.0).looking_at(two)
		_add_box(rope, Vector3(0.05, 0.05, one.distance_to(two)), along)
		_add_flag(cloths[index % cloths.size()], (one + two) / 2.0, (to - from).normalized())
	var node: MeshInstance3D = MeshInstance3D.new()
	var mesh: ArrayMesh = ArrayMesh.new()
	node.mesh = mesh
	var colors: Array[Color] = [Color("#8F5630"), Color("#2B1A2F")]
	colors.append_array(FLAG_COLORS)
	var tools: Array[SurfaceTool] = [wood, rope]
	tools.append_array(cloths)
	for index: int in tools.size():
		if index - 2 < count:
			tools[index].commit(mesh)
			mesh.surface_set_material(
				mesh.get_surface_count() - 1, Models.flat_paint(colors[index])
			)
	return node


static func _tool() -> SurfaceTool:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


static func _add_box(tool: SurfaceTool, size: Vector3, at: Transform3D) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	tool.append_from(box, 0, at)


static func _hang(from: Vector3, to: Vector3, along: float) -> Vector3:
	return from.lerp(to, along) + Vector3.DOWN * sin(along * PI) * 0.7


## Bandeirinha de festa: retângulo com o corte em V embaixo, dos dois lados.
static func _add_flag(tool: SurfaceTool, at: Vector3, side: Vector3) -> void:
	var points: Array[Vector3] = [
		side * -0.22,
		side * 0.22,
		side * 0.22 + Vector3.DOWN * 0.6,
		Vector3.DOWN * 0.4,
		side * -0.22 + Vector3.DOWN * 0.6
	]
	for index: int in [0, 1, 3, 1, 2, 3, 0, 3, 4, 0, 3, 1, 1, 3, 2, 0, 4, 3]:
		tool.set_normal(Vector3(0, 0.6, 0.8))
		tool.set_uv(Vector2.ZERO)
		tool.add_vertex(at + points[index])


static func _sea(height: float, colors: PackedColorArray) -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(600, 300)
	var water: ShaderMaterial = ShaderMaterial.new()
	water.shader = preload("res://game/shaders/sea.gdshader")
	water.set_shader_parameter("still", Options.current.reduce_motion)
	for index: int in colors.size():
		water.set_shader_parameter(["deep", "shallow", "foam"][index], colors[index])
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = plane
	node.material_override = water
	node.position.y = height
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
