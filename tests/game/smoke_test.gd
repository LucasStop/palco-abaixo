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
