@tool
class_name IsoGrid
extends Node2D
## Desenha uma grade isométrica 2:1 de referência (sem tileset ainda).

@export var size_in_tiles: Vector2i = Vector2i(12, 12):
	set(value):
		size_in_tiles = value
		queue_redraw()
@export var line_color: Color = Color(0.35, 0.28, 0.26, 0.5):
	set(value):
		line_color = value
		queue_redraw()
@export var fill_color: Color = Color(0.12, 0.10, 0.09):
	set(value):
		fill_color = value
		queue_redraw()


func _draw() -> void:
	var half := Vector2(IsoMath.TILE_SIZE) * 0.5
	for x: int in size_in_tiles.x:
		for y: int in size_in_tiles.y:
			var c := IsoMath.tile_to_screen(Vector2i(x, y) - size_in_tiles / 2)
			var diamond := PackedVector2Array([
				c + Vector2(0, -half.y), c + Vector2(half.x, 0),
				c + Vector2(0, half.y), c + Vector2(-half.x, 0),
			])
			draw_colored_polygon(diamond, fill_color.darkened(0.15 * ((x + y) % 2)))
			diamond.append(diamond[0])
			draw_polyline(diamond, line_color, 1.0)
