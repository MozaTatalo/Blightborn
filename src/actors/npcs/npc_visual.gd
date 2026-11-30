extends SheetVisual
## Visual de um personagem parado (NPC): respira e vira o rosto para o herói
## quando ele chega perto.

## Para onde olha quando não há ninguém perto (direção em tela).
@export var rest_facing: Vector2 = Vector2(-1.0, 0.5)
## Distância (px) em que passa a olhar para o herói.
@export var notice_range: float = 70.0

var _time: float = 0.0
var _facing: Vector2


func _ready() -> void:
	super()
	_facing = rest_facing
	_time = randf() * 4.0


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	var hero := get_tree().get_first_node_in_group(&"hero") as Node2D
	if hero != null and global_position.distance_to(hero.global_position) < notice_range:
		_facing = global_position.direction_to(hero.global_position)
	else:
		_facing = rest_facing
	show_frame(&"idle", sheet.frame_at(&"idle", _time), _facing)


func _draw() -> void:
	draw_shadow(8.0)
