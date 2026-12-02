class_name GroundDecals
extends Node2D
## Manchas permanentes no chão (sangue, restos). A arena guarda a memória da
## luta. Mantém no máximo [member max_stains]; as mais antigas somem.

## A mancha é vista de lado: quase um risco sobre o piso.
const SQUASH := Vector2(1.0, 0.22)

@export var max_stains: int = 400

var _positions: PackedVector2Array = []
var _radii: PackedFloat32Array = []
var _colors: PackedColorArray = []


func _ready() -> void:
	add_to_group(&"ground_decals")


func add_stain(at: Vector2, radius: float, color: Color) -> void:
	_positions.append(to_local(at))
	_radii.append(radius)
	_colors.append(color.darkened(randf_range(0.0, 0.3)))
	if _positions.size() > max_stains:
		_positions.remove_at(0)
		_radii.remove_at(0)
		_colors.remove_at(0)
	queue_redraw()


func _draw() -> void:
	for i: int in _positions.size():
		draw_set_transform(_positions[i].round(), 0.0, SQUASH)
		draw_circle(Vector2.ZERO, _radii[i], _colors[i])
