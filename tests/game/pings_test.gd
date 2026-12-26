extends GdUnitTestSuite

## GDD §5: apontar um lugar. O pedido do convidado vem da rede e não é confiável.

var _main: Main


func before_test() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	_main = auto_free(load(path).instantiate())
	_main.direct = true
	add_child(_main)
	NetworkTime.stop()


func _near() -> Vector3:
	return _main.arena.stage.level.start + Vector3(2, 0, 0)


func test_a_place_shows_and_goes_away_without_touching_the_level() -> void:
	var before: Array = _main.arena.stage.walkers[0].pack()
	_main.pings.point(_near())
	assert_vector(_main.pings.spots[1]).is_equal(_near())
	_main.pings._process(_main.arena.stage.balance.ping_seconds + 0.1)
	assert_dict(_main.pings.spots).is_empty()
	assert_array(_main.arena.stage.walkers[0].pack()).is_equal(before)


func test_strange_places_are_refused() -> void:
	var far: Vector3 = Vector3(_main.arena.stage.balance.ping_reach + 1.0, 0, 0)
	for at: Vector3 in [Vector3(NAN, 0, 0), Vector3.INF, _near() + far]:
		_main.pings._accept(1, at)
	_main.pings._accept(99, _near())
	assert_dict(_main.pings.spots).is_empty()


func test_no_one_floods_the_screen() -> void:
	_main.pings.point(_near())
	_main.pings.point(_near() + Vector3.RIGHT)
	assert_vector(_main.pings.spots[1]).is_equal(_near())


func test_the_mouse_points_at_the_floor_it_sees() -> void:
	var stage: Stage = _main.arena.stage
	var goal: Vector3 = stage.level.start
	var way: Vector3 = Vector3(0, -1, -1).normalized()
	var found: Vector3 = Pings.floor_on_ray(stage, goal - way * 40.0, way, 0.0)
	assert_vector(found).is_equal_approx(goal, Vector3(0.2, 0.2, 0.2))
