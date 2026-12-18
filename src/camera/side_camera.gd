class_name SideCamera
extends Camera2D
## Câmera da visão lateral: segue o alvo só na horizontal, com suavização
## exponencial (independe de FPS), para nas pontas do palco e treme quando
## [code]GameFeel[/code] pede. A altura é fixa: o chão fica sempre no mesmo
## lugar da tela.
## Fica separada do herói para o co-op poder seguir vários alvos no futuro.
##
## Tremor por "trauma": cada impacto soma trauma (0 a 1), que decai com o
## tempo; o deslocamento usa trauma², então golpes fracos mal mexem e golpes
## fortes sacodem de verdade.

@export var target: Node2D
## Mapa que dá os limites horizontais. Sem mapa, a câmera não tem limite.
@export var map: ArenaMap
## Quanto maior, mais rápido alcança o alvo.
@export var follow_speed: float = 8.0
## Onde o chão (y = 0 do mapa) fica na tela, em px a partir
## do topo. O resto do palco se arruma em volta disso.
@export var horizon_on_screen: float = 290.0
## Quanto a câmera se adianta para o lado em que o alvo está andando (px).
@export var look_ahead: float = 26.0

@export_group("Tremor")
## Deslocamento máximo (px) com trauma 1.
@export var shake_max_offset: float = 7.0
## Trauma perdido por segundo.
@export var shake_decay: float = 2.2

## Rapidez com que o zoom chega ao valor pedido.
const ZOOM_SPEED := 7.0
## Quantas vezes mais depressa o zoom anda durante o tranco da parada.
const PUNCH_QUICK := 4.0
## Rapidez com que a câmera troca de andar.
const FLOOR_SPEED := 5.0

## Zoom de base (teste, menu do Esc): menor que 1 afasta para ver a sala
## inteira. Fica valendo de uma sala para a outra.
static var test_zoom: float = 1.0

var _trauma: float = 0.0
var _last_msec: int = 0
var _span := Vector2(-INF, INF)
## Altura (global) da linha de chão seguida agora.
var _floor_y: float = 0.0
## Zoom pedido por uma habilidade e quanto tempo ele ainda dura.
var _focus_zoom: float = 1.0
var _focus_left: float = 0.0
## Tranco de zoom da parada da suprema: curto, rápido, por cima do outro.
var _punch_zoom: float = 1.0
var _punch_left: float = 0.0


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	GameFeel.shake_requested.connect(add_trauma)
	GameFeel.focus_requested.connect(focus)
	GameFeel.punch_requested.connect(punch)
	_last_msec = Time.get_ticks_msec()
	if map:
		if not map.is_node_ready():
			await map.ready
		_span = map.camera_span()
	snap_to_target()


## Pula direto para o alvo, sem suavizar (começo de cena, teleporte).
func snap_to_target() -> void:
	if is_instance_valid(target):
		_floor_y = _wanted_floor()
		global_position = Vector2(_clamp_x(target.global_position.x), _fixed_y())


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	var lead := 0.0
	var body := target as CharacterBody2D
	if body != null and absf(body.velocity.x) > 5.0:
		lead = signf(body.velocity.x) * look_ahead
	_focus_left = maxf(_focus_left - delta, 0.0)
	var wanted := _focus_zoom * test_zoom if _focus_left > 0.0 else test_zoom
	var quick := 1.0
	if _punch_left > 0.0:
		_punch_left = maxf(_punch_left - delta, 0.0)
		wanted = maxf(wanted, _punch_zoom * test_zoom)
		quick = PUNCH_QUICK
	zoom = Vector2.ONE * lerpf(zoom.x, wanted, 1.0 - exp(-ZOOM_SPEED * quick * delta))
	if absf(zoom.x - wanted) < 0.004:
		zoom = Vector2.ONE * wanted
	var weight := 1.0 - exp(-follow_speed * delta)
	# Desceu ao porão (ou voltou): a linha do chão acompanha, sem tranco.
	_floor_y = lerpf(_floor_y, _wanted_floor(), 1.0 - exp(-FLOOR_SPEED * delta))
	var x := lerpf(global_position.x, _clamp_x(target.global_position.x + lead), weight)
	global_position = Vector2(x, _fixed_y())


func _process(_delta: float) -> void:
	# Tempo real: o tremor continua durante o hitstop.
	var now := Time.get_ticks_msec()
	var real_delta := float(now - _last_msec) / 1000.0
	_last_msec = now
	_trauma = maxf(_trauma - shake_decay * real_delta, 0.0)
	var strength := _trauma * _trauma * shake_max_offset
	offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).round() * strength \
		if strength > 0.0 else Vector2.ZERO


## Fecha em [param amount] por [param seconds]; depois volta ao normal.
func focus(amount: float, seconds: float) -> void:
	_focus_zoom = amount
	_focus_left = seconds


## Tranco: fecha depressa em [param amount] por [param seconds] e devolve
## ao zoom que a habilidade pediu (ou ao normal).
func punch(amount: float, seconds: float) -> void:
	_punch_zoom = amount
	_punch_left = seconds


func add_trauma(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


## A linha de chão que o alvo pede agora (ver [method ArenaMap.camera_floor]).
func _wanted_floor() -> float:
	if map == null:
		return 0.0
	return map.camera_floor(target.global_position) if is_instance_valid(target) else map.global_position.y


func _fixed_y() -> float:
	var base := _floor_y
	# Com zoom, o chão continua na mesma altura da tela.
	return base + (get_viewport_rect().size.y * 0.5 - horizon_on_screen) / zoom.x


func _clamp_x(x: float) -> float:
	var half := get_viewport_rect().size.x * 0.5 / zoom.x
	if _span.y - _span.x <= half * 2.0:
		return (_span.x + _span.y) * 0.5
	return clampf(x, _span.x + half, _span.y - half)
