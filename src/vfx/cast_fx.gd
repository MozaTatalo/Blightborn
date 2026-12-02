class_name CastFx
extends SkillFx
## Concentração: riscos de luz sobem do chão em volta do herói quando uma
## habilidade começa. Quanto maior o degrau, mais riscos e mais altos.

var tier: int = 1


func _init() -> void:
	duration = 0.36
	light_energy = 0.8


func _paint(t: float) -> void:
	var fade := 1.0 - t
	for index: int in 5 + 3 * tier:
		var x := (noise(index) - 0.5) * 2.0 * radius
		var speed := 30.0 + 50.0 * noise(index + 13) + 12.0 * tier
		var bottom := -speed * t
		var length := 4.0 + 8.0 * noise(index + 29) + 2.0 * tier
		draw_rect(Rect2(roundf(x), roundf(bottom - length), 1.0, roundf(length)), Color(color, 0.85 * fade))
		draw_rect(Rect2(roundf(x), roundf(bottom - length), 1.0, 1.0), Color(1, 1, 1, fade))
	# Linha de luz no chão que fecha em direção aos pés.
	var half := radius * (1.0 - ease_out(t))
	draw_rect(Rect2(-half, -1.0, half * 2.0, 1.0), Color(color, 0.8 * fade))
