extends GdUnitTestSuite

## GDD §9: toda ação importante responde uma vez em som, com o equivalente na imagem,
## e todo som pedido existe.

const DELTA: float = 1.0 / 30.0
const START: Vector3 = Vector3(-3, 0, 0)

var arena: Arena
var captions: Array[String] = []


func after_test() -> void:
	NetworkTime.stop()


func test_every_sound_asked_for_exists() -> void:
	var asked: Array[StringName] = [&"fall", &"splash", &"throw", &"grab", &"piece", &"flag"]
	asked.append_array([&"danger", &"life_lost", &"goal", &"latch", &"lift_loop", &"lift_stop"])
	asked.append_array([&"creak_loop", &"glide_loop", &"slide_loop", &"sack_drop"])
	asked.append_array([&"power_on", &"power_off", &"grill_tip", &"skewer_loop", &"crown"])
	asked.append_array(LevelEffects.PUFFS.keys())
	for who: String in LevelEffects.STEPS:
		for index: int in 3:
			asked.append(&"step_%s_%d" % [who, index + 1])
	for sound: StringName in asked:
		assert_bool(ResourceLoader.exists(LevelEffects.DIR % sound)).is_true()
	for city: StringName in LevelData.CITIES + [&"menu", &"boss"]:
		assert_bool(ResourceLoader.exists(Music.PATH % city)).is_true()


func test_jump_and_landing_sound_once_each() -> void:
	_open([Balance.Who.VENDOR])
	_run(2)
	_keys().jump = true
	_run(40)
	assert_array(_heard()).is_equal([&"jump", &"land"])


func test_steps_follow_the_distance_walked() -> void:
	_open([Balance.Who.MASON])
	_run(2)
	_keys().move = Vector2.RIGHT
	_run(24)
	assert_int(_heard().size()).is_equal(3)
	assert_str(_heard()[0]).starts_with("step_builder_")


func test_slam_sounds_once_and_puffs() -> void:
	_open([Balance.Who.MASON])
	_run(2)
	_keys().skill = true
	_run(20)
	assert_int(_heard().count(&"slam")).is_equal(1)
	assert_int(_puffs()).is_greater(0)


func test_plate_piece_and_flag_sound_with_a_caption() -> void:
	_open([Balance.Who.MASON])
	_run(2)
	for piece: Piece in arena.stage.pieces:
		if piece.data.kind == SolidData.Kind.PLATE:
			arena.stage.place(arena.stage.walkers[0], piece.data.top)
			break
	_run(5)
	assert_int(_heard().count(&"latch")).is_equal(1)
	assert_array(captions).contains(["CAP_GATE"])
	arena.stage.place(arena.stage.walkers[0], arena.stage.level.flags[0])
	_run(3)
	assert_int(_heard().count(&"flag")).is_equal(1)
	arena.stage.taken[0] = 1
	_run(2)
	assert_int(_heard().count(&"piece")).is_equal(1)
	assert_array(captions).contains(["CAP_PIECE"])


func test_buoy_near_its_limit_creaks_until_relieved() -> void:
	_open([Balance.Who.MASON])
	var buoy: Piece = arena.stage.piece_named(&"buoy_1")
	_run(2)
	buoy.value = -2.4
	assert_bool(buoy.is_strained(arena.stage.balance)).is_true()
	arena.stage.place(arena.stage.walkers[0], buoy.data.top + Vector3.DOWN * 2.4)
	arena._note_places()
	arena.players[0].snap()
	arena._process(0.0)
	arena.effects._process(DELTA)
	assert_array(_heard()).contains([&"creak_loop"])
	assert_array(captions).contains(["CAP_CREAK"])
	_run(90)
	assert_bool(arena.effects._loops[&"creak_loop"].playing).is_false()


func test_falling_sounds_once() -> void:
	_open([Balance.Who.VENDOR])
	_run(2)
	arena.stage.place(arena.stage.walkers[0], Vector3(-3, -30, 40))
	_run(10)
	assert_int(_heard().count(&"fall")).is_equal(1)
	assert_int(_heard().count(&"life_lost")).is_equal(1)
	assert_array(captions).contains(["CAP_FALL"])


func test_grill_creaks_tips_and_sounds_once() -> void:
	_open([Balance.Who.MASON], "porto_alegre")
	_run(2)
	var boss: Boss = arena.stage.boss
	arena.stage.place(arena.stage.walkers[0], boss.asked().data.top)
	_run(10)
	assert_array(_heard()).contains([&"skewer_loop"])
	assert_array(captions).contains(["CAP_GRILL"])
	assert_int(_heard().count(&"grill_tip")).is_equal(0)
	_run(60)
	assert_int(boss.turned).is_equal(1)
	assert_int(_heard().count(&"grill_tip")).is_equal(1)
	assert_int(captions.count("CAP_GRILL_TIP")).is_equal(1)


func test_the_crown_sounds_when_the_level_begins() -> void:
	_open([Balance.Who.VENDOR], "gray", [1])
	assert_array(_heard()).is_equal([&"crown"])
	_open([Balance.Who.VENDOR])
	assert_array(_heard()).is_empty()


func _open(crew: Array[int], level: String = "gray", crowned: PackedInt32Array = []) -> void:
	if arena != null and is_instance_valid(arena):
		arena.free()
	var by_id: Dictionary[int, int] = {}
	for who: int in crew:
		by_id[by_id.size() + 1] = who
	arena = auto_free(
		Arena.new(load("res://data/%s.tres" % level), Balance.Difficulty.MEDIUM, by_id, crowned)
	)
	add_child(arena)
	captions.clear()
	arena.effects.noted.connect(func(key: String) -> void: captions.append(key))
	arena.stage.place(arena.stage.walkers[0], START)
	for player: Player in arena.players:
		player.snap()


func _keys() -> PlayerInput:
	return arena.players[0].input


func _heard() -> Array[StringName]:
	return arena.effects.heard


func _puffs() -> int:
	return arena.effects.find_children("*", "CPUParticles3D", true, false).size()


func _run(steps: int) -> void:
	for _step: int in steps:
		for player: Player in arena.players:
			player.simulate(DELTA)
			player.note_act()
		arena.stage.step_world(DELTA)
		arena._note_places()
		arena._process(0.0)
		arena.effects._process(DELTA)
