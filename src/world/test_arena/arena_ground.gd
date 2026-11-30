class_name ArenaGround
extends Node2D
## Chão provisório da arena: lajes isométricas 2:1 gastas, com rachaduras e
## ossos espalhados. Tudo desenhado em código (sem tileset ainda) e sempre
## igual a cada execução (usa uma semente fixa).

@export var size_in_tiles: Vector2i = Vector2i(12, 12)
@export var stone_color: Color = Color(0.20, 0.19, 0.19)
@export var seam_color: Color = Color(0.09, 0.08, 0.09)
@export var layout_seed: int = 1347


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = layout_seed
	var half := Vector2(IsoMath.TILE_SIZE) * 0.5
	var center_tile := Vector2(size_in_tiles) * 0.5

	for x: int in size_in_tiles.x:
		for y: int in size_in_tiles.y:
			var c := IsoMath.tile_to_screen(Vector2i(x, y) - size_in_tiles / 2)
			var diamond := PackedVector2Array([
				c + Vector2(0, -half.y), c + Vector2(half.x, 0),
				c + Vector2(0, half.y), c + Vector2(-half.x, 0),
			])
			# Lajes mais escuras perto da borda, com variação de tom.
			var edge := (Vector2(x + 0.5, y + 0.5) - center_tile).length() / center_tile.x
			var shade := rng.randf_range(-0.06, 0.06) - clampf(edge - 0.6, 0.0, 1.0) * 0.5
			var color := stone_color.lightened(shade) if shade > 0.0 else stone_color.darkened(-shade)
			draw_colored_polygon(diamond, color)
			diamond.append(diamond[0])
			draw_polyline(diamond, seam_color, 1.0)

			if rng.randf() < 0.35:
				_draw_crack(c, rng)
			if rng.randf() < 0.10:
				_draw_bones(c + Vector2(rng.randf_range(-14, 14), rng.randf_range(-6, 6)), rng)
			if rng.randf() < 0.12:
				_draw_moss(c + Vector2(rng.randf_range(-16, 16), rng.randf_range(-7, 7)), rng)


func _draw_crack(center: Vector2, rng: RandomNumberGenerator) -> void:
	var point := center + Vector2(rng.randf_range(-18, 18), rng.randf_range(-8, 8))
	var points := PackedVector2Array([point])
	for i: int in rng.randi_range(2, 4):
		point += Vector2(rng.randf_range(-7, 7), rng.randf_range(-3, 3))
		points.append(point)
	draw_polyline(points, seam_color, 1.0)


func _draw_bones(at: Vector2, rng: RandomNumberGenerator) -> void:
	var bone := Color(0.55, 0.52, 0.45)
	for i: int in rng.randi_range(1, 3):
		var from := at + Vector2(rng.randf_range(-5, 5), rng.randf_range(-2, 2))
		draw_line(from, from + Vector2(rng.randf_range(-5, 5), rng.randf_range(-2, 2)), bone, 1.0)
	if rng.randf() < 0.4:
		draw_rect(Rect2(at.round(), Vector2(3, 3)), bone)
		draw_rect(Rect2(at.round() + Vector2(1, 1), Vector2(1, 1)), Color.BLACK)


func _draw_moss(at: Vector2, rng: RandomNumberGenerator) -> void:
	var moss := Color(0.16, 0.22, 0.13, 0.8)
	draw_set_transform(at.round(), 0.0, Vector2(1.0, 0.5))
	for i: int in rng.randi_range(2, 4):
		draw_circle(Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4)), rng.randf_range(1.5, 3.5), moss)
	draw_set_transform(Vector2.ZERO)
