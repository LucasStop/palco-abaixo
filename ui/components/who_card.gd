class_name WhoCard
extends Button

## Um personagem para escolher: ícone, peso e o que ele faz.

const ICONS: Array[String] = ["agulha", "sanfona", "caixote", "capacete"]
const NAMES: Array[String] = ["WHO_SEAMSTRESS", "WHO_ACCORDIONIST", "WHO_VENDOR", "WHO_MASON"]
const SKILLS: Array[String] = [
	"WHO_SEAMSTRESS_SKILL", "WHO_ACCORDIONIST_SKILL", "WHO_VENDOR_SKILL", "WHO_MASON_SKILL"
]
const SIDE: float = 80.0
## Com o texto maior o ícone cede espaço.
const SIDE_SMALL: float = 48.0
const PADDING: int = 19

var who: Balance.Who
var tag: UiLabel

var _inside: MarginContainer = MarginContainer.new()
var _tag_box: PanelContainer = PanelContainer.new()
var _tag_icon: PixelIcon = PixelIcon.new("ok")


func _init(kind: Balance.Who, weight: int) -> void:
	who = kind
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inside.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		_inside.add_theme_constant_override("margin_" + side, PADDING)
	add_child(_inside)
	var column: VBoxContainer = UiKit.column(&"TightColumn")
	_inside.add_child(column)
	var big: bool = Options.current.text_scale <= 1.25
	column.add_child(PixelIcon.new(ICONS[kind], SIDE if big else SIDE_SMALL))
	column.add_child(UiLabel.new(NAMES[kind], [], &"CardLabel"))
	var line: HBoxContainer = HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(line)
	line.add_child(UiKit.one_line("COMMON_WEIGHT", [weight]))
	line.add_child(WeightScale.new(weight))
	var skill: UiLabel = UiLabel.new(SKILLS[kind], [], &"SmallLabel")
	skill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(skill)
	_tag_box.theme_type_variation = &"Tag"
	_tag_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_tag_box)
	var badge: HBoxContainer = HBoxContainer.new()
	_tag_box.add_child(badge)
	badge.add_child(_tag_icon)
	tag = UiKit.one_line("PICK_CHOSEN", [], &"SmallLabel")
	badge.add_child(tag)
	for part: Node in _inside.find_children("*", "Control", true, false):
		(part as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# O botão não cresce com o que tem dentro.
	_inside.minimum_size_changed.connect(_fit)
	show_state(false)


## Com artigo, para o meio de uma frase: "a Costureira".
static func called(kind: int) -> String:
	return TranslationServer.translate(NAMES[kind] + "_THE")


## Com artigo, para o começo de uma frase: "A Costureira".
static func called_first(kind: int) -> String:
	var name_of_kind: String = called(kind)
	return name_of_kind[0].to_upper() + name_of_kind.substr(1)


## `label` é o que diz o cartão que não é de quem joga aqui; vazio não mostra nada.
func show_state(
	mine: bool, label: String = "", chosen: String = "PICK_CHOSEN", is_taken: bool = false
) -> void:
	theme_type_variation = &"CardButtonMine" if mine else &"CardButton"
	disabled = is_taken and not mine
	_tag_icon.visible = mine or is_taken
	_tag_icon.texture = load("res://assets/ui/icons/%s.png" % ("ok" if mine else "cadeado"))
	tag.show_text(chosen if mine else label)
	# Sem rótulo ele só some da vista: os quatro cartões ficam alinhados.
	_tag_box.modulate.a = 1.0 if mine or label != "" else 0.0


func _fit() -> void:
	custom_minimum_size.y = _inside.get_combined_minimum_size().y
