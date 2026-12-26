class_name ResultScreen
extends UiScreen

## T07: fim de fase. Lê a fase que acabou, parada atrás do painel.

const WON_WIDTH: float = 1300.0
const LOST_WIDTH: float = 1100.0

var main_button: Button


func build() -> void:
	var stage: Stage = ui.main.arena.stage
	if stage.result == Stage.Result.LOST:
		_build_lost()
	else:
		_build_won(stage)


func main_focus() -> Control:
	return main_button


## Esc ou B fazem o que o botão de sair faz.
func back() -> bool:
	if _is_guest():
		ui.main.leave_level()
	elif ui.main.arena.stage.result == Stage.Result.LOST:
		ui.main.open_place(&"map")
	else:
		ui.main.next()
	return true


func _build_won(stage: Stage) -> void:
	var inside: VBoxContainer = UiKit.panel(self, WON_WIDTH)
	inside.add_child(UiLabel.new(ui.main.level_key() + "_WON", [], &"WinLabel"))
	var found: int = stage.found_shards().size()
	var total: int = stage.taken.size()
	var line: HFlowContainer = UiKit.row()
	inside.add_child(line)
	line.add_child(UiKit.pieces(found, total))
	line.add_child(UiKit.one_line("RESULT_PIECES", [found, total]))
	if found < total:
		inside.add_child(UiLabel.new("RESULT_MISSING", [], &"MutedLabel"))
	if stage.walkers.size() > 1:
		_add_team(inside, stage)
	var actions: HFlowContainer = UiKit.row()
	inside.add_child(actions)
	if _is_guest():
		_add_waiting(actions)
		return
	main_button = UiKit.button("COMMON_CONTINUE", ui.main.next, &"PrimaryButton")
	actions.add_child(main_button)
	actions.add_child(UiKit.button("RESULT_AGAIN", ui.main.retry))


func _is_guest() -> bool:
	return ui.main.session != null and not multiplayer.is_server()


## Quem criou a sala decide o que vem depois.
func _add_waiting(actions: HFlowContainer) -> void:
	actions.add_child(UiKit.one_line("RESULT_WAIT", [], &"MutedLabel"))
	main_button = UiKit.button("ROOM_LEAVE", back)
	actions.add_child(main_button)


func _add_team(inside: VBoxContainer, stage: Stage) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.add_child(row)
	var crowned: PackedInt32Array = stage.crowned()
	for walker: Walker in stage.walkers:
		var has_crown: bool = crowned.has(walker.id)
		var card: PanelContainer = PanelContainer.new()
		card.theme_type_variation = &"CardCrowned" if has_crown else &"Card"
		card.custom_minimum_size.x = 260
		row.add_child(card)
		var column: VBoxContainer = UiKit.column(&"TightColumn")
		card.add_child(column)
		column.add_child(PixelIcon.new(WhoCard.ICONS[walker.who], UiKit.ICON_LARGE))
		column.add_child(UiLabel.new(WhoCard.NAMES[walker.who], [], &"CardLabel"))
		var count: int = stage.taken.count(walker.id)
		var key: String = "RESULT_COUNT_ONE" if count == 1 else "RESULT_COUNT"
		column.add_child(UiLabel.new(key, [count]))
		if has_crown:
			var tag: PanelContainer = PanelContainer.new()
			tag.theme_type_variation = &"Tag"
			tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			column.add_child(tag)
			var line: HBoxContainer = HBoxContainer.new()
			tag.add_child(line)
			line.add_child(PixelIcon.new("coroa"))
			line.add_child(UiKit.one_line("RESULT_CROWN", [], &"SmallLabel"))
	var text: UiLabel = UiLabel.new("RESULT_NO_CROWN")
	if crowned.size() == 1:
		text.show_text("RESULT_ONE_CROWN", [tr(WhoCard.NAMES[stage.walker_with(crowned[0]).who])])
	elif crowned.size() > 1:
		text.show_text("RESULT_TIE")
	inside.add_child(text)


func _build_lost() -> void:
	var inside: VBoxContainer = UiKit.panel(self, LOST_WIDTH)
	inside.add_child(UiLabel.new("RESULT_LOST", [], &"LoseLabel"))
	inside.add_child(UiLabel.new("RESULT_LOST_TEXT"))
	var actions: HFlowContainer = UiKit.row()
	inside.add_child(actions)
	if _is_guest():
		_add_waiting(actions)
		return
	main_button = UiKit.button("RESULT_RETRY", ui.main.retry, &"PrimaryButton")
	actions.add_child(main_button)
	actions.add_child(UiKit.button("RESULT_CHANGE", ui.main.open_place.bind(&"pick")))
	actions.add_child(UiKit.button("MAP_BACK", back))
	inside.add_child(UiLabel.new("RESULT_HARD", [], &"MutedLabel"))
