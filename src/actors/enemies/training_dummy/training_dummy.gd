class_name TrainingDummy
extends StaticBody2D
## Boneco de treino: recebe golpes, pisca e mostra o dano no Output.
## Não morre (vida é restaurada a cada golpe). Serve para testar combos.

@onready var health: HealthComponent = $HealthComponent

var _flash: float = 0.0


func _ready() -> void:
	health.damaged.connect(_on_damaged)


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash = maxf(_flash - delta, 0.0)
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var body := Color(0.45, 0.32, 0.22).lerp(Color.WHITE, _flash / 0.12)
	draw_rect(Rect2(-2, -26, 4, 26), body)
	draw_rect(Rect2(-9, -20, 18, 4), body)
	draw_circle(Vector2(0, -29), 4.0, body)


func _on_damaged(amount: int, _source: Node) -> void:
	print("[TrainingDummy] -%d" % amount)
	_flash = 0.12
	health.reset()
