class_name Models
extends RefCounted

## Põe modelo ou bloco em cena com a luz do jogo (`toon.gdshader`).

const TOON: Shader = preload("res://game/shaders/toon.gdshader")
## As pessoas recebem mais luz ambiente, para o rosto não sumir.
const PEOPLE_LIGHT: float = 0.85
const SCENERY_LIGHT: float = 0.6

static var _stills: Dictionary[String, ArrayMesh] = {}


static func spawn(parent: Node, scene: PackedScene, ambient: float = SCENERY_LIGHT) -> Node3D:
	var model: Node3D = scene.instantiate()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _paint_of(mesh, ambient)
	parent.add_child(model)
	return model


## Modelo sem animação numa malha só: um enfeite de vinte cubos custa um desenho.
static func still(scene: PackedScene) -> MeshInstance3D:
	var path: String = scene.resource_path
	if not _stills.has(path):
		var model: Node3D = scene.instantiate()
		var tool: SurfaceTool = SurfaceTool.new()
		var paint: ShaderMaterial = null
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if paint == null:
				paint = _paint_of(mesh, SCENERY_LIGHT)
			tool.append_from(mesh.mesh, 0, _place_in(model, mesh))
		var whole: ArrayMesh = tool.commit()
		whole.surface_set_material(0, paint)
		_stills[path] = whole
		model.free()
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = _stills[path]
	return node


static func _place_in(root: Node3D, node: Node3D) -> Transform3D:
	var at: Transform3D = node.transform
	while node.get_parent() != root and node != root:
		node = node.get_parent()
		at = node.transform * at
	return at


static func _paint_of(mesh: MeshInstance3D, ambient: float) -> ShaderMaterial:
	var source: BaseMaterial3D = mesh.mesh.surface_get_material(0)
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = TOON
	paint.set_shader_parameter("albedo_texture", source.albedo_texture)
	paint.set_shader_parameter("ambient_energy", ambient)
	return paint


## Textura que se repete pelo tamanho do bloco: `top` em cima, `side` nos lados.
static func block_paint(top: Texture2D, side: Texture2D) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = TOON
	paint.set_shader_parameter("tiled", true)
	paint.set_shader_parameter("albedo_texture", top)
	paint.set_shader_parameter("side_texture", side)
	return paint


static func flat_paint(color: Color) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = TOON
	paint.set_shader_parameter("color", color)
	return paint
