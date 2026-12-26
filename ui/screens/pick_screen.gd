class_name PickScreen
extends UiScreen

## T03: personagem e dificuldade, antes de cada fase.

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

var _level_text: UiLabel
var _balance: Balance = load("res://data/balance.tres")


func build() -> void:
	add_child(Bunting.new())
	var inside: VBoxContainer = UiKit.panel(self, WIDTH)
	var title: UiLabel = UiLabel.new(ui.main.level_key(), [], &"TitleLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	inside.add_child(title)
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
	refresh()


func main_focus() -> Control:
	return start_button


func back() -> bool:
	ui.go(&"menu")
	return true


func choose(who: Balance.Who) -> void:
	ui.main.who = who
	refresh()


func refresh() -> void:
	for card: WhoCard in cards:
		card.show_state(card.who == ui.main.who)
	lives.show_text("PICK_LIVES_ALONE", [_balance.lives[ui.main.difficulty]])
	_level_text.show_text(LEVEL_TEXTS[ui.main.difficulty])


func _add_difficulty(bottom: HBoxContainer) -> void:
	var inside: VBoxContainer = UiKit.column(&"TightColumn")
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(inside)
	var head: HBoxContainer = HBoxContainer.new()
	inside.add_child(head)
	head.add_child(UiKit.one_line("PICK_DIFFICULTY"))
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
	ui.main.difficulty = value
	refresh()
