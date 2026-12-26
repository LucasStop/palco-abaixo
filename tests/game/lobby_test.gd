extends GdUnitTestSuite

## US-08 e US-04: a lista da sala. O pedido do convidado vem da rede e não é confiável.

const GUEST: int = 7
const LATE: int = 9

var _lobby: GameLobby


func before_test() -> void:
	_lobby = auto_free(GameLobby.new())
	add_child(_lobby)
	_lobby.open(Balance.Who.SEAMSTRESS, Balance.Difficulty.MEDIUM, &"gray")
	_lobby.add(GUEST)
	_lobby.mark_ready(GUEST)


func _who(id: int) -> Balance.Who:
	return _lobby.find(id).who


func test_each_arrival_gets_a_free_character_to_confirm() -> void:
	assert_int(_who(GUEST)).is_equal(Balance.Who.ACCORDIONIST)
	assert_object(_lobby.undecided()).is_same(_lobby.find(GUEST))
	_lobby._give(GUEST, Balance.Who.ACCORDIONIST)
	assert_object(_lobby.undecided()).is_null()


func test_a_confirmed_character_is_refused_to_the_others() -> void:
	_lobby._give(GUEST, Balance.Who.MASON)
	var refusals: Array[int] = []
	_lobby.refused.connect(func() -> void: refusals.append(1))
	_lobby.choose(Balance.Who.MASON)
	assert_int(_who(1)).is_equal(Balance.Who.SEAMSTRESS)
	assert_array(refusals).has_size(1)


func test_a_suggestion_not_confirmed_gives_way() -> void:
	_lobby.choose(Balance.Who.ACCORDIONIST)
	assert_int(_who(1)).is_equal(Balance.Who.ACCORDIONIST)
	assert_int(_who(GUEST)).is_equal(Balance.Who.SEAMSTRESS)


func test_leaving_frees_the_character() -> void:
	_lobby._give(GUEST, Balance.Who.MASON)
	_lobby.remove(GUEST)
	_lobby.choose(Balance.Who.MASON)
	assert_int(_who(1)).is_equal(Balance.Who.MASON)


func test_strange_requests_change_nothing() -> void:
	for request: Array in [[GUEST, -1], [GUEST, 4], [99, Balance.Who.MASON]]:
		_lobby._give(request[0], request[1])
	assert_int(_who(GUEST)).is_equal(Balance.Who.ACCORDIONIST)
	_lobby.begin(&"gray")
	_lobby._give(GUEST, Balance.Who.MASON)
	assert_int(_who(GUEST)).is_equal(Balance.Who.ACCORDIONIST)


func test_who_is_still_connecting_waits_for_the_next_level() -> void:
	_lobby.add(LATE)
	assert_array(_lobby.begin(&"gray").keys()).contains_exactly([1, GUEST])
	assert_bool(_lobby.find(LATE).playing).is_false()
	_lobby.mark_ready(LATE)
	_lobby.go_to(&"pick")
	assert_array(_lobby.begin(&"gray").keys()).contains_exactly([1, GUEST, LATE])
