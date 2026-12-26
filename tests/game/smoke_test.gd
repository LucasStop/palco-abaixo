extends GdUnitTestSuite

## O projeto importa e a cena principal abre sem janela.


func test_main_scene_opens() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var runner: GdUnitSceneRunner = scene_runner(path)
	await runner.simulate_frames(5)
	assert_object(runner.scene()).is_instanceof(Main)


## Jogar sozinho não pode depender da Epic (US-07).
func test_no_epic_addon_or_credential() -> void:
	var text: String = FileAccess.get_file_as_string("res://project.godot")
	assert_str(text).not_contains("epic-online-services")
	assert_str(text).not_contains("credentials/")


## US-06: sem vidas, a fase recomeça com as vidas cheias.
func test_level_starts_over_with_full_lives() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var scene: Main = auto_free(load(path).instantiate())
	scene.direct = true
	var runner: GdUnitSceneRunner = scene_runner(scene)
	await runner.simulate_frames(5)
	var main: Main = runner.scene() as Main
	var first: Arena = main.arena
	first.stage.lives = 0
	first.stage.result = Stage.Result.LOST
	main._process(Main.END_SECONDS)
	assert_int(main.rounds).is_equal(2)
	assert_int(main.arena.stage.lives).is_equal(5)
	assert_int(main.arena.stage.result).is_equal(Stage.Result.NONE)
