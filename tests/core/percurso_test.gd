extends GdUnitTestSuite

## US-10 a US-14: cada cidade é vencida pelo robô de `Matches`, no teste dela mesma, para
## `tests/run.sh` rodar as cidades ao mesmo tempo. Aqui se prova que nenhuma ficou de fora
## e que a simulação sabe reprovar.


func test_every_city_is_played_in_its_own_test() -> void:
	for city: StringName in LevelData.CITIES:
		var path: String = "res://tests/game/%s_test.gd" % city
		var is_played: bool = FileAccess.get_file_as_string(path).contains("Matches.lost(LEVEL)")
		assert_bool(is_played).override_failure_message("%s sem partidas" % city).is_true()


## Ninguém abre uma trava de peso impossível.
func test_an_impossible_lock_is_not_won() -> void:
	var level: LevelData = load(LevelData.path_of(LevelData.CITIES[0])).duplicate(true)
	for data: SolidData in level.solids:
		data.need *= 10
	var stage: Stage = Stage.new(level, load("res://data/balance.tres"))
	Matches.play(stage, 15)
	assert_int(stage.result).is_not_equal(Stage.Result.WON)
