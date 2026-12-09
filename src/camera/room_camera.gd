class_name RoomCamera
extends SideCamera
## Câmera das salas com altura: segue o alvo também na vertical e para nas
## quatro bordas da sala. Tremor, zoom e adiantamento são os da [SideCamera].
##
## Na vertical ela não acompanha cada pulo: o "piso" seguido só sobe quando
## o alvo pisa num lugar mais alto ou passa de [member jump_slack] acima do
## último piso, e desce junto assim que ele cai abaixo dele.
##
## Zona morta (pedido do Italo, 2026-12-09): a câmera fica mais alta e só
## mexe quando o piso sai da faixa entre [member zone_top] e
## [member zone_bottom] (px abaixo do centro da tela). Subir uma passarela
## (~140 px) não mexe a câmera; subir mais alto que isso, ela acompanha.

## Onde o alvo fica ao entrar na sala: na base da faixa (px abaixo do centro).
@export var zone_bottom: float = 112.0
## Mais alto que isto (px abaixo do centro; negativo = acima), a câmera sobe.
@export var zone_top: float = -36.0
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
		_y = _clamp_y(_anchor_y - zone_bottom)
	super()


func _physics_process(delta: float) -> void:
	if is_instance_valid(target):
		var feet := target.global_position.y
		var body := target as CharacterBody2D
		if body == null or body.is_on_floor() or feet > _anchor_y:
			_anchor_y = feet
		elif feet < _anchor_y - jump_slack:
			_anchor_y = feet + jump_slack
		_y = lerpf(_y, _clamp_y(_zone_y(_y)), 1.0 - exp(-vertical_speed * delta))
	super(delta)


## O centro da tela mais perto de [param current] que ainda deixa o piso
## seguido dentro da faixa.
func _zone_y(current: float) -> float:
	return clampf(current, _anchor_y - zone_bottom, _anchor_y - zone_top)


func _fixed_y() -> float:
	return _y


func _clamp_y(y: float) -> float:
	if not _bounds.has_area():
		return y
	var half := get_viewport_rect().size.y * 0.5 / zoom.x
	if _bounds.size.y <= half * 2.0:
		return _bounds.end.y - half
	return clampf(y, _bounds.position.y + half, _bounds.end.y - half)
