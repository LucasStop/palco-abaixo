class_name SceneScreen
extends UiScreen

## T06: a história antes ou depois da fase, conforme `ui.screen_id`. Vira a página
## sozinha e nunca passa de 20 segundos. Em grupo, acaba quando todos aceitam pular.

const SECONDS: float = 20.0
const TEXT_WIDTH: float = 900.0
const BUTTON_WIDTH: float = 320.0
const STRIPE: float = 48.0
const STRIPES_HEIGHT: float = 26.0
const LINE: float = 3.0

var next_button: Button
var skip_button: Button
var page: int = 0

var _city: StringName
var _which: StringName
var _pages: Array[StoryShot]
var _spent: float = 0.0
var _is_over: bool = false
var _tableau: Tableau
var _box: PanelContainer = PanelContainer.new()
var _lobby: GameLobby
var _step: UiLabel
var _text: UiLabel = UiLabel.new("", [""], &"StoryLabel")
var _votes: UiLabel = UiLabel.new("", [""], &"SmallLabel")


func build() -> void:
	_lobby = ui.main.lobby
	_city = ui.main.level
	_which = ui.screen_id
	_pages = CityStory.of(_city).pages(_which)
	_box.theme_type_variation = &"StoryPanel"
	add_child(_box)
	_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.draw.connect(_draw_stripes)
	_box.resized.connect(_aim)
	var line: HBoxContainer = HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_child(line)
	var words: VBoxContainer = UiKit.column(&"TightColumn")
	words.custom_minimum_size.x = minf(TEXT_WIDTH, size.x - BUTTON_WIDTH - 2.0 * UiKit.MARGINS)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(words)
	_step = UiLabel.new("", [""], &"CaptionLabel")
	for label: UiLabel in [_step, _text, _votes]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.add_child(label)
	var actions: VBoxContainer = UiKit.column()
	actions.custom_minimum_size.x = BUTTON_WIDTH
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(actions)
	next_button = UiKit.button("COMMON_CONTINUE", turn, &"PrimaryButton")
	actions.add_child(next_button)
	skip_button = UiKit.button("SCENE_SKIP", back)
	actions.add_child(skip_button)
	_lobby.changed.connect(refresh)
	_show_page()


func main_focus() -> Control:
	return skip_button if next_button.disabled else next_button


## Sozinho, pula na hora. Em grupo, aceita pular ou volta atrás.
func back() -> bool:
	if _lobby.is_open():
		_lobby.skip(not _lobby.me().skipping)
	else:
		_finish()
	return true


## A página seguinte; na última, segue adiante.
func turn() -> void:
	if page + 1 < _pages.size():
		page += 1
		_show_page()
	elif not _lobby.is_open():
		_finish()
	elif not _lobby.me().skipping:
		_lobby.skip(true)


func refresh() -> void:
	if not is_inside_tree():
		return
	# O aviso de que a fase começou chega com esta tela ainda aberta.
	if _lobby.is_open() and (_lobby.place != _which or _lobby.me() == null):
		return
	var waiting: bool = _lobby.is_open() and _lobby.me().skipping
	var is_last: bool = page == _pages.size() - 1
	next_button.text = "COMMON_CONTINUE"
	if is_last:
		next_button.text = "MAP_BACK" if _which == &"after" else "SCENE_ENTER"
	next_button.disabled = is_last and waiting
	skip_button.text = "SCENE_STAY" if waiting else "SCENE_SKIP"
	if next_button.disabled and next_button.has_focus():
		skip_button.grab_focus()
	var votes: int = _lobby.count_skipping()
	_votes.visible = votes > 0
	_votes.show_text("SCENE_WAIT" if waiting else "SCENE_VOTES", [votes, _lobby.count_ready()])
	if _lobby.is_open() and votes == _lobby.count_ready():
		_finish()


## Quem hospeda é dono do limite: a cena acaba para todos quando o tempo dele acaba.
func _process(delta: float) -> void:
	_spent += delta
	if _spent >= SECONDS:
		_finish()
	elif page + 1 < _pages.size() and _spent >= SECONDS * (page + 1) / _pages.size():
		turn()


## Uma vez só: abrir o mapa avisa a sala, e o aviso chega aqui com os votos completos.
func _finish() -> void:
	if not _is_over:
		_is_over = true
		ui.main.end_scene()


func _exit_tree() -> void:
	_clear()
	ui.main.look()


func _show_page() -> void:
	_clear()
	_tableau = Tableau.new(_pages[page])
	ui.main.view.world.add_child(_tableau)
	_aim()
	_step.show_text("SCENE_STEP", [tr(ui.main.level_key()), page + 1, _pages.size()])
	_text.show_text(CityStory.text_key(_city, _which, page))
	# Quem vira a página antes ganha o tempo inteiro da seguinte.
	_spent = maxf(_spent, SECONDS * page / _pages.size())
	refresh()


## O ponto da página fica no meio do que a faixa de texto deixa livre.
func _aim() -> void:
	var camera: Camera3D = ui.main.view.camera
	var hidden: float = (_box.size.y + STRIPES_HEIGHT) / size.y
	ui.main.look(_pages[page].aim - camera.basis.y * camera.size * hidden / 2.0)


func _clear() -> void:
	if _tableau != null:
		_tableau.queue_free()
		_tableau = null


func _draw_stripes() -> void:
	var ink: Color = get_theme_color(&"outline", &"Tokens")
	var colors: Array[Color] = [
		get_theme_color(&"red", &"Tokens"), get_theme_color(&"background", &"Tokens")
	]
	for index: int in ceili(_box.size.x / STRIPE):
		var at: Rect2 = Rect2(index * STRIPE, -STRIPES_HEIGHT, STRIPE, STRIPES_HEIGHT)
		_box.draw_rect(at, colors[index % 2])
	_box.draw_rect(Rect2(0, -STRIPES_HEIGHT - LINE, _box.size.x, LINE), ink)
