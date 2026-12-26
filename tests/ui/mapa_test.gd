extends GdUnitTestSuite

## US-15 e US-16: que cidade está livre, o mapa de quem abriu a sala e a cena que só
## acaba quando todos aceitam.

const GUEST: int = 7
const SAVE: String = "user://mapa_test_%d.json"

var _main: Main


func before_test() -> void:
	Options.current.license = LicenseScreen.VERSION
	ProgressFile.path = SAVE % OS.get_process_id()
	_main = auto_free((load("res://game/main.tscn") as PackedScene).instantiate())
	add_child(_main)
	NetworkTime.stop()


func after_test() -> void:
	for suffix: String in ["", ".bak"]:
		DirAccess.remove_absolute(ProgressFile.path + suffix)
	ProgressFile.path = ""
	Options.current.license = ""


func _won(count: int) -> Dictionary[StringName, Vector2i]:
	var won: Dictionary[StringName, Vector2i] = {}
	for index: int in count:
		won[Journey.STATE[index]] = Vector2i(1, 5)
	return won


func _id() -> StringName:
	return _main.ui.screen_id


func _scene() -> SceneScreen:
	return _main.ui.screen as SceneScreen


func _open_room() -> void:
	_main.lobby.open(Balance.Who.SEAMSTRESS, Balance.Difficulty.MEDIUM, &"torres")
	_main.lobby.add(GUEST)
	_main.lobby.mark_ready(GUEST)
	_main.lobby._give(GUEST, Balance.Who.MASON)


func test_cities_open_in_order_and_the_won_ones_stay_open() -> void:
	for count: int in Journey.STATE.size() + 1:
		for index: int in Journey.STATE.size():
			var city: StringName = Journey.STATE[index]
			var expected: bool = index <= count and city in LevelData.CITIES
			assert_bool(Journey.is_free(city, _won(count))).is_equal(expected)
	assert_bool(Journey.is_free(&"gray", _won(5))).is_false()


## Um arquivo mexido à mão pode ter uma cidade vencida fora de ordem.
func test_a_city_won_out_of_order_can_be_repeated() -> void:
	for city: StringName in LevelData.CITIES:
		assert_bool(Journey.is_free(city, {city: Vector2i(0, 0)})).is_true()


## US-15: a vitória libera a próxima, que o mapa já traz escolhida.
func test_the_map_starts_at_the_next_city() -> void:
	_main.open_map()
	assert_str(_main.level).is_equal("torres")
	ProgressFile.record(&"torres", Balance.Difficulty.EASY, [0, 2])
	_main.open_map()
	assert_str(_main.level).is_equal(Journey.next(Journey.saved()))
	var map: MapScreen = _main.ui.screen as MapScreen
	assert_str(map.map.stops[&"torres"].state).is_equal("won")
	map.map.stops[&"torres"].grab_focus()
	assert_str(_main.level).is_equal("torres")
	assert_str(map.play_button.text).is_equal("RESULT_AGAIN")


func test_a_locked_city_is_refused() -> void:
	_main.open_map()
	var map: MapScreen = _main.ui.screen as MapScreen
	assert_bool(map.map.stops[&"porto_alegre"].disabled).is_true()
	_main.set_level(&"porto_alegre")
	assert_str(_main.level).is_equal("torres")


## Em sala vale o mapa de quem a abriu, mesmo que o meu esteja mais adiante.
func test_the_room_uses_the_map_of_who_opened_it() -> void:
	ProgressFile.record(&"torres", Balance.Difficulty.EASY)
	_open_room()
	assert_dict(_main.progress()).contains_keys([&"torres"])
	_main.lobby._receive([], &"map", &"torres", 1, {})
	_main.lobby._receive([[1, 0, true, true, false, false]], &"map", &"torres", 1, {})
	assert_dict(_main.progress()).is_empty()
	assert_dict(Journey.saved()).contains_keys([&"torres"])


func test_a_scene_never_passes_the_limit() -> void:
	_main.open_place(&"before")
	for step: int in 19:
		_scene()._process(1.0)
		assert_str(_id()).is_equal("before")
	assert_int(_scene().page).is_equal(CityStory.of(&"torres").before.size() - 1)
	_scene()._process(1.0)
	assert_str(_id()).is_equal("hud")


func test_alone_the_scene_is_skipped_at_once() -> void:
	_main.open_place(&"after")
	_scene().skip_button.pressed.emit()
	assert_str(_id()).is_equal("map")


func test_in_a_group_the_scene_waits_for_everyone() -> void:
	_open_room()
	_main.enter()
	assert_str(_id()).is_equal("before")
	_scene().back()
	assert_int(_main.lobby.count_skipping()).is_equal(1)
	assert_str(_id()).is_equal("before")
	# Dá para voltar atrás.
	_scene().back()
	assert_int(_main.lobby.count_skipping()).is_zero()
	_main.lobby._mark_skip(GUEST, true)
	assert_str(_id()).is_equal("before")
	_scene().back()
	assert_str(_id()).is_equal("hud")
	assert_int(_main.arena.players.size()).is_equal(2)


## O mapa avisa a sala antes de a tela trocar; a cena terminava de novo, sem fim.
func test_everyone_can_skip_the_last_scene() -> void:
	_open_room()
	_main.open_place(&"after")
	_main.lobby._mark_skip(GUEST, true)
	_scene().back()
	assert_str(_id()).is_equal("map")
	assert_str(_main.lobby.place).is_equal("map")


## Quem ainda não tinha aceitado e caiu não pode prender os outros.
func test_who_leaves_no_longer_counts() -> void:
	_open_room()
	_main.enter()
	_scene().back()
	assert_str(_id()).is_equal("before")
	_main.lobby.remove(GUEST)
	assert_str(_id()).is_equal("hud")


func test_a_vote_from_outside_changes_nothing() -> void:
	_open_room()
	_main.lobby._mark_skip(GUEST, true)
	_main.enter()
	_main.lobby._mark_skip(99, true)
	assert_int(_main.lobby.count_skipping()).is_zero()


## Os votos de uma cena não passam para a outra.
func test_each_scene_starts_without_votes() -> void:
	_open_room()
	_main.enter()
	_main.lobby._mark_skip(GUEST, true)
	_main.open_place(&"after")
	assert_int(_main.lobby.count_skipping()).is_zero()


## O cenário da cena não pode sobrar atrás do menu.
func test_the_scene_takes_its_people_away() -> void:
	_main.open_place(&"before")
	_scene().turn()
	_main.ui.go(&"menu")
	await get_tree().process_frame
	assert_array(_main.view.world.find_children("*", "Tableau", true, false)).is_empty()


## Toda cidade do jogo tem nome, história e texto em cada página.
func test_every_city_has_its_texts() -> void:
	for city: StringName in Journey.STATE:
		for suffix: String in ["", "_WON", "_LOST", "_BACK"]:
			var key: String = "CITY_" + city.to_upper() + suffix
			assert_str(tr(key)).is_not_equal(key)
	for city: StringName in LevelData.CITIES:
		for which: StringName in [&"before", &"after"]:
			var pages: int = CityStory.of(city).pages(which).size()
			assert_int(pages).is_greater(0)
			for page: int in pages:
				var key: String = CityStory.text_key(city, which, page)
				assert_str(tr(key)).is_not_equal(key)
			var extra: String = CityStory.text_key(city, which, pages)
			assert_str(tr(extra)).override_failure_message("sobra " + extra).is_equal(extra)
