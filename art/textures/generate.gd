extends SceneTree

## Desenha as texturas de repetição dos blocos: 32 x 32 pontos para 2 m de fase.
## Rodar: godot --headless --path . -s res://art/textures/generate.gd

const SIDE: int = 32
const FOLDER: String = "res://assets/textures/"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_paint("areia", _sand)
	_paint("falesia", _cliff)
	_paint("grama", _grass)
	_paint("madeira", _wood)
	_paint("lona", _awning)
	quit()


func _paint(name: String, color_at: Callable) -> void:
	var image: Image = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGB8)
	for y: int in SIDE:
		for x: int in SIDE:
			image.set_pixel(x, y, color_at.call(x, y))
	image.save_png(FOLDER + name + ".png")


## Sorteio fixo por ponto: a mesma textura sai igual em qualquer computador.
func _chance(x: int, y: int, seed_value: int) -> float:
	return float(hash(Vector3i(posmod(x, SIDE), posmod(y, SIDE), seed_value)) % 1000) / 1000.0


func _sand(x: int, y: int) -> Color:
	var base: Color = Color("#F2D08C")
	# Marcas de vento curtas e grãos soltos.
	if (y + int(3.0 * sin(x * TAU / SIDE))) % 8 == 0 and _chance(x / 6, y / 8, 1) > 0.35:
		return Color("#E3B86C")
	return Color("#FBE3AE") if _chance(x, y, 2) > 0.96 else base


## Basalto de Torres: colunas em pé, com rachadura e topo claro de cada degrau.
func _cliff(x: int, y: int) -> Color:
	var column: int = x / 8
	var step: int = posmod(y + int(_chance(column, 0, 3) * 32.0), 32)
	if x % 8 == 0 or step == 0:
		return Color("#5B3A41")
	if step == 1:
		return Color("#C98A6B")
	return Color("#8E5A55") if x % 8 > 5 else [Color("#A86C5C"), Color("#B47763")][column % 2]


func _grass(x: int, y: int) -> Color:
	if _chance(x, y, 4) > 0.93:
		return Color("#8FBF5A")
	return Color("#4E9150") if _chance(x / 2, y / 2, 5) > 0.88 else Color("#68A854")


func _wood(x: int, y: int) -> Color:
	if y % 8 == 7:
		return Color("#7A4A2C")
	if y % 8 == 0:
		return Color("#D9975A")
	var plank: int = y / 8
	if x == int(_chance(plank, 0, 6) * 31.0):
		return Color("#8F5630")
	return Color("#AE6E3C") if _chance(x / 5, y, 7) > 0.8 else Color("#C07F48")


func _awning(x: int, y: int) -> Color:
	var red: bool = x / 8 % 2 == 0
	if y % 16 == 15:
		return Color("#A81C30") if red else Color("#E4D0AE")
	return Color("#D7263D") if red else Color("#FFF3DC")
