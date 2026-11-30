class_name Brazier
extends StaticBody2D
## Braseiro: ponto de luz fixo da arena. Solta brasas de vez em quando.

const STONE := Color(0.30, 0.28, 0.27)
const STONE_DARK := Color(0.18, 0.17, 0.17)
const FLAME := Color(1.0, 0.55, 0.15)
const FLAME_CORE := Color(1.0, 0.9, 0.55)

var _time: float = 0.0
var _ember_left: float = 0.0


func _ready() -> void:
	_time = randf() * 10.0


func _process(delta: float) -> void:
	_time += delta
	_ember_left -= delta
	if _ember_left <= 0.0:
		_ember_left = randf_range(0.25, 0.8)
		Vfx.embers(global_position + Vector2(randf_range(-3.0, 3.0), -16.0))
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.5))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-2, -10, 4, 10), STONE_DARK)
	draw_colored_polygon(
		PackedVector2Array([Vector2(-7, -15), Vector2(7, -15), Vector2(4, -9), Vector2(-4, -9)]), STONE
	)
	# Chama: três línguas que oscilam.
	for i: int in 3:
		var sway := sin(_time * (7.0 + i * 2.3) + i) * 1.5
		var height := 7.0 + sin(_time * (9.0 + i * 3.1)) * 2.0 - i * 1.5
		var x := (i - 1) * 3.0
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(x - 2.5, -15), Vector2(x + 2.5, -15), Vector2(x + sway, -15.0 - height),
			]),
			FLAME if i != 1 else FLAME_CORE,
		)
