extends GdUnitTestSuite

## US-07 e seção 3 do GDD, "Nenhum caminho sem saída": toda passagem obrigatória
## aceita os 15 grupos de personagens, nas 3 dificuldades.

const MAX_GAP: float = 3.0
const MAX_STEP: float = 1.2

var balance: Balance = load("res://data/balance.tres")


func test_every_passage_fits_every_group() -> void:
	for path: StringName in _levels():
		var level: LevelData = load(LevelData.path_of(path))
		for passage: PassageData in level.passages:
			for group: Array in _groups():
				var where: String = "%s %s %s" % [path, passage.piece, group]
				var total: int = group.reduce(func(sum: int, w: int) -> int: return sum + w, 0)
				(
					assert_int(total + passage.loose)
					. override_failure_message(where + ": falta peso")
					. is_greater_equal(passage.min_weight)
				)
				# Grupo pesado passa um de cada vez.
				(
					assert_int(group.max())
					. override_failure_message(where + ": pesado demais")
					. is_less_equal(passage.max_weight)
				)


## O peso declarado é mesmo o que a trava pede, e o peso solto está na fase.
func test_declared_weights_match_the_level() -> void:
	for path: StringName in _levels():
		var level: LevelData = load(LevelData.path_of(path))
		for passage: PassageData in level.passages:
			var data: SolidData = level.solid(passage.piece)
			assert_object(data).is_not_null()
			if data.kind == SolidData.Kind.GATE:
				assert_int(level.solid(data.link).need).is_equal(passage.min_weight)
			assert_int(_loose_before(level, data)).is_greater_equal(passage.loose)


func test_gaps_and_steps_of_the_path() -> void:
	for path: StringName in _levels():
		var level: LevelData = load(LevelData.path_of(path))
		for index: int in level.path.size() - 1:
			var from: SolidData = level.solid(level.path[index])
			var to: SolidData = level.solid(level.path[index + 1])
			var where: String = "%s: %s até %s" % [path, from.id, to.id]
			var gap: float = (to.top.x - to.size.x / 2.0) - (from.top.x + from.size.x / 2.0)
			assert_float(gap).override_failure_message(where).is_less_equal(MAX_GAP)
			# De lado não há vão: basta andar reto para alcançar a próxima peça.
			var aside: float = absf(to.top.z - from.top.z) - (to.size.z + from.size.z) / 2.0
			assert_float(aside).override_failure_message(where).is_less(-1.0)
			for weight: int in balance.who_weight:
				var step: float = to.top.y - (from.top.y - _sink(from, weight))
				(
					assert_float(step)
					. override_failure_message(
						"%s: degrau de %.2f m com peso %d" % [where, step, weight]
					)
					. is_less_equal(MAX_STEP + 0.001)
				)


## Quem escorregaria na ponta tem contrapeso solto do lado de onde chega.
func test_seesaw_has_a_counterweight() -> void:
	for path: StringName in _levels():
		var level: LevelData = load(LevelData.path_of(path))
		for passage: PassageData in level.passages:
			var data: SolidData = level.solid(passage.piece)
			if data.kind != SolidData.Kind.SEESAW:
				continue
			for stiffness: float in balance.seesaw_stiffness:
				for weight: int in balance.who_weight:
					var pull: float = (weight - passage.loose) * data.size.x / 2.0
					assert_float(stiffness * pull).is_less_equal(balance.slip_angle)


func _levels() -> Array[StringName]:
	return LevelData.CITIES + [LevelData.GRAY] as Array[StringName]


## Quanto a saída da peça desce com a pessoa em cima.
func _sink(data: SolidData, weight: int) -> float:
	match data.kind:
		SolidData.Kind.BUOY:
			return minf(balance.buoy_max, balance.buoy_sink * weight)
		SolidData.Kind.LIFT:
			return balance.lift_travel
		SolidData.Kind.SEESAW:
			# Passando do ângulo, a pessoa escorrega para a saída em vez de ficar.
			return data.size.x / 2.0 * sin(deg_to_rad(balance.slip_angle))
	return 0.0


## Objetos entre a passagem obrigatória anterior e esta.
func _loose_before(level: LevelData, data: SolidData) -> int:
	var from: float = -INF
	for passage: PassageData in level.passages:
		var other: SolidData = level.solid(passage.piece)
		if other.top.x < data.top.x:
			from = maxf(from, other.top.x)
	var total: int = 0
	for thing: Vector4 in level.things:
		if thing.x > from and thing.x < data.top.x:
			total += balance.thing_weight[int(thing.w)]
	return total


## Pesos de cada grupo possível, de uma a quatro pessoas diferentes.
func _groups() -> Array[Array]:
	var groups: Array[Array] = []
	for mask: int in range(1, 16):
		var group: Array = []
		for who: int in 4:
			if mask & (1 << who):
				group.append(balance.who_weight[who])
		groups.append(group)
	return groups
