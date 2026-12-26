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
	_paint("calcada", _cobble)
	_paint("barranco", _bank)
	_paint("chocolate", _chocolate)
	_paint("telhado", _roof)
	_paint("enxaimel", _timber)
	_paint("tijolo", _brick)
	_paint("ladrilho", _tile)
	_paint("vagao", _wagon)
	_paint("parreiral", _vineyard)
	_paint("rachada", _cracked)
	_paint("basalto", _slab)
	_paint("cais", _quay)
	_paint("brasa", _ember)
	_paint("aco", _steel)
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


## Paralelepípedo de rua da serra.
func _cobble(x: int, y: int) -> Color:
	var row: int = y / 4
	if y % 4 == 3 or (x + row % 2 * 4) % 8 == 7:
		return Color("#8A7F8C")
	var stone: int = (x + row % 2 * 4) / 8
	return [Color("#B9AEB4"), Color("#C9BFC2"), Color("#ADA2AC")][int(
		_chance(stone % 4, row, 8) * 3.0
	)]


## Barranco: terra vermelha em camadas, com raiz e pedra.
func _bank(x: int, y: int) -> Color:
	if _chance(x / 3, y / 2, 9) > 0.93:
		return Color("#B98A78")
	if (y + int(2.0 * sin(x * TAU / SIDE))) % 8 == 0:
		return Color("#6E3A30")
	return Color("#96543E") if _chance(x / 4, y, 10) > 0.7 else Color("#85483A")


## Barra de chocolate: um quadradinho a cada meio metro.
func _chocolate(x: int, y: int) -> Color:
	var at: Vector2i = Vector2i(x % 8, y % 8)
	if at.x == 7 or at.y == 7:
		return Color("#3E2016")
	if at.x == 0 or at.y == 0:
		return Color("#9A6040")
	return Color("#744129") if at.x == 6 or at.y == 6 else Color("#83492F")


func _roof(x: int, y: int) -> Color:
	var row: int = y / 4
	if y % 4 == 3 or (x + row % 2 * 2) % 4 == 3:
		return Color("#8A3524")
	return Color("#D26A48") if y % 4 == 0 else Color("#C2563A")


## Parede branca com vigas de madeira à mostra.
func _timber(x: int, y: int) -> Color:
	if x < 3 or y < 3 or absi(x - y) < 2:
		return Color("#5B3422")
	return Color("#EBDCBE") if _chance(x, y, 11) > 0.92 else Color("#FFF3DC")


## Parede de estação antiga.
func _brick(x: int, y: int) -> Color:
	var row: int = y / 4
	if y % 4 == 3 or (x + row % 2 * 4) % 8 == 7:
		return Color("#D9B99A")
	return Color("#A8503C") if _chance(x / 8, row, 12) > 0.6 else Color("#B95F46")


## Piso de plataforma, em dois tons.
func _tile(x: int, y: int) -> Color:
	if x % 16 == 15 or y % 16 == 15:
		return Color("#B79A72")
	return Color("#EAD3A6") if (x / 16 + y / 16) % 2 == 0 else Color("#DDBF8C")


## Lateral de vagão: tábuas em pé com friso.
func _wagon(x: int, y: int) -> Color:
	if y % 16 == 1:
		return Color("#F9B233")
	if x % 8 == 7:
		return Color("#5E1626")
	return Color("#9A2C40") if x % 8 == 0 else Color("#842238")


## Terra entre as fileiras de uva.
func _vineyard(x: int, y: int) -> Color:
	if y % 16 < 5:
		return Color("#6B3A8C") if _chance(x, y, 13) > 0.92 else _grass(x, y)
	return Color("#A8714A") if _chance(x / 3, y, 14) > 0.75 else Color("#B98256")


## Tábua velha, mais clara que o tablado e com rachaduras escuras em zigue-zague.
func _cracked(x: int, y: int) -> Color:
	var bend: int = absi(posmod(x, 8) - 4)
	if y == 4 + bend or (x > 12 and y == 20 - bend) or (posmod(x - y, SIDE) == 9 and y > 6):
		return Color("#4A2C28")
	if y % 16 == 15 or (x == 16 and y > 15):
		return Color("#8F6A4A")
	return Color("#D3B083") if _chance(x / 5, y, 15) > 0.8 else Color("#E3C79C")


## Laje de basalto das calçadas de Porto Alegre: pedras de tamanhos diferentes.
func _slab(x: int, y: int) -> Color:
	var row: int = y / 8
	var wide: int = [16, 11, 8, 13][row % 4]
	var at: int = x + row * 5
	if y % 8 == 7 or posmod(at, SIDE) % wide == wide - 1:
		return Color("#6E6A78")
	var stone: float = _chance(posmod(at, SIDE) / wide, row, 16)
	return (
		Color("#A9A7B3") if stone > 0.6 else (Color("#9A98A6") if stone > 0.3 else Color("#B7B4BD"))
	)


## Muro do cais: blocos grandes, com limo perto da água.
func _quay(x: int, y: int) -> Color:
	var row: int = y / 16
	if y % 16 == 15 or (x + row * 8) % 16 == 15:
		return Color("#7C6A66")
	if _chance(x / 2, y, 17) > 0.95:
		return Color("#6F8A66")
	return Color("#C4AE98") if y % 16 == 0 else Color("#B39C88")


## Carvão em brasa.
func _ember(x: int, y: int) -> Color:
	var lump: Vector2i = Vector2i((x + y / 6 % 2 * 3) / 6, y / 6)
	var hot: float = _chance(lump.x, lump.y, 18)
	if (x + y / 6 % 2 * 3) % 6 == 5 or y % 6 == 5:
		return Color("#F9B233") if hot > 0.4 else Color("#E8742C")
	return Color("#D7263D") if hot > 0.75 else (Color("#5E2A2C") if hot > 0.4 else Color("#3A2A33"))


## Barras de aço vistas de cima.
func _steel(x: int, _y: int) -> Color:
	return [Color("#4A4452"), Color("#C9CED6"), Color("#A9AEBA"), Color("#7C7A8A")][x % 8 / 2]
