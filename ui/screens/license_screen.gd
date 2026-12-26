class_name LicenseScreen
extends UiScreen

## T00: só na primeira abertura. O acordo da Epic só deixa entregar a biblioteca a
## quem aceita a licença do jogo (docs/adr/0001-stack.md).

## Subir quando o texto mudar: o jogo pergunta de novo.
const VERSION: String = "1"
const WIDTH: float = 1200.0
const TEXTS: Array[String] = ["LICENSE_USE", "LICENSE_ONLINE", "LICENSE_AS_IS"]

var accept_button: Button


func build() -> void:
	add_child(Bunting.new())
	var inside: VBoxContainer = UiKit.panel(self, WIDTH)
	var title: UiLabel = UiLabel.new("LICENSE_TITLE", [], &"TitleLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	inside.add_child(title)
	for key: String in TEXTS:
		var text: UiLabel = UiLabel.new(key)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		inside.add_child(text)
	var actions: HFlowContainer = HFlowContainer.new()
	inside.add_child(actions)
	accept_button = UiKit.button("LICENSE_ACCEPT", _accept, &"PrimaryButton")
	actions.add_child(accept_button)
	actions.add_child(UiKit.button("MENU_QUIT", ui.main.quit))


func main_focus() -> Control:
	return accept_button


func _accept() -> void:
	Options.current.license = VERSION
	Options.current.save()
	ui.go(&"menu")
