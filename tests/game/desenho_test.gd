extends GdUnitTestSuite

## Correção da rede no desenho: movimento normal passa inteiro, o resto aos poucos.

const LEVEL: LevelData = preload("res://data/gray.tres")


func test_normal_movement_is_drawn_whole() -> void:
	var to: Vector3 = Vector3(0.15, 0.2, 0)
	assert_vector(Arena.ease_to(Vector3.ZERO, to, Vector2(0.17, 0.3))).is_equal_approx(
		to, Vector3.ONE * 0.0001
	)


func test_correction_never_jumps_and_ends_in_place() -> void:
	var at: Vector3 = Vector3.ZERO
	var to: Vector3 = Vector3(1, -1, 0)
	for step: int in 20:
		var next: Vector3 = Arena.ease_to(at, to, Vector2(0.17, 0.3))
		assert_float(at.distance_to(next)).is_less(0.72)
		at = next
	assert_vector(at).is_equal_approx(to, Vector3.ONE * 0.01)


## Dois estados atrasados chegaram juntos e a caixa caindo ficou 1,2 m para trás. O
## medidor junta dois passos, então o que passa do possível neles é o salto visto.
func test_late_states_show_less_than_half_a_meter_in_two_steps() -> void:
	var reach: Vector2 = Arena.THING_SPEED / 30.0
	var at: Vector3 = Vector3.ZERO
	for step: int in 2:
		var to: Vector3 = Vector3.DOWN * (1.2 + reach.y * (step + 1))
		at = Arena.ease_to(at, to, reach)
	assert_float(absf(at.y) - reach.y * 2.0).is_less(JumpMeter.TOLERANCE)


func test_new_arena_is_drawn_in_place_at_once() -> void:
	var arena: Arena = _arena()
	for index: int in arena.stage.props.size():
		assert_vector(arena.shown_thing(index)).is_equal(arena.stage.props[index].home)
	assert_vector(arena.players[0].position).is_equal(arena.stage.world_of(arena.players[0].walker))


func test_returned_thing_never_shows_where_it_fell() -> void:
	var arena: Arena = _arena()
	var prop: Prop = arena.stage.props[0]
	prop.pos = Vector3(0, -20, 0)
	prop.on = Body.AIR
	prop.out_for = 1.0
	arena._note_places()
	prop.pos = prop.home
	prop.out_for = 0.0
	# O estado da rede chegou, mas os lugares ainda não foram guardados.
	arena._process(0.0)
	assert_bool(arena.is_thing_shown(0)).is_false()
	arena._note_places()
	arena._process(0.0)
	assert_bool(arena.is_thing_shown(0)).is_true()
	assert_vector(arena.shown_thing(0)).is_equal(prop.home)


func _arena(crew: Dictionary[int, int] = {1: 0}) -> Arena:
	var arena: Arena = Arena.new(LEVEL, Balance.Difficulty.MEDIUM, crew)
	add_child(arena)
	return auto_free(arena)


func test_who_leaves_the_room_drops_what_they_carried() -> void:
	var arena: Arena = _arena({1: 0, 2: 1})
	arena.stage.props[0].held_by = 2
	arena.remove_player(2)
	arena.stage.step_world(1.0 / 30.0)
	assert_int(arena.stage.props[0].held_by).is_equal(0)
	assert_int(arena.players.size()).is_equal(1)
	assert_object(arena.player_with(2)).is_null()


## Chão de enfeite não segura ninguém, então fica longe do que segura: mais que um pulo.
func test_painted_ground_is_out_of_reach() -> void:
	for city: StringName in LevelData.CITIES:
		var level: LevelData = load(LevelData.path_of(city))
		var hills: Dictionary[String, PackedVector3Array] = CityLook.of(level).hills
		for spots: PackedVector3Array in hills.values():
			for index: int in range(0, spots.size(), 2):
				for data: SolidData in level.solids:
					var gap: Vector3 = (data.top - spots[index]).abs()
					gap -= (data.size + spots[index + 1]) / 2.0
					var away: float = Vector2(maxf(gap.x, 0), maxf(gap.z, 0)).length()
					var where: String = (
						"%s: enfeite em %s perto de %s" % [city, spots[index], data.id]
					)
					if level.path.has(data.id):
						assert_float(away).override_failure_message(where).is_greater_equal(4.5)
					else:
						assert_float(away).override_failure_message(where).is_greater(0.2)
