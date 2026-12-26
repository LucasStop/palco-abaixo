extends Node

## Fotografa modelos na câmera do jogo, para conferir a arte antes de pôr na fase:
## `godot --path . res://tests/visual/models.tscn -- <pasta> [nome ou nome:animação ...]`.

const FOLDER: String = "res://assets/models/"

var _view: PixelView = PixelView.new()


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var folder: String = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	get_window().size = Vector2i(960, 720)
	add_child(_view)
	for what: String in args.slice(1):
		var id: String = what.get_slice(":", 0)
		var model: Node3D = Models.spawn(_view.world, load(FOLDER + id + ".glb"), 0.75)
		var box: AABB = _box(model)
		_view.look_at_point(box.get_center())
		_view.camera.size = maxf(2.6, maxf(box.size.y, box.size.x) * 1.7)
		if what.contains(":"):
			var player: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
			player.play(what.get_slice(":", 1))
			player.seek(player.current_animation_length * 0.3, true)
			player.pause()
			model.rotation_degrees.y = 200
			_view.camera.size = 3.4
			_view.look_at_point(Vector3(0, 0.9, 0))
		else:
			model.rotation_degrees.y = 200 if box.size.y < 2.2 and id.ends_with("o") else 0.0
		for frame: int in 3:
			await get_tree().process_frame
		RenderingServer.force_draw(false)
		var picture: Image = get_viewport().get_texture().get_image()
		picture.save_png("%s/%s.png" % [folder, what.replace(":", "-")])
		model.free()
	get_tree().quit()


func _box(model: Node3D) -> AABB:
	var box: AABB = AABB()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var own: AABB = mesh.global_transform * mesh.get_aabb()
		box = own if box.size == Vector3.ZERO else box.merge(own)
	return box
