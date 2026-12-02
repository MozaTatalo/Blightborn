class_name MoonFx
extends SkillFx
## Giro: a lâmina dá a volta no herói. Visto de lado é um anel achatado na
## altura do peito, com a metade de trás mais escura, e a poeira do chão
## empurrada para os dois lados. Folhas de pixel art (tools/art/gen_fx.py)
## em três raios; a mais próxima do golpe é a usada.

const FRAMES := 8
const DUST: Texture2D = preload("res://assets/vfx/dust.png")
## raio (px) -> [folha da lâmina, folha em chamas].
const RINGS := {
	36: [preload("res://assets/vfx/ring_36.png"), preload("res://assets/vfx/ring_fire_36.png")],
	52: [preload("res://assets/vfx/ring_52.png"), preload("res://assets/vfx/ring_fire_52.png")],
	70: [preload("res://assets/vfx/ring_70.png"), preload("res://assets/vfx/ring_fire_70.png")],
}

## Giro em chamas: usa a folha de fogo, sem tingir.
var fire: bool = false


func _init() -> void:
	duration = 0.42


func _ready() -> void:
	super()
	opaque()


func _paint(t: float) -> void:
	var frame := int(t * FRAMES)
	var best := 36
	for size: int in RINGS:
		if absf(size - radius) < absf(best - radius):
			best = size
	var sheet: Texture2D = RINGS[best][1 if fire else 0]
	# Poeira rasteira atrás do anel, uma nuvem para cada lado.
	var out := radius * 0.75
	sprite(DUST, FRAMES, frame, Vector2(out, 0.0))
	sprite(DUST, FRAMES, frame, Vector2(-out, 0.0), false, true)
	sprite(sheet, FRAMES, frame, SideView.CHEST + Vector2(0.0, 4.0), true, false, Color.WHITE if fire else color)
