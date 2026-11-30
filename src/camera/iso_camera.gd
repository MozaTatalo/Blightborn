class_name IsoCamera
extends Camera2D
## Câmera que segue um alvo com suavização exponencial (independe de FPS) e
## treme quando [code]GameFeel[/code] pede.
## Fica separada do herói para o co-op poder seguir vários alvos no futuro.
##
## Tremor por "trauma": cada impacto soma trauma (0 a 1), que decai com o
## tempo; o deslocamento usa trauma², então golpes fracos mal mexem e golpes
## fortes sacodem de verdade.

@export var target: Node2D
## Quanto maior, mais rápido alcança o alvo.
@export var follow_speed: float = 10.0

@export_group("Tremor")
## Deslocamento máximo (px) com trauma 1.
@export var shake_max_offset: float = 7.0
## Trauma perdido por segundo.
@export var shake_decay: float = 2.2

var _trauma: float = 0.0
var _last_msec: int = 0


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	GameFeel.shake_requested.connect(add_trauma)
	_last_msec = Time.get_ticks_msec()
	if target:
		global_position = target.global_position


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	var weight := 1.0 - exp(-follow_speed * delta)
	global_position = global_position.lerp(target.global_position, weight)


func _process(_delta: float) -> void:
	# Tempo real: o tremor continua durante o hitstop.
	var now := Time.get_ticks_msec()
	var real_delta := float(now - _last_msec) / 1000.0
	_last_msec = now
	_trauma = maxf(_trauma - shake_decay * real_delta, 0.0)
	var strength := _trauma * _trauma * shake_max_offset
	offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).round() * strength \
		if strength > 0.0 else Vector2.ZERO


func add_trauma(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)
