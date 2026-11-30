class_name MapLayout
extends RefCounted
## Descrição de um mapa, sem nenhum nó: só dados.
##
## Três grades no plano do chão (cartesiano, ver [IsoMath]):
## - [b]tiles[/b] de 32 unidades: o terreno do chão;
## - [b]células[/b] de 16 unidades (meio tile): blocos de parede;
## - posições livres (em unidades de chão): props e detalhes.
##
## Quem monta a cena a partir disto é o [ArenaMap]. Para criar um mapa novo,
## escreva outro script em [code]layouts/[/code] que devolva um MapLayout.

## Lado da célula de parede, em unidades de chão.
const CELL := 16.0

## Tile -> nome do terreno (ver assets/tilesets/ground.json).
var terrain: Dictionary[Vector2i, StringName] = {}
## Tile -> quanto escurecer (0 = normal, 1 = preto). Usado na borda do mapa.
var tile_shade: Dictionary[Vector2i, float] = {}
## Célula -> peça de parede (ver assets/tilesets/props.json).
var blocks: Dictionary[Vector2i, StringName] = {}
## Props soltos: { "name": StringName, "at": Vector2 (chão) }.
var props: Array[Dictionary] = []
## Detalhes planos: { "name": StringName, "at": Vector2 (chão), "flip": bool }.
var decals: Array[Dictionary] = []
## Área jogável, em células (inclui a muralha em volta).
var play_cells: Rect2i
## Onde o herói começa (chão).
var hero_start: Vector2 = Vector2.ZERO
## Pontos nomeados do mapa (chão), para a cena achar lugares sem números
## soltos. Ex.: [code]&"arena_gate"[/code] no Refúgio.
var markers: Dictionary[StringName, Vector2] = {}


## Centro da célula, em unidades de chão.
static func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


## Célula que contém um ponto do chão.
static func cart_to_cell(cart: Vector2) -> Vector2i:
	return Vector2i(floori(cart.x / CELL), floori(cart.y / CELL))


## Tile que contém a célula (o tile t cobre as células 2t-1 e 2t).
static func cell_to_tile(cell: Vector2i) -> Vector2i:
	return Vector2i(floori((cell.x + 1) / 2.0), floori((cell.y + 1) / 2.0))


func fill_terrain(tiles: Rect2i, terrain_name: StringName) -> void:
	for x: int in range(tiles.position.x, tiles.end.x):
		for y: int in range(tiles.position.y, tiles.end.y):
			terrain[Vector2i(x, y)] = terrain_name


func add_prop(prop_name: StringName, at: Vector2) -> void:
	props.append({"name": prop_name, "at": at})


func add_decal(decal_name: StringName, at: Vector2, flip: bool = false) -> void:
	decals.append({"name": decal_name, "at": at, "flip": flip})


## [code]true[/code] se a célula tem um bloco de parede.
func is_blocked(cell: Vector2i) -> bool:
	return blocks.has(cell)
