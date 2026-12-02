class_name PyreFx
extends SkillFx
## Pira: línguas de fogo sobem do chão em toda a área, mais altas no centro,
## tremem e apagam. Três camadas (vermelho escuro, laranja, amarelo) dão o
## fogo de pixel art sem textura.

const DEEP := Color(0.55, 0.08, 0.04)
const FLAME := Color(1.0, 0.45, 0.10)
const CORE := Color(1.0, 0.88, 0.45)
const STEP := 8.0

## Multiplica a altura das chamas (coluna de erupção, inferno).
var tall: float = 1.0
## Estoura um clarão na tela inteira no primeiro instante.
var screen_flash: bool = false


func _init() -> void:
	duration = 0.8
	light_energy = 2.4
	light_color = FLAME


func _paint(t: float) -> void:
	var count := maxi(int(radius * 2.0 / STEP), 3)
	# Sobe rápido, segura, apaga.
	var envelope := ease_out(t / 0.18) * (1.0 - pow(clampf((t - 0.45) / 0.55, 0.0, 1.0), 2.0))
	for layer: int in 3:
		var tint: Color = [DEEP, FLAME, CORE][layer]
		var scale_w: float = [1.0, 0.72, 0.38][layer]
		var scale_h: float = [1.0, 0.8, 0.5][layer]
		for index: int in count:
			var x := -radius + (index + 0.5) * STEP * (radius * 2.0 / (count * STEP))
			var centre := 1.0 - absf(x) / radius
			var flicker := 0.75 + 0.25 * sin(_time * 26.0 + noise(index) * TAU)
			var height := (22.0 + 46.0 * centre + 16.0 * noise(index + 11)) * envelope * flicker * scale_h * tall
			if height < 2.0:
				continue
			var sway := sin(_time * 14.0 + noise(index + 3) * TAU) * 3.0
			var half := (6.0 + 3.0 * noise(index + 5)) * scale_w * (1.0 + 0.25 * (tall - 1.0))
			var tip := Vector2(x + sway, -height)
			var left := Vector2(x - half * 0.7 + sway * 0.3, -height * 0.45)
			var right := Vector2(x + half * 0.7 + sway * 0.3, -height * 0.4)
			var tone := Color(tint, 0.9)
			quad(Vector2(x - half, 0), left, right, Vector2(x + half, 0), tone)
			tri(left, tip, right, tone)
	if screen_flash and t < 0.12:
		draw_rect(Rect2(-700, -500, 1400, 1000), Color(1.0, 0.9, 0.7, 0.85 * (1.0 - t / 0.12)))
	# Brasa rente ao chão.
	draw_rect(Rect2(-radius, -2.0, radius * 2.0, 2.0), Color(CORE, 0.9 * envelope))
