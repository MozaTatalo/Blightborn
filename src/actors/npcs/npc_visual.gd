extends SheetVisual
## Visual de um personagem parado (NPC): respira e vira o rosto para o herói
## quando ele chega perto.

## Para que lado olha quando não há ninguém perto (só o sinal de x importa).
@export var rest_facing: Vector2 = Vector2.LEFT
## Distância (px) em que passa a olhar para o herói.
@export var notice_range: float = 70.0

var _time: float = 0.0
var _facing: Vector2
var _glow: ActorGlow


func _ready() -> void:
	super()
	_facing = rest_facing
	_time = randf() * 4.0
	if sheet.has_marker(&"glow"):
		_glow = ActorGlow.new()
		_glow.name = "Glow"
		add_child(_glow)


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	var hero := get_tree().get_first_node_in_group(&"hero") as Node2D
	if hero != null and global_position.distance_to(hero.global_position) < notice_range:
		_facing = global_position.direction_to(hero.global_position)
	else:
		_facing = rest_facing
	var frame := sheet.frame_at(&"idle", _time)
	show_frame(&"idle", frame, _facing)
	if _glow != null:
		_glow.glow_at = marker_at(&"glow", &"idle", frame)
		_glow.lit = sheet.marker_lit(&"glow", &"idle", frame)


func _draw() -> void:
	draw_shadow(14.0)
