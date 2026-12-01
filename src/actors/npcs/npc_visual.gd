extends SheetVisual
## Visual de um personagem parado (NPC): respira e vira o rosto para o herói
## quando ele chega perto.

## Para onde olha quando não há ninguém perto (direção em tela).
@export var rest_facing: Vector2 = Vector2(-1.0, 0.5)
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
		var direction := IsoMath.direction_8(_facing)
		_glow.glow_at = sheet.marker(&"glow", &"idle", frame, direction)
		_glow.lit = sheet.marker_lit(&"glow", &"idle", frame, direction)


func _draw() -> void:
	draw_shadow(11.0)
