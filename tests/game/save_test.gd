extends GdUnitTestSuite

## US-18: arquivo de progresso e quando a vitória é gravada. Que ela é gravada nos
## dois computadores, `tests/e2e/two_players.py` confere.

const OLD: String = "res://tests/fixtures/progress_v0.json"
const EASY: Balance.Difficulty = Balance.Difficulty.EASY
const MEDIUM: Balance.Difficulty = Balance.Difficulty.MEDIUM
const HARD: Balance.Difficulty = Balance.Difficulty.HARD

## Por processo: `create_temp_dir` é da máquina toda, e outra parte da suíte a apaga.
var _folder: String = OS.get_temp_dir().path_join("palco_progress_%d" % OS.get_process_id())
var _path: String = _folder + "/progress.json"


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute(_folder)
	_clean()
	ProgressFile.path = _path


func after_test() -> void:
	ProgressFile.path = ""


func after() -> void:
	_clean()
	DirAccess.remove_absolute(_folder)


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(_path + suffix)


func test_no_test_or_tool_touches_the_real_file() -> void:
	# Cópia sem nome: a original já teve o caminho trocado por outro teste.
	var script: GDScript = GDScript.new()
	var source: String = FileAccess.get_file_as_string("res://game/save/progress_file.gd")
	script.source_code = source.replace("class_name ProgressFile\n", "")
	script.reload()
	assert_str(script.get("path")).is_empty()
	# O robô de duas pessoas também roda com janela.
	assert_str(FileAccess.get_file_as_string("res://tests/e2e/driver.gd")).contains(
		"ProgressFile.path = "
	)


func test_keeps_the_best_difficulty_of_each_level() -> void:
	assert_int(ProgressFile.best(&"gray")).is_equal(-1)
	assert_bool(ProgressFile.record(&"gray", MEDIUM)).is_true()
	assert_bool(ProgressFile.record(&"gray", EASY)).is_true()
	assert_int(ProgressFile.best(&"gray")).is_equal(MEDIUM)
	assert_bool(ProgressFile.record(&"other", EASY)).is_true()
	assert_bool(ProgressFile.record(&"gray", HARD)).is_true()
	assert_int(ProgressFile.best(&"gray")).is_equal(HARD)
	assert_int(ProgressFile.best(&"other")).is_equal(EASY)
	assert_bool(FileAccess.file_exists(_path + ".tmp")).is_false()


## Quem repete a fase soma os pedaços que faltavam, mesmo num nível mais fácil.
func test_shards_add_up_over_victories() -> void:
	ProgressFile.record(&"gray", HARD, [0, 3])
	assert_bool(ProgressFile.record(&"gray", EASY, [3, 4])).is_true()
	assert_array(ProgressFile.shards(&"gray")).is_equal([0, 3, 4])
	assert_int(ProgressFile.best(&"gray")).is_equal(HARD)
	ProgressFile.record(&"other", EASY)
	assert_array(ProgressFile.shards(&"gray")).is_equal([0, 3, 4])


## O jogo fechou no meio da gravação: sobra o temporário pela metade.
func test_an_interrupted_write_keeps_the_previous_progress() -> void:
	ProgressFile.record(&"gray", MEDIUM)
	_write(_path + ".tmp", '{"vers')
	assert_int(ProgressFile.best(&"gray")).is_equal(MEDIUM)
	assert_bool(ProgressFile.record(&"gray", HARD)).is_true()
	assert_int(ProgressFile.best(&"gray")).is_equal(HARD)


func test_a_broken_or_missing_file_falls_back_to_the_backup() -> void:
	ProgressFile.record(&"gray", EASY)
	ProgressFile.record(&"gray", MEDIUM)
	_write(_path, '{"version": 1, "lev')
	assert_int(ProgressFile.best(&"gray")).is_equal(EASY)
	# Gravar por cima do estragado não pode levar o estrago para a cópia.
	assert_bool(ProgressFile.record(&"other", EASY)).is_true()
	assert_int(ProgressFile.best(&"gray")).is_equal(EASY)
	DirAccess.remove_absolute(_path)
	assert_int(ProgressFile.best(&"gray")).is_equal(EASY)


## Disco cheio: o temporário aceita a escrita, mas não abre de volta.
func test_a_temporary_that_does_not_read_back_is_not_swapped_in() -> void:
	ProgressFile.record(&"gray", EASY)
	_write(_path + ".tmp", "")
	FileAccess.set_unix_permissions(_path + ".tmp", FileAccess.UNIX_WRITE_OWNER)
	assert_bool(ProgressFile.record(&"gray", HARD)).is_false()
	assert_int(ProgressFile.best(&"gray")).is_equal(EASY)


func test_bad_content_starts_from_nothing() -> void:
	var bad: Array[String] = [
		"",
		"lixo",
		"[1]",
		"null",
		'{"version": 1}',
		'{"version": 1, "levels": []}',
		'{"version": 1, "levels": {"gray": 1}}',
		'{"version": 1, "levels": {"gray": {}}}',
		'{"version": 1, "levels": {"gray": {"difficulty": "1"}}}',
		'{"version": 1, "levels": {"gray": {"difficulty": 3}}}',
		'{"version": 1, "levels": {"gray": {"difficulty": -1}}}',
		'{"version": 1, "levels": {"gray": {"difficulty": 1e999}}}',
		'{"version": "1", "levels": {"gray": {"difficulty": 1}}}',
		'{"version": -1, "levels": {"gray": {"difficulty": 1}}}',
		'{"version": 1, "levels": {"gray": {"difficulty": 1, "shards": 3}}}',
		'{"version": 1, "levels": {"gray": {"difficulty": 1, "shards": ["a"]}}}',
		'{"won": "gray"}',
		'{"won": [1]}',
	]
	for text: String in bad:
		_write(_path, text)
		assert_int(ProgressFile.best(&"gray")).override_failure_message(text).is_equal(-1)
	assert_bool(ProgressFile.record(&"gray", EASY)).is_true()
	assert_int(ProgressFile.best(&"gray")).is_equal(EASY)


func test_an_old_file_is_converted() -> void:
	DirAccess.copy_absolute(OLD, _path)
	assert_int(ProgressFile.best(&"gray")).is_equal(EASY)
	assert_bool(ProgressFile.record(&"other", HARD)).is_true()
	assert_int(ProgressFile.best(&"gray")).is_equal(EASY)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_path))
	assert_array(data.keys()).contains_exactly_in_any_order(["version", "levels"])
	assert_int(int(data["version"])).is_equal(1)


func test_a_newer_file_is_never_overwritten() -> void:
	var newer: String = '{"version": 2, "levels": {"gray": {"difficulty": 1, "new": 7}}}'
	var texts: Array[String] = [newer, '{"version": 2}', newer.rpad(ProgressFile.MAX_BYTES + 1)]
	texts.append('{"version": 1e300}')
	for text: String in texts:
		for place: String in [_path, _path + ".bak"]:
			DirAccess.remove_absolute(_path)
			DirAccess.remove_absolute(_path + ".bak")
			_write(place, text)
			assert_bool(ProgressFile.record(&"gray", HARD)).is_false()
			assert_str(FileAccess.get_file_as_string(place)).is_equal(text)
	_write(_path, newer)
	assert_int(ProgressFile.best(&"gray")).is_equal(MEDIUM)


func test_only_a_victory_is_saved_with_its_difficulty() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var scene: Main = auto_free(load(path).instantiate())
	scene.direct = true
	var runner: GdUnitSceneRunner = scene_runner(scene)
	await runner.simulate_frames(5)
	var main: Main = runner.scene() as Main
	main.difficulty = HARD
	main.play()
	main.arena.stage.result = Stage.Result.LOST
	main._process(0.01)
	assert_int(ProgressFile.best(main.level)).is_equal(-1)
	main.play()
	main.arena.stage.result = Stage.Result.WON
	main._process(0.01)
	assert_int(ProgressFile.best(main.level)).is_equal(HARD)


func _write(to: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(to, FileAccess.WRITE)
	file.store_string(text)
	file.close()
