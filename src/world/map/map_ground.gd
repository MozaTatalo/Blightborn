class_name MapGround
extends Node2D
## Desenha o chão do mapa: os tiles de terreno e, por cima, os detalhes planos
## (sangue seco, ossos, veias da praga). É estático: desenha uma vez só.

var _layout: MapLayout
var _catalog: PropCatalog


func setup(layout: MapLayout, catalog: PropCatalog) -> void:
	_layout = layout
	_catalog = catalog
	queue_redraw()


func _draw() -> void:
	if _layout == null:
		return
	var tile_size := Vector2(IsoMath.TILE_SIZE)
	for tile: Vector2i in _layout.terrain:
		var terrain_name := _layout.terrain[tile]
		var period := _catalog.terrain_period(terrain_name)
		var source := Rect2(Vector2(posmod(tile.x, period), posmod(tile.y, period)) * tile_size, tile_size)
		var target := Rect2(IsoMath.tile_to_screen(tile) - tile_size * 0.5, tile_size)
		var light: float = 1.0 - float(_layout.tile_shade.get(tile, 0.0))
		draw_texture_rect_region(_catalog.terrain_texture(terrain_name), target, source, Color(light, light, light))

	for decal: Dictionary in _layout.decals:
		var decal_name: StringName = decal["name"]
		var region := _catalog.decal_region(decal_name)
		var top_left := IsoMath.cart_to_iso(decal["at"]).round() - _catalog.decal_anchor(decal_name)
		var target := Rect2(top_left, region.size)
		if decal.get("flip", false):
			target = Rect2(top_left + Vector2(region.size.x, 0.0), Vector2(-region.size.x, region.size.y))
		draw_texture_rect_region(_catalog.decals_texture, target, region)

	# Peças rasteiras (ex.: cova) entram aqui: não precisam de ordenação Y.
	for prop: Dictionary in _layout.props:
		var prop_name: StringName = prop["name"]
		if _catalog.prop_kind(prop_name) != &"flat":
			continue
		var region := _catalog.prop_region(prop_name)
		var top_left := IsoMath.cart_to_iso(prop["at"]).round() - _catalog.prop_anchor(prop_name)
		draw_texture_rect_region(_catalog.props_texture, Rect2(top_left, region.size), region)
