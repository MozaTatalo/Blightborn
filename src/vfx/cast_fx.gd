class_name CastFx
extends SkillFx
## Concentração: riscos de luz sobem do chão em volta do herói quando uma
## habilidade começa. Quanto maior o degrau, mais riscos e mais altos.
## Pixel duro: anda em passos de quadro e some encurtando, nunca apagando.

const FPS := 15.0

var tier: int = 1


func _init() -> void:
	duration = 0.4
	light_energy = 0.8


func _ready() -> void:
	use_smooth()
	super()
	opaque()


func _paint(_t: float) -> void:
	if smooth:
		_paint_smooth(_time / duration)
		return
	var t := floorf(_time * FPS) / FPS / duration
	var shade := color.darkened(0.45)
	for index: int in 5 + 3 * tier:
		var x := roundf((noise(index) - 0.5) * 2.0 * radius)
		var speed := 30.0 + 50.0 * noise(index + 13) + 12.0 * tier
		var bottom := roundf(-speed * t * duration / 0.36)
		var length := roundf((5.0 + 8.0 * noise(index + 29) + 2.0 * tier) * (1.0 - t))
		if length < 1.0:
			continue
		var wide := 2.0 if noise(index + 41) > 0.6 else 1.0
		draw_rect(Rect2(x - 1.0, bottom - length - 1.0, wide + 2.0, length + 2.0), shade)
		draw_rect(Rect2(x, bottom - length, wide, length), color)
		draw_rect(Rect2(x, bottom - length, wide, minf(2.0, length)), Color.WHITE)
	# Linha de luz no chão que fecha em direção aos pés.
	var half := roundf(radius * (1.0 - ease_out(t)))
	if half >= 1.0:
		draw_rect(Rect2(-half - 1.0, -2.0, half * 2.0 + 2.0, 3.0), shade)
		draw_rect(Rect2(-half, -1.0, half * 2.0, 1.0), color)


## Estilo liso (ver [ElementPalette]): os mesmos riscos, fofos e contínuos,
## em cinza (a rampa do elemento pinta: ponta branca, cauda vermelha).
func _paint_smooth(t: float) -> void:
	for index: int in 5 + 3 * tier:
		var x := (noise(index) - 0.5) * 2.0 * radius
		var speed := 30.0 + 50.0 * noise(index + 13) + 12.0 * tier
		var bottom := -speed * t * duration / 0.36
		var length := (6.0 + 9.0 * noise(index + 29) + 2.0 * tier) * (1.0 - t)
		if length < 0.5:
			continue
		var wide := 2.6 if noise(index + 41) > 0.6 else 1.8
		var top := Vector2(x, bottom - length)
		FlameSheets.streak(self, Vector2(x, bottom), top, wide * 2.0, Color(0.5, 0.5, 0.5, 0.8))
		FlameSheets.streak(self, top.lerp(Vector2(x, bottom), 0.5), top, wide, Color(1, 1, 1))
	var half := radius * (1.0 - ease_out(t))
	if half >= 0.5:
		FlameSheets.streak(self, Vector2(-half, -1.0), Vector2(half, -1.0), 5.0, Color(0.55, 0.55, 0.55, 0.8))
		FlameSheets.streak(self, Vector2(-half * 0.8, -1.0), Vector2(half * 0.8, -1.0), 2.0, Color(1, 1, 1))
