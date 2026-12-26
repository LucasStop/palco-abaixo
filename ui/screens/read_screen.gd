class_name ReadScreen
extends UiScreen

## Leitura da licença e dos avisos de terceiros, a partir de Opções, Sobre (T08).
## `data.file` é uma das chaves de `FILES`; `data.paused` volta junto para as opções.

## Arquivo e o botão que o abre.
const FILES: Dictionary[String, String] = {
	"license_pt.txt": "OPT_READ_LICENSE", "notices.txt": "OPT_READ_NOTICES"
}
const FOLDER: String = "res://ui/legal/"
const WIDTH: float = 1500.0
const HEIGHT: float = 640.0
## Pixels por segundo com a direção apertada.
const SPEED: float = 1200.0

var text: RichTextLabel = RichTextLabel.new()
var back_button: Button


func build() -> void:
	add_child(Bunting.new())
	var inside: VBoxContainer = UiKit.panel(self, WIDTH)
	var path: String = FOLDER + str(data["file"])
	# Os avisos são montados com o pacote (`tests/notices.sh`): no editor podem faltar.
	text.text = (
		FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else tr("OPT_NO_FILE")
	)
	text.custom_minimum_size.y = HEIGHT
	text.focus_mode = Control.FOCUS_NONE
	inside.add_child(text)
	text.add_theme_color_override("default_color", text.get_theme_color(&"foreground", &"Tokens"))
	back_button = UiKit.button("COMMON_BACK", back, &"PrimaryButton")
	var line: HFlowContainer = HFlowContainer.new()
	line.add_child(back_button)
	inside.add_child(line)


func main_focus() -> Control:
	return back_button


func back() -> bool:
	ui.go(&"options", {"tab": "about", "paused": data.get("paused", false)})
	return true


## Só há um botão: cima e baixo ficam livres para rolar, no teclado e no controle.
func _process(delta: float) -> void:
	text.get_v_scroll_bar().value += Input.get_axis(&"ui_up", &"ui_down") * SPEED * delta
