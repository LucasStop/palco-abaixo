class_name Tableau
extends Node3D

## Uma `StoryShot` montada. Nada aqui segura ninguém nem entra na rede.


func _init(shot: StoryShot) -> void:
	if shot.look != null:
		add_child(Scenery.new(shot.look))
	for who: int in shot.people:
		var spot: Vector4 = shot.people[who]
		var figure: Figure = Figure.new(who as Balance.Who)
		figure.position = Vector3(spot.x, spot.y, spot.z)
		figure.rotation_degrees.y = spot.w
		figure.pose(shot.poses.get(who, &"idle"))
		add_child(figure)
