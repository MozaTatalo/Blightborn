class_name MapGround
extends Node2D
## Desenha o chão do palco em corte (a faixa repetida ao longo do mapa), os
## andaimes das plataformas e as miudezas em perfil (ossos, mato, pedras). É estático: desenha uma vez só.

const STAGE := "res://assets/stage/"
const PLANKS := preload("res://assets/stage/platform.png")
const POST := preload("res://assets/stage/post.png")
## Quanto o chão continua além das pontas do palco (debaixo dos muros).
const OVERHANG := 96.0
## Quanto as miudezas afundam no chão (px), para não parecerem coladas por cima.
const SINK := 1.0
## De quantos em quantos px um andaime ganha um esteio.
const POST_SPACING := 64.0

var _layout: MapLayout
var _catalog: PropCatalog


func setup(layout: MapLayout, catalog: PropCatalog) -> void:
	_layout = layout
	_catalog = catalog
	queue_redraw()


func _draw() -> void:
	if _layout == null:
		return
	_tile(_catalog.floor_texture(_layout.floor), -OVERHANG, _layout.length + OVERHANG, 0.0)
	for platform: Dictionary in _layout.platforms:
		var x: float = platform["x"]
		var top := -float(platform["height"])
		var width: float = platform["width"]
		var posts := maxi(roundi(width / POST_SPACING), 1) + 1
		for index: int in posts:
			var post_x := x + 6.0 + (width - 12.0 - POST.get_width()) * index / (posts - 1)
			draw_texture_rect(POST, Rect2(roundf(post_x), top + 4.0, POST.get_width(), -top - 4.0), true)
		_tile(PLANKS, x, x + width, top)

	# Detalhes rasteiros: a base encosta na linha do chão.
	for decal: Dictionary in _layout.decals:
		var decal_name: StringName = decal["name"]
		var region := _catalog.decal_region(decal_name)
		var top_left := Vector2(roundf(float(decal["x"]) - region.size.x * 0.5), SINK - region.size.y)
		var target := Rect2(top_left, region.size)
		if decal.get("flip", false):
			target = Rect2(top_left + Vector2(region.size.x, 0.0), Vector2(-region.size.x, region.size.y))
		draw_texture_rect_region(_catalog.decals_texture, target, region)


## Repete [param texture] na horizontal de [param from] a [param to], com o
## topo em [param top].
func _tile(texture: Texture2D, from: float, to: float, top: float) -> void:
	var period := float(texture.get_width())
	var x := floorf(from / period) * period
	while x < to:
		var left := maxf(x, from)
		var right := minf(x + period, to)
		var source := Rect2(left - x, 0.0, right - left, texture.get_height())
		draw_texture_rect_region(texture, Rect2(left, top, right - left, texture.get_height()), source)
		x += period
