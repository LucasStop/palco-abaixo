class_name PickScreen
extends UiScreen

## T03: personagem e dificuldade, antes de cada fase. Em grupo, cada um escolhe o seu
## e quem criou a sala escolhe a dificuldade e começa.

const WIDTH: float = 1640.0
const LEVELS: Array[Array] = [
	[Balance.Difficulty.EASY, "LEVEL_EASY"],
	[Balance.Difficulty.MEDIUM, "LEVEL_MEDIUM"],
	[Balance.Difficulty.HARD, "LEVEL_HARD"],
]
const LEVEL_TEXTS: Array[String] = ["LEVEL_EASY_TEXT", "LEVEL_MEDIUM_TEXT", "LEVEL_HARD_TEXT"]

var cards: Array[WhoCard] = []
var start_button: Button
var lives: UiLabel
var levels: Segmented

var note: Notice

var _level_text: UiLabel
var _waiting: UiLabel
var _lobby: GameLobby
## O personagem que outra pessoa pegou antes, ou -1.
var _missed: int = -1
var _wanted: Balance.Who
var _balance: Balance = load("res://data/balance.tres")


func build() -> void:
	_lobby = ui.main.lobby
	add_child(Bunting.new())
	var inside: VBoxContainer = UiKit.panel(self, WIDTH)
	var title: UiLabel = UiLabel.new(ui.main.level_key(), [], &"TitleLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var head: HBoxContainer = HBoxContainer.new()
	inside.add_child(head)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if _lobby.is_open():
		head.add_child(UiKit.one_line("ROOM_CODE_LABEL"))
		head.add_child(UiKit.one_line("", [ui.main.room_code()], &"CodeLabel"))
	note = Notice.new(Notice.Kind.WARNING, "PICK_STILL")
	inside.add_child(note)
	var row: HBoxContainer = HBoxContainer.new()
	inside.add_child(row)
	for who: int in Balance.Who.values():
		var card: WhoCard = WhoCard.new(who as Balance.Who, _balance.who_weight[who])
		UiKit.on_press(card, choose.bind(who))
		cards.append(card)
		row.add_child(card)
	var bottom: HBoxContainer = HBoxContainer.new()
	inside.add_child(bottom)
	_add_difficulty(bottom)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.size_flags_vertical = Control.SIZE_SHRINK_END
	bottom.add_child(actions)
	actions.add_child(UiKit.button("COMMON_BACK", back))
	start_button = UiKit.button("PICK_START", ui.main.play, &"PrimaryButton")
	actions.add_child(start_button)
	_waiting = UiKit.one_line("PICK_WAIT", [], &"MutedLabel")
	actions.add_child(_waiting)
	if _is_guest():
		levels.lock()
	_lobby.changed.connect(refresh)
	_lobby.refused.connect(_on_refused)
	refresh()


func main_focus() -> Control:
	return cards[ui.main.who] if _is_guest() or start_button.disabled else start_button


func back() -> bool:
	if not _lobby.is_open():
		ui.go(&"menu")
	elif _is_guest():
		ui.go(&"room")
	else:
		ui.main.open_place(&"room")
	return true


func choose(who: Balance.Who) -> void:
	_missed = -1
	_wanted = who
	ui.main.choose(who)
	refresh()


func refresh() -> void:
	if not is_inside_tree():
		return
	var online: bool = _lobby.is_open()
	for card: WhoCard in cards:
		var taker: GameLobby.Member = _lobby.owner_of(card.who)
		var is_taken: bool = taker != null and taker.chosen
		var tag: String = "PICK_TAKEN" if is_taken else ("PICK_FREE" if online else "")
		var mine: bool = card.who == ui.main.who
		card.show_state(mine, tag, "ROOM_YOU" if online else "PICK_CHOSEN", is_taken)
	var extra: int = _lobby.count_ready() - 1 if online else 0
	var total: int = _balance.lives[ui.main.difficulty] + _balance.lives_per_extra * extra
	lives.show_text("PICK_LIVES_TEAM" if extra > 0 else "PICK_LIVES_ALONE", [total])
	levels.show_value(ui.main.difficulty)
	start_button.visible = not _is_guest()
	start_button.disabled = online and not ui.main.can_start()
	_waiting.visible = _is_guest()
	if _is_guest():
		_waiting.show_text("PICK_WAIT" if _lobby.me().chosen else "PICK_CONFIRM")
	note.visible = _missed >= 0 or (online and not _is_guest() and start_button.disabled)
	if _missed >= 0:
		note.label.show_text("PICK_MISSED", [WhoCard.called(_missed)])
	else:
		note.label.show_text("PICK_STILL")
	_level_text.show_text(LEVEL_TEXTS[ui.main.difficulty])


func _add_difficulty(bottom: HBoxContainer) -> void:
	var inside: VBoxContainer = UiKit.column(&"TightColumn")
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(inside)
	var head: HFlowContainer = HFlowContainer.new()
	inside.add_child(head)
	head.add_child(UiKit.one_line("PICK_DIFFICULTY_BY" if _is_guest() else "PICK_DIFFICULTY"))
	head.add_child(PixelIcon.new("vida"))
	lives = UiKit.one_line("", [""])
	head.add_child(lives)
	levels = Segmented.new(LEVELS, ui.main.difficulty)
	levels.chosen.connect(_set_difficulty)
	inside.add_child(levels)
	_level_text = UiLabel.new("", [""], &"MutedLabel")
	_level_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	inside.add_child(_level_text)


func _set_difficulty(value: Variant) -> void:
	ui.main.set_difficulty(value)
	refresh()


func _is_guest() -> bool:
	return _lobby.is_open() and not multiplayer.is_server()


func _on_refused() -> void:
	_missed = _wanted
	refresh()
