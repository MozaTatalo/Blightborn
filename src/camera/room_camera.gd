class_name RoomCamera
extends SideCamera
## Câmera das salas com altura: segue o alvo também na vertical e para nas
## quatro bordas da sala. Tremor, zoom e adiantamento são os da [SideCamera].
##
## Na vertical ela não acompanha cada pulo: o "piso" seguido só sobe quando
## o alvo pisa num lugar mais alto ou passa de [member jump_slack] acima do
## último piso, e desce junto assim que ele cai abaixo dele.
##
## Altura da câmera (pedido do Italo, 2026-12-09): com o alvo no chão da
## sala ela fica alta, mostrando o cenário (os pés a [member zone_bottom]
## px abaixo do centro, perto da base da tela). Conforme ele sobe, a câmera
## vai centralizando: a partir de ~90 px acima do chão os pés ficam a
## [member zone_top] px do centro (o corpo no meio da tela), e dali para
## cima ela acompanha, para sempre dar para ver o que há acima dele. Na
## descida é o mesmo caminho ao contrário, sem tranco.

## Pés abaixo do centro da tela (px) com o alvo no chão da sala.
@export var zone_bottom: float = 112.0
## Pés abaixo do centro (px) com o alvo no alto: o corpo fica no meio da tela.
@export var zone_top: float = 24.0
## Altura (px) que o alvo pode subir no ar sem a câmera ir atrás.
@export var jump_slack: float = 84.0
@export var vertical_speed: float = 6.0

var _bounds := Rect2()
## Altura (y global) do chão da sala; INF = ainda não se sabe (usa a do alvo).
var _room_floor: float = INF
var _anchor_y: float = 0.0
var _y: float = 0.0


## Limites do que a câmera pode mostrar (ver [method RoomMap.camera_bounds]).
func set_bounds(bounds: Rect2) -> void:
	_bounds = bounds
	_span = Vector2(bounds.position.x, bounds.end.x)
	_room_floor = bounds.end.y - RoomMap.VIEW_BELOW


func snap_to_target() -> void:
	if is_instance_valid(target):
		_anchor_y = target.global_position.y
		if _room_floor == INF:
			_room_floor = _anchor_y
		_y = _clamp_y(_wanted_y())
	super()


func _physics_process(delta: float) -> void:
	if is_instance_valid(target):
		var feet := target.global_position.y
		var body := target as CharacterBody2D
		if body == null or body.is_on_floor() or feet > _anchor_y:
			_anchor_y = feet
		elif feet < _anchor_y - jump_slack:
			_anchor_y = feet + jump_slack
		_y = lerpf(_y, _clamp_y(_wanted_y()), 1.0 - exp(-vertical_speed * delta))
	super(delta)


## O centro da tela para o piso seguido agora: quanto mais alto acima do
## chão da sala, mais perto do meio da tela ficam os pés.
func _wanted_y() -> float:
	var height := maxf(_room_floor - _anchor_y, 0.0)
	return _anchor_y - clampf(zone_bottom - height, zone_top, zone_bottom)


func _fixed_y() -> float:
	return _y


func _clamp_y(y: float) -> float:
	if not _bounds.has_area():
		return y
	var half := get_viewport_rect().size.y * 0.5 / zoom.x
	if _bounds.size.y <= half * 2.0:
		return _bounds.end.y - half
	return clampf(y, _bounds.position.y + half, _bounds.end.y - half)
