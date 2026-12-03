class_name MapCellar
extends Node2D
## Desenha os porões do palco (ver [member MapLayout.cellars]): a parede do
## fundo, escura, e o piso de pedra. Fica atrás do cenário, que é posto
## dentro do porão como em qualquer outro lugar. É estático.

const BACKWALL := preload("res://assets/stage/backwall.png")
## A parede do porão é mais escura que o muro do pátio: quase não vê a lua.
const WALL_TINT := Color(0.55, 0.52, 0.58)
const VOID := Color(0.03, 0.025, 0.03)

var _layout: MapLayout
var _catalog: PropCatalog


func setup(layout: MapLayout, catalog: PropCatalog) -> void:
	_layout = layout
	_catalog = catalog
	queue_redraw()


func _draw() -> void:
	if _layout == null:
		return
	var floor_texture := _catalog.floor_texture(&"stone")
	for cellar: Dictionary in _layout.cellars:
		var from := float(cellar["x"])
		var width := float(cellar["width"])
		var depth := float(cellar["depth"])
		draw_rect(Rect2(from, 0.0, width, depth), VOID)
		var period := float(BACKWALL.get_width())
		var x := floorf(from / period) * period
		while x < from + width:
			var left := maxf(x, from)
			var right := minf(x + period, from + width)
			draw_texture_rect_region(BACKWALL, Rect2(left, MapLayout.SLAB, right - left, depth - MapLayout.SLAB),
				Rect2(left - x, 0.0, right - left, depth - MapLayout.SLAB), WALL_TINT)
			x += period
		# Sombra da laje no alto da parede.
		draw_rect(Rect2(from, MapLayout.SLAB, width, 6.0), Color(0, 0, 0, 0.45))
		x = floorf(from / floor_texture.get_width()) * floor_texture.get_width()
		while x < from + width:
			var left := maxf(x, from)
			var right := minf(x + floor_texture.get_width(), from + width)
			draw_texture_rect_region(floor_texture, Rect2(left, depth, right - left, floor_texture.get_height()),
				Rect2(left - x, 0.0, right - left, floor_texture.get_height()))
			x += floor_texture.get_width()
