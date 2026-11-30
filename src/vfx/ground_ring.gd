class_name GroundRing
extends Node2D
## Anel que se expande no chão e some. Marca eventos (esquiva perfeita).

var color: Color = Color.WHITE
var max_radius: float = 22.0
var duration: float = 0.35

var _time: float = 0.0


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


func _process(delta: float) -> void:
	_time += delta
	if _time >= duration:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var t := _time / duration
	var ring_color := color
	ring_color.a *= 1.0 - t
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_arc(Vector2.ZERO, max_radius * (1.0 - pow(1.0 - t, 3.0)), 0.0, TAU, 24, ring_color, 1.5)
