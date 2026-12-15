class_name DraggedBody
extends Node2D
## O morto amortalhado que o Coveiro puxa pela corda. Filho do desenho dele:
## fica atrás, no chão, com a corda esticada até a mão; no começo do
## arremesso é içado num arco até acima da cabeça.

## Onde o corpo fica arrastado (centro da base, relativo aos pés dele,
## olhando para a direita) e a mão que segura a corda.
const TRAIL := Vector2(-96.0, 0.0)
const HAND := Vector2(-40.0, -58.0)
## Onde fica no fim do içar (de onde o [ThrownBody] sai).
const TOP := Vector2(24.0, -128.0)
const ROPE := Color(0.33, 0.25, 0.16)
const ROPE_DARK := Color(0.12, 0.09, 0.06)
const SHADE := Color(0.9, 0.9, 0.94)

var texture: Texture2D
var _side: float = 1.0
var _lift: float = 0.0


## [param lift]: 0 = arrastado no chão; 1 = acima da cabeça, pronto para voar.
func place(side: float, lift: float) -> void:
	_side = side
	_lift = lift
	queue_redraw()


func _draw() -> void:
	if texture == null:
		return
	var size := texture.get_size()
	var eased := _lift * _lift * (3.0 - 2.0 * _lift)
	# Do chão, atrás dele, por cima das costas até o alto.
	var arc := Vector2(lerpf(TRAIL.x, TOP.x, eased), lerpf(TRAIL.y, TOP.y, eased) - sin(eased * PI) * 26.0)
	var hand := HAND.lerp(TOP + Vector2(-8.0, 14.0), eased)
	var centre := arc + Vector2(0.0, -size.y * 0.5 * (1.0 - eased))
	var knot := centre + Vector2(size.x * 0.42, 0.0).rotated(-eased * 1.9)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_side, 1.0))
	draw_line(hand, knot, ROPE_DARK, 3.0)
	draw_line(hand, knot, ROPE, 1.0)
	draw_set_transform(Vector2(centre.x * _side, centre.y), -eased * 1.9 * _side, Vector2(_side, 1.0))
	draw_texture(texture, -size * 0.5, SHADE)
	draw_set_transform(Vector2.ZERO)
