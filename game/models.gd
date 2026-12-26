class_name Models
extends RefCounted

## Põe modelo ou bloco em cena com a luz do jogo (`toon.gdshader`).

const TOON: Shader = preload("res://game/shaders/toon.gdshader")
## As pessoas recebem mais luz ambiente, para o rosto não sumir.
const PEOPLE_LIGHT: float = 0.85
const SCENERY_LIGHT: float = 0.6


static func spawn(parent: Node, scene: PackedScene, ambient: float = SCENERY_LIGHT) -> Node3D:
	var model: Node3D = scene.instantiate()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var source: BaseMaterial3D = mesh.mesh.surface_get_material(0)
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = TOON
		paint.set_shader_parameter("albedo_texture", source.albedo_texture)
		paint.set_shader_parameter("ambient_energy", ambient)
		mesh.material_override = paint
	parent.add_child(model)
	return model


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
