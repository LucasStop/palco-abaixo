class_name HudScreen
extends UiScreen

## T05: vidas, pedaços, peso e avisos. Só lê o estado que todos os lados têm, e
## nada aqui pega o mouse.

const FLAG_SECONDS: float = 4.0
const LEFT_SECONDS: float = 5.0
const CAPTION_SECONDS: float = 3.0
const NOTICES_WIDTH: float = 820.0
const MARGIN: int = 48
const NOTICES_GAP: float = 16.0
const BAR_WIDTH: float = 260.0
const BOSS_WIDTH: float = 720.0
const BOSS_TURNS: int = 3
## Altura da placa sobre a trava, em metros.
const SIGN_LIFT: float = 2.2
## Folga entre a borda da tela e a placa de um lugar apontado fora dela.
const PIN_EDGE: float = 24.0
const JUMP_TIPS: Array[String] = [
	"TIP_JUMP_SEAMSTRESS", "TIP_JUMP_ACCORDIONIST", "TIP_JUMP", "TIP_JUMP"
]

## O que a pessoa já fez desde que abriu o jogo: a dica não volta.
static var learned: Dictionary[StringName, bool] = {}

var team: PanelContainer
var me: PanelContainer
var lives: UiLabel
var weight: UiLabel
var load_text: UiLabel
var power: HBoxContainer
var power_text: UiLabel
var power_bar: ProgressBar
var boss: PanelContainer
var caption: PanelContainer
var caption_text: UiLabel
## Avisos à vista, pelo assunto.
var notices: Dictionary[StringName, PanelContainer] = {}
## Placas à vista, pelo índice da peça.
var signs: Dictionary[int, PanelContainer] = {}
## Lugares apontados à vista, por quem apontou.
var pins: Dictionary[int, PanelContainer] = {}

var _lives_word: UiLabel
var _pieces: HBoxContainer
var _power_icon: PixelIcon
var _boss_icons: HBoxContainer
var _boss_text: UiLabel
var _boss_bar: ProgressBar
var _list: VBoxContainer = UiKit.column(&"TightColumn")
## Quanto falta para um aviso passageiro sumir.
var _left: Dictionary[StringName, float] = {}
var _caption_left: float = 0.0
var _flag: int = -1


func build() -> void:
	var mine: Player = _mine()
	_build_team(ui.main.arena.stage)
	if mine != null:
		_flag = mine.walker.flag
		_build_me(mine)
	ui.main.pings.pinged.connect(_on_pinged)
	if ui.main.arena.effects != null:
		ui.main.arena.effects.noted.connect(show_caption)
	_build_boss()
	caption = _box(&"CaptionPanel", Control.PRESET_BOTTOM_RIGHT)
	caption_text = UiKit.one_line("", [""])
	caption.add_child(caption_text)
	caption.hide()
	_list.custom_minimum_size.x = NOTICES_WIDTH
	add_child(_list)
	_list.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_list.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_process(0.0)
	_let_clicks_through(self)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause"):
		return
	get_viewport().set_input_as_handled()
	if ui.dialog != null:
		UiSound.ring(&"back")
		ui.dialog.back()
	else:
		UiSound.ring(&"confirm")
		PauseDialog.open(ui)


func show_left(who: Balance.Who) -> void:
	_flash(&"left", LEFT_SECONDS, "HUD_LEFT", [WhoCard.called_first(who)], Notice.Kind.WARNING)


func _on_pinged(id: int) -> void:
	# Quem apontou já sabe.
	if not is_inside_tree() or id == multiplayer.get_unique_id():
		return
	var arena: Arena = ui.main.arena
	var called: String = WhoCard.called_first(arena.player_with(id).walker.who)
	_flash(&"ping", arena.stage.balance.ping_seconds, "HUD_PING", [called])


## Som importante, em texto (US-19).
func show_caption(key: String) -> void:
	if not Options.current.captions:
		return
	caption_text.show_text("", ["[%s]" % tr(key)])
	caption.show()
	_caption_left = CAPTION_SECONDS


## `turned` é quantas vezes a grelha já virou, e `part`, de 0 a 1, quanto falta
## segurar o peso desta vez.
func show_boss(turned: int, part: float) -> void:
	boss.show()
	for index: int in BOSS_TURNS:
		var icon: String = "fogo" if index < turned else "vazio"
		(_boss_icons.get_child(index) as PixelIcon).texture = _icon(icon)
	var key: String = "BOSS_HOLD" if part > 0.0 else "BOSS_GATHER"
	if _boss_text.key != key:
		_boss_text.show_text(key)
	# Vencida, ela não pede mais nada.
	_boss_text.visible = turned < BOSS_TURNS
	_boss_bar.visible = part > 0.0
	_boss_bar.value = part


func _process(delta: float) -> void:
	var arena: Arena = ui.main.arena
	if arena == null:
		return
	var stage: Stage = arena.stage
	_show_team(stage)
	_place_signs(arena)
	_place_pins(arena)
	if arena.is_boss_time():
		show_boss(stage.boss.turned, stage.boss.part())
	var mine: Player = _mine()
	if mine != null:
		_show_me(stage, mine.walker)
		_watch(stage, mine.walker)
		_show_tip(stage, mine.walker)
	_expire(delta)
	# Os painéis do alto crescem com o texto; os avisos ficam abaixo deles.
	var above: Control = boss if boss.visible else team
	_list.offset_top = above.get_rect().end.y + NOTICES_GAP


func _mine() -> Player:
	return ui.main.arena.player_with(multiplayer.get_unique_id())


func _show_team(stage: Stage) -> void:
	_write(lives, "", [stage.lives])
	lives.theme_type_variation = &"LastLifeLabel" if stage.lives <= 1 else &"HeadingLabel"
	_write(_lives_word, "HUD_LIFE" if stage.lives == 1 else "HUD_LIVES", [])
	var found: int = stage.found_shards().size()
	for index: int in _pieces.get_child_count():
		var icon: Texture2D = _icon("pedaco" if index < found else "vazio")
		if (_pieces.get_child(index) as PixelIcon).texture != icon:
			(_pieces.get_child(index) as PixelIcon).texture = icon


func _show_me(stage: Stage, walker: Walker) -> void:
	_write(weight, "COMMON_WEIGHT", [stage.weight_of(walker)])
	_write(load_text, "HUD_LOAD", [walker.burden])
	load_text.visible = walker.burden > 0
	var worn: Prop = stage.power_of(walker.id)
	power.visible = worn != null
	if worn == null:
		return
	var is_balloon: bool = worn.kind == Balance.Thing.BALLOON
	_power_icon.texture = _icon("balao" if is_balloon else "milho")
	var amount: int = stage.balance.balloon_weight if is_balloon else stage.balance.corn_weight
	var key: String = "HUD_BALLOON" if is_balloon else "HUD_CORN"
	_write(power_text, key, [amount, ceili(worn.left)])
	power_bar.value = worn.left / stage.balance.power_seconds


func _watch(stage: Stage, walker: Walker) -> void:
	_toggle(&"last", stage.lives == 1, Notice.Kind.ERROR, "HUD_LAST_LIFE")
	var wait: int = maxi(1, ceili(stage.balance.respawn_after - walker.out_for))
	_toggle(&"fell", walker.is_out(), Notice.Kind.WARNING, "HUD_FELL", [wait])
	var missing: int = 0
	for other: Walker in stage.walkers:
		missing += int(not stage.is_home(other))
	var is_waiting: bool = missing > 0 and stage.is_home(walker)
	var key: String = "HUD_ARRIVED_ONE" if missing == 1 else "HUD_ARRIVED"
	_toggle(&"arrived", is_waiting, Notice.Kind.INFO, key, [missing])
	if walker.flag > _flag:
		_flag = walker.flag
		_flash(&"flag", FLAG_SECONDS, "HUD_FLAG")


## Uma dica por vez, até a pessoa fazer aquilo uma vez.
func _show_tip(stage: Stage, walker: Walker) -> void:
	if walker.jump:
		learned[&"jump"] = true
	if walker.burden > 0:
		learned[&"act"] = true
	if walker.skill:
		learned[&"skill"] = true
	var tip: StringName = &""
	if not learned.has(&"jump"):
		tip = &"jump"
	elif walker.who == Balance.Who.MASON and not learned.has(&"skill"):
		tip = &"skill"
	elif not learned.has(&"act") and _is_near_thing(stage, walker):
		tip = &"act"
	var texts: Dictionary[StringName, String] = {
		&"jump": JUMP_TIPS[walker.who], &"skill": "TIP_SLAM", &"act": "TIP_GRAB"
	}
	for action: StringName in texts:
		var id: StringName = "tip_" + action
		if action != tip:
			_drop_notice(id)
		elif not notices.has(id):
			var box: PanelContainer = PanelContainer.new()
			box.theme_type_variation = &"NoticeInfo"
			var line: HBoxContainer = HBoxContainer.new()
			box.add_child(line)
			line.add_child(Prompt.new(action))
			var text: UiLabel = UiLabel.new(texts[action])
			text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(text)
			_add_notice(id, box)


func _is_near_thing(stage: Stage, walker: Walker) -> bool:
	var at: Vector3 = stage.world_of(walker)
	return stage.props.any(
		func(prop: Prop) -> bool:
			var is_free: bool = not prop.is_power() and prop.held_by == 0 and not prop.is_out()
			return is_free and stage.world_of(prop).distance_to(at) < 2.0 * stage.balance.grab_reach
	)


## Placa em cima de cada trava com alguém: quanto peso tem e quanto falta.
func _place_signs(arena: Arena) -> void:
	var to_here: Transform2D = get_global_transform_with_canvas().affine_inverse()
	for index: int in arena.stage.pieces.size():
		var piece: Piece = arena.stage.pieces[index]
		var data: SolidData = piece.data
		var is_asked: bool = (
			arena.is_boss_time()
			and not arena.stage.boss.is_down()
			and piece == arena.stage.boss.asked()
		)
		if data.kind != SolidData.Kind.PLATE and data.kind != SolidData.Kind.RIM:
			continue
		var on: int = arena.stage.load_on(index)
		# A borda que a churrasqueira pede fica marcada mesmo vazia.
		if (on == 0 or data.kind == SolidData.Kind.RIM) and not is_asked:
			if signs.has(index):
				signs[index].queue_free()
				signs.erase(index)
			continue
		if not signs.has(index):
			signs[index] = _new_sign()
		if is_asked:
			var need: int = arena.stage.boss.weight()
			_write_sign(signs[index], on, need, on >= need, "SIGN_HOLD")
		else:
			# O peso chega à tela um passo antes de a trava abrir.
			var is_open: bool = piece.value > 0.0 or on >= data.need
			_write_sign(signs[index], on, data.need, is_open, "SIGN_OPEN")
		var spot: Vector2 = ui.main.view.on_screen(data.top + Vector3.UP * SIGN_LIFT)
		var box: Vector2 = signs[index].get_combined_minimum_size()
		signs[index].size = box
		signs[index].position = to_here * spot - Vector2(box.x / 2.0, box.y)
		# De longe, a placa da borda pedida para no canto da tela e diz para onde ir.
		if is_asked:
			var edge: Vector2 = Vector2(PIN_EDGE, PIN_EDGE)
			signs[index].position = signs[index].position.clamp(edge, size - box - edge)


## Placa em cima de cada lugar apontado. Fora da tela, ela para na borda.
func _place_pins(arena: Arena) -> void:
	var spots: Dictionary[int, Vector3] = ui.main.pings.spots
	for id: int in pins.keys():
		if not spots.has(id):
			pins[id].queue_free()
			pins.erase(id)
	var to_here: Transform2D = get_global_transform_with_canvas().affine_inverse()
	for id: int in spots:
		if arena.player_with(id) == null:
			continue
		if not pins.has(id):
			pins[id] = _new_pin(arena.player_with(id).walker.who)
		var box: Vector2 = pins[id].get_combined_minimum_size()
		var spot: Vector2 = to_here * ui.main.view.on_screen(spots[id])
		var edge: Vector2 = Vector2(PIN_EDGE, PIN_EDGE)
		pins[id].size = box
		pins[id].position = (spot - Vector2(box.x / 2.0, box.y + PIN_EDGE)).clamp(
			edge, size - box - edge
		)


func _new_pin(who: Balance.Who) -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	made.theme_type_variation = &"SignOk"
	add_child(made)
	move_child(made, 0)
	var line: HBoxContainer = HBoxContainer.new()
	made.add_child(line)
	line.add_child(PixelIcon.new(WhoCard.ICONS[who]))
	line.add_child(UiKit.one_line("HUD_HERE"))
	_let_clicks_through(made)
	return made


func _new_sign() -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	add_child(made)
	# Atrás dos painéis.
	move_child(made, 0)
	var line: HBoxContainer = HBoxContainer.new()
	made.add_child(line)
	line.add_child(PixelIcon.new("peso"))
	line.add_child(UiKit.one_line("SIGN_COUNT", [0, 0], &"HeadingLabel"))
	line.add_child(UiKit.one_line("SIGN_OPEN"))
	_let_clicks_through(made)
	return made


func _write_sign(box: PanelContainer, on: int, need: int, is_ok: bool, done: String) -> void:
	var line: Node = box.get_child(0)
	box.theme_type_variation = &"SignOk" if is_ok else &"Sign"
	(line.get_child(0) as PixelIcon).texture = _icon("ok" if is_ok else "peso")
	_write(line.get_child(1), "SIGN_COUNT", [on, need])
	_write(line.get_child(2), done if is_ok else "SIGN_MISSING", [need - on])


func _toggle(id: StringName, on: bool, kind: Notice.Kind, key: String, args: Array = []) -> void:
	if not on:
		_drop_notice(id)
		return
	if not notices.has(id):
		_add_notice(id, Notice.new(kind, key, args, true))
	_write((notices[id] as Notice).label, key, args)


func _add_notice(id: StringName, box: PanelContainer) -> void:
	notices[id] = box
	_list.add_child(box)
	_let_clicks_through(box)


func _drop_notice(id: StringName) -> void:
	if notices.has(id):
		notices[id].queue_free()
		notices.erase(id)


func _flash(
	id: StringName,
	seconds: float,
	key: String,
	args: Array = [],
	kind: Notice.Kind = Notice.Kind.INFO
) -> void:
	_toggle(id, true, kind, key, args)
	_left[id] = seconds


func _expire(delta: float) -> void:
	for id: StringName in _left.keys():
		_left[id] -= delta
		if _left[id] <= 0.0:
			_left.erase(id)
			_drop_notice(id)
	_caption_left -= delta
	if _caption_left <= 0.0:
		caption.hide()


## A cada quadro, só refaz a frase que mudou.
func _write(label: UiLabel, key: String, args: Array) -> void:
	if label.key != key or label.args != args:
		label.show_text(key, args)


func _icon(id: String) -> Texture2D:
	return load("res://assets/ui/icons/%s.png" % id)


func _let_clicks_through(box: Control) -> void:
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for inside: Node in box.find_children("*", "Control", true, false):
		(inside as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_team(stage: Stage) -> void:
	team = _box(&"HudPanel", Control.PRESET_TOP_LEFT)
	var inside: VBoxContainer = UiKit.column(&"TightColumn")
	team.add_child(inside)
	var line: HBoxContainer = HBoxContainer.new()
	inside.add_child(line)
	line.add_child(PixelIcon.new("vida"))
	lives = UiKit.one_line("", [0], &"HeadingLabel")
	line.add_child(lives)
	_lives_word = UiKit.one_line("HUD_LIVES")
	line.add_child(_lives_word)
	_pieces = UiKit.pieces(0, stage.taken.size())
	inside.add_child(_pieces)


func _build_me(player: Player) -> void:
	me = _box(&"HudPanel", Control.PRESET_BOTTOM_LEFT)
	var inside: VBoxContainer = UiKit.column(&"TightColumn")
	me.add_child(inside)
	var line: HBoxContainer = HBoxContainer.new()
	inside.add_child(line)
	line.add_child(PixelIcon.new(WhoCard.ICONS[player.walker.who], UiKit.ICON_LARGE))
	var words: VBoxContainer = VBoxContainer.new()
	line.add_child(words)
	var called: UiLabel = UiKit.one_line(WhoCard.NAMES[player.walker.who], [], &"SmallLabel")
	called.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.add_child(called)
	var heavy: HBoxContainer = HBoxContainer.new()
	words.add_child(heavy)
	weight = UiKit.one_line("COMMON_WEIGHT", [0], &"HeadingLabel")
	heavy.add_child(weight)
	if player.crown.visible:
		heavy.add_child(PixelIcon.new("coroa"))
	power = HBoxContainer.new()
	inside.add_child(power)
	_power_icon = PixelIcon.new("balao")
	power.add_child(_power_icon)
	var gauge: VBoxContainer = VBoxContainer.new()
	gauge.custom_minimum_size.x = BAR_WIDTH
	power.add_child(gauge)
	power_text = UiKit.one_line("HUD_BALLOON", [0, 0], &"SmallLabel")
	power_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	gauge.add_child(power_text)
	power_bar = _bar()
	gauge.add_child(power_bar)
	load_text = UiKit.one_line("HUD_LOAD", [0], &"SmallLabel")
	inside.add_child(load_text)


func _build_boss() -> void:
	boss = _box(&"HudPanel", Control.PRESET_CENTER_TOP)
	boss.custom_minimum_size.x = BOSS_WIDTH
	boss.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var inside: VBoxContainer = UiKit.column(&"TightColumn")
	boss.add_child(inside)
	var line: HFlowContainer = UiKit.row()
	inside.add_child(line)
	line.add_child(UiKit.one_line("BOSS_NAME", [], &"HeadingLabel"))
	_boss_icons = HBoxContainer.new()
	line.add_child(_boss_icons)
	for _index: int in BOSS_TURNS:
		_boss_icons.add_child(PixelIcon.new("vazio"))
	_boss_text = UiLabel.new("BOSS_GATHER")
	inside.add_child(_boss_text)
	_boss_bar = _bar()
	inside.add_child(_boss_bar)
	boss.hide()


func _bar() -> ProgressBar:
	var made: ProgressBar = ProgressBar.new()
	made.max_value = 1.0
	made.step = 0.0
	made.show_percentage = false
	return made


## Painel preso a um canto, que cresce para dentro da tela.
func _box(variation: StringName, corner: Control.LayoutPreset) -> PanelContainer:
	var made: PanelContainer = PanelContainer.new()
	made.theme_type_variation = variation
	add_child(made)
	made.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, MARGIN)
	if corner in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT]:
		made.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if corner == Control.PRESET_BOTTOM_RIGHT:
		made.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	return made
