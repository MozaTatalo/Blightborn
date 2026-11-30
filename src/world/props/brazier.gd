class_name Brazier
extends StaticBody2D
## Braseiro: ponto de luz fixo da arena. Base de ferro (sprite do atlas de
## props), chama animada e brasas de vez em quando.

const FLAME_FRAMES := 8
const FLAME_FPS := 11.0

@onready var _flame: Sprite2D = $Flame

var _time: float = 0.0
var _ember_left: float = 0.0


func _ready() -> void:
	_time = randf() * 10.0
	var base := PropCatalog.shared().make_sprite(&"brazier")
	add_child(base)
	move_child(base, 0)


func _process(delta: float) -> void:
	_time += delta
	_flame.frame = int(_time * FLAME_FPS) % FLAME_FRAMES
	_ember_left -= delta
	if _ember_left <= 0.0:
		_ember_left = randf_range(0.25, 0.8)
		Vfx.embers(global_position + Vector2(randf_range(-3.0, 3.0), -22.0))
