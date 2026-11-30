class_name IsoCamera
extends Camera2D
## Câmera que segue um alvo com suavização exponencial (independe de FPS).
## Fica separada do herói para o co-op poder seguir vários alvos no futuro.

@export var target: Node2D
## Quanto maior, mais rápido alcança o alvo.
@export var follow_speed: float = 10.0


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	if target:
		global_position = target.global_position


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	var weight := 1.0 - exp(-follow_speed * delta)
	global_position = global_position.lerp(target.global_position, weight)
