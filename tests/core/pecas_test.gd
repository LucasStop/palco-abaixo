extends GdUnitTestSuite

## US-01: cada peça chega à posição da tabela do GDD, com até 0,5 grau ou 5 cm.

const DELTA: float = 1.0 / 30.0
const METERS: float = 0.05
const DEGREES: float = 0.5

var balance: Balance = load("res://data/balance.tres")


func test_buoy_sinks_a_quarter_meter_per_weight_and_comes_back() -> void:
	for weight: int in [1, 2, 3, 4, 7]:
		var buoy: Piece = _piece(SolidData.Kind.BUOY)
		buoy.add_load(weight, Vector3.ZERO)
		_settle(buoy)
		assert_float(buoy.frame().origin.y).is_equal_approx(-0.25 * weight, METERS)
		buoy.clear_load()
		_settle(buoy)
		assert_float(buoy.frame().origin.y).is_equal_approx(0.0, METERS)


func test_heavier_side_of_the_lift_goes_down() -> void:
	var left: Piece = _piece(SolidData.Kind.LIFT)
	var right: Piece = _piece(SolidData.Kind.LIFT)
	left.add_load(3, Vector3.ZERO)
	right.add_load(1, Vector3.ZERO)
	_settle_lift(left, right)
	assert_float(left.value).is_equal_approx(-balance.lift_travel, METERS)
	assert_float(right.value).is_equal_approx(balance.lift_travel, METERS)
	right.add_load(4, Vector3.ZERO)
	_settle_lift(left, right)
	assert_float(left.value).is_equal_approx(balance.lift_travel, METERS)
	left.add_load(2, Vector3.ZERO)
	_settle_lift(left, right)
	assert_float(left.value).is_equal_approx(0.0, METERS)


func test_seesaw_follows_the_table() -> void:
	var table: Dictionary[int, Array] = {
		Balance.Who.SEAMSTRESS: [3.75, 4.5, 6.0],
		Balance.Who.ACCORDIONIST: [7.5, 9.0, 12.0],
		Balance.Who.VENDOR: [11.25, 13.5, 18.0],
		Balance.Who.MASON: [15.0, 18.0, 24.0],
	}
	for who: int in table:
		for difficulty: int in Balance.Difficulty.values():
			var seesaw: Piece = _piece(SolidData.Kind.SEESAW)
			seesaw.add_load(balance.who_weight[who], Vector3(3, 0, 0))
			_settle(seesaw, null, difficulty)
			assert_float(seesaw.value).is_equal_approx(table[who][difficulty], DEGREES)


func test_mason_slips_on_hard_until_a_sack_balances() -> void:
	var seesaw: Piece = _piece(SolidData.Kind.SEESAW)
	seesaw.add_load(balance.who_weight[Balance.Who.MASON], Vector3(-3, 0, 0))
	_settle(seesaw, null, Balance.Difficulty.HARD)
	assert_float(balance.slide_at(seesaw.value)).is_less(0.0)
	seesaw.add_load(balance.thing_weight[Balance.Thing.SACK], Vector3(3, 0, 0))
	_settle(seesaw, null, Balance.Difficulty.HARD)
	assert_float(seesaw.value).is_equal_approx(-18.0, DEGREES)
	assert_float(balance.slide_at(seesaw.value)).is_equal(0.0)


func test_seesaw_never_passes_its_limit_and_turns_around_its_middle() -> void:
	var seesaw: Piece = _piece(SolidData.Kind.SEESAW, Vector3(20, 1, 0))
	seesaw.add_load(10, Vector3(23, 1, 0))
	_settle(seesaw, null, Balance.Difficulty.HARD)
	assert_float(seesaw.value).is_equal(35.0)
	assert_vector(seesaw.frame() * Vector3(20, 1, 0)).is_equal_approx(
		Vector3(20, 1, 0), Vector3.ONE * 0.001
	)
	# O lado com peso é o que desce.
	var end: Vector3 = seesaw.frame() * Vector3(23, 1, 0)
	assert_float(end.y).is_equal_approx(1.0 - 3.0 * sin(deg_to_rad(35.0)), METERS)


func test_latch_opens_with_enough_weight_and_never_closes() -> void:
	var plate: Piece = _piece(SolidData.Kind.PLATE)
	var gate: Piece = _piece(SolidData.Kind.GATE)
	plate.data.need = 2
	gate.data.size = Vector3(1, 3, 4)
	plate.add_load(1, Vector3.ZERO)
	_settle(plate)
	_settle(gate, plate)
	assert_float(gate.value).is_equal(0.0)
	plate.add_load(1, Vector3.ZERO)
	_settle(plate)
	plate.clear_load()
	_settle(plate)
	_settle(gate, plate)
	assert_float(plate.value).is_equal(1.0)
	assert_float(gate.frame().origin.y).is_equal_approx(-3.0, METERS)


## Peça rápida demais viraria salto na tela de quem joga com atraso (ADR 0002).
func test_no_piece_moves_too_fast_for_the_network() -> void:
	var tip: float = deg_to_rad(balance.seesaw_speed) * 3.0
	for speed: float in [balance.buoy_speed, balance.lift_speed, tip]:
		assert_float(speed * 0.1).is_less(0.25)


func _piece(kind: SolidData.Kind, top: Vector3 = Vector3.ZERO) -> Piece:
	var data: SolidData = SolidData.new()
	data.kind = kind
	data.top = top
	data.size = Vector3(6, 0.4, 4)
	return Piece.new(data)


func _settle(piece: Piece, linked: Piece = null, difficulty: int = 1) -> void:
	for _tick: int in 150:
		piece.step(DELTA, linked, balance.seesaw_stiffness[difficulty], balance)


func _settle_lift(left: Piece, right: Piece) -> void:
	for _tick: int in 150:
		left.step(DELTA, right, 1.0, balance)
		right.step(DELTA, left, 1.0, balance)
