class_name RoomCamera
extends SideCamera
## Câmera das salas com altura: segue o alvo também na vertical e para nas
## quatro bordas da sala. Tremor, zoom e adiantamento são os da [SideCamera].
##
## Na vertical ela não acompanha cada pulo: só sobe quando o alvo pisa num
## lugar mais alto ou passa de [member jump_slack] acima do último piso, e
## desce junto assim que ele cai abaixo dele.

## Quanto o alvo fica abaixo do centro da tela (px).
@export var feet_below_center: float = 62.0
## Altura (px) que o alvo pode subir no ar sem a câmera ir atrás.
@export var jump_slack: float = 84.0
@export var vertical_speed: float = 6.0

var _bounds := Rect2()
var _anchor_y: float = 0.0
var _y: float = 0.0


## Limites do que a câmera pode mostrar (ver [method RoomMap.camera_bounds]).
func set_bounds(bounds: Rect2) -> void:
	_bounds = bounds
	_span = Vector2(bounds.position.x, bounds.end.x)


func snap_to_target() -> void:
	if is_instance_valid(target):
		_anchor_y = target.global_position.y
		_y = _clamp_y(_anchor_y - feet_below_center)
	super()


func _physics_process(delta: float) -> void:
	if is_instance_valid(target):
		var feet := target.global_position.y
		var body := target as CharacterBody2D
		if body == null or body.is_on_floor() or feet > _anchor_y:
			_anchor_y = feet
		elif feet < _anchor_y - jump_slack:
			_anchor_y = feet + jump_slack
		_y = lerpf(_y, _clamp_y(_anchor_y - feet_below_center), 1.0 - exp(-vertical_speed * delta))
	super(delta)


func _fixed_y() -> float:
	return _y


func _clamp_y(y: float) -> float:
	if not _bounds.has_area():
		return y
	var half := get_viewport_rect().size.y * 0.5 / zoom.x
	if _bounds.size.y <= half * 2.0:
		return _bounds.end.y - half
	return clampf(y, _bounds.position.y + half, _bounds.end.y - half)
