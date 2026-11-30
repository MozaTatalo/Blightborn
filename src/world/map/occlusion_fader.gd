class_name OcclusionFader
extends Node
## Deixa translúcidas as peças altas que estão na frente do herói, para ele
## nunca sumir atrás de uma parede. Só mexe no alfa dos sprites registrados.

## Alfa de uma peça que está escondendo o herói.
@export_range(0.0, 1.0, 0.05) var hidden_alpha: float = 0.35
@export var fade_speed: float = 8.0
## Caixa do corpo do herói em tela, relativa aos pés.
@export var body_rect: Rect2 = Rect2(-7, -30, 14, 30)

var _sprites: Array[Sprite2D] = []
var _rects: Array[Rect2] = []
var _target: Node2D


## Registra uma peça. Peças baixas demais para esconder alguém são ignoradas.
func track(sprite: Sprite2D, min_height: float = 20.0) -> void:
	if sprite.region_rect.size.y < min_height:
		return
	_sprites.append(sprite)
	_rects.append(Rect2(sprite.position + sprite.offset, sprite.region_rect.size))


func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group(&"hero") as Node2D
		if _target == null:
			return
	var feet := _target.global_position
	var body := Rect2(feet + body_rect.position, body_rect.size)
	var weight := 1.0 - exp(-fade_speed * delta)
	for i: int in _sprites.size():
		var sprite := _sprites[i]
		# Só esconde quem está desenhado na frente (mais abaixo na tela).
		var hides := sprite.position.y > feet.y and _rects[i].intersects(body)
		var target_alpha := hidden_alpha if hides else 1.0
		if not is_equal_approx(sprite.modulate.a, target_alpha):
			sprite.modulate.a = lerpf(sprite.modulate.a, target_alpha, weight)
