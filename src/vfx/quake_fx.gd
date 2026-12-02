class_name QuakeFx
extends SkillFx
## Tremor: lascas de pedra saltam do chão em fila, do ponto do impacto para
## fora, e voltam a afundar, com poeira no pé do golpe. [member both_sides]
## abre para os dois lados (pancada em volta); senão só para a frente (corte
## que racha o chão). Folhas de pixel art (tools/art/gen_fx.py).

const STEP := 10.0
const SHARD_FRAMES := 7
const DUST_FRAMES := 8
const DUST: Texture2D = preload("res://assets/vfx/dust.png")
## Lascas da menor para a maior.
const SHARDS: Array[Texture2D] = [
	preload("res://assets/vfx/shard_small.png"),
	preload("res://assets/vfx/shard_mid.png"),
	preload("res://assets/vfx/shard_large.png"),
]

var both_sides: bool = true


func _init() -> void:
	duration = 0.6
	light_energy = 0.9


func _ready() -> void:
	super()
	opaque()


func _paint(t: float) -> void:
	var count := maxi(int(radius / STEP), 2)
	for index: int in count:
		var reach := float(index + 1) / count
		# A onda corre: lasca mais longe nasce mais tarde.
		var local := (t - reach * 0.4) / 0.6
		if local <= 0.0 or local >= 1.0:
			continue
		var frame := int(local * SHARD_FRAMES)
		# Perto do golpe as lascas são grandes; na ponta, miúdas.
		var want := (1.0 - 0.7 * reach) * (1.3 if heavy else 1.0) + 0.3 * noise(index)
		var size := 2 if want > 1.05 else (1 if want > 0.6 else 0)
		var x := distance + (index + 1) * STEP
		sprite(SHARDS[size], SHARD_FRAMES, frame, Vector2(x, 0.0), false, noise(index + 9) > 0.7)
		if both_sides:
			sprite(SHARDS[size], SHARD_FRAMES, frame, Vector2(distance - (index + 1) * STEP, 0.0), false,
					noise(index + 30) < 0.7)
	# Poeira no ponto do impacto.
	var puff := int(t / 0.7 * DUST_FRAMES)
	if puff < DUST_FRAMES:
		sprite(DUST, DUST_FRAMES, puff, Vector2(distance + 6.0, 0.0))
		if both_sides:
			sprite(DUST, DUST_FRAMES, puff, Vector2(distance - 6.0, 0.0), false, true)
	# Clarão rente ao chão: dois quadros de luz dura, sem degradê.
	if t < 0.14:
		var half := radius * (0.4 if t < 0.07 else 0.8)
		var from := distance - (half if both_sides else 4.0)
		var length := half + (half if both_sides else 4.0)
		draw_rect(Rect2(roundf(from), -2.0, roundf(length), 2.0), color)
		draw_rect(Rect2(roundf(from + 3.0), -1.0, roundf(length - 6.0), 1.0), Color.WHITE)
