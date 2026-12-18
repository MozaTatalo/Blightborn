class_name ScarFx
extends SkillFx
## Cicatriz no ar: o risco fino que um corte rápido deixa para trás. Fica
## parado, tremendo de leve, e no fim de [member duration] estoura num clarão.
## Vários riscos com o mesmo fim estouram juntos (ver Sete Covas).

## Segundos finais em que o risco estoura.
const BURST := 0.16
const FLAME_FRAMES := 8
const FLAME_SMALL: Texture2D = preload("res://assets/vfx/fire_small.png")
const FLAME_MID: Texture2D = preload("res://assets/vfx/fire_mid.png")

## Risco em brasa: arde enquanto espera e estoura em labaredas (pixel art
## opaco, sem soma de luz).
var fire: bool = false


func _init() -> void:
	duration = 0.6
	light_energy = 0.0


func _ready() -> void:
	if fire:
		light_energy = 0.9
		light_color = PyreFx.FLAME
		use_smooth()
	super()
	if fire:
		opaque()


func _paint(_t: float) -> void:
	var center := Vector2(distance, SideView.CHEST.y + (noise(1) - 0.5) * 14.0)
	var dir := Vector2.from_angle(deg_to_rad(lerpf(-50.0, 50.0, noise(2))))
	var half := radius * 1.3 + 6.0
	var left := duration - _time
	if fire:
		_paint_fire(center, dir, half, left)
		return
	if left > BURST:
		# Risco parado: nasce esticando e fica piscando.
		var grow := ease_out(_time / 0.06)
		var flicker := 0.7 + 0.3 * sin(_time * 40.0 + noise(3) * TAU)
		draw_line(center - dir * half * grow, center + dir * half * grow, Color(color, 0.45 * flicker), 3.0)
		draw_line(center - dir * half * grow, center + dir * half * grow, Color(1, 1, 1, 0.9 * flicker), 1.0)
		return
	# Estouro: abre em losango e apaga.
	var k := 1.0 - left / BURST
	var width := 9.0 * sin(PI * minf(k * 1.4, 1.0)) * (1.0 - k * 0.5)
	var side_dir := dir.orthogonal() * width
	var reach := half * (1.0 + 0.5 * k)
	quad(center - dir * reach, center + side_dir, center + dir * reach, center - side_dir, Color(color, 1.0 - k))
	quad(center - dir * reach, center + side_dir * 0.4, center + dir * reach, center - side_dir * 0.4, Color(1, 1, 1, 1.0 - k))


## Versão em brasa: o risco é uma linha incandescente com labaredas pequenas
## presas a ela; no estouro abre em losango de fogo e as labaredas crescem.
func _paint_fire(center: Vector2, dir: Vector2, half: float, left: float) -> void:
	var flames := 2 + int(half / 24.0)
	if smooth:
		_paint_smooth(center, dir, half, left, flames)
		return
	if left > BURST:
		var grow := ease_out(_time / 0.06)
		var from := (center - dir * half * grow).round()
		var to := (center + dir * half * grow).round()
		# Labaredas atrás; o risco fica por cima, legível.
		for index: int in flames:
			var at := center + dir * half * grow * lerpf(-0.7, 0.7, (index + 0.5) / flames)
			var frame := int(_time * 12.0 + noise(index + 10) * FLAME_FRAMES) % FLAME_FRAMES
			sprite(FLAME_SMALL, FLAME_FRAMES, frame, at + Vector2(0.0, 2.0), false, noise(index + 20) > 0.5)
		draw_line(from, to, PyreFx.DEEP, 5.0)
		draw_line(from, to, PyreFx.FLAME, 3.0)
		draw_line(from, to, PyreFx.CORE, 1.0)
		return
	# Estouro: losango de fogo que fecha, e as labaredas sobem maiores.
	var k := 1.0 - left / BURST
	var width := roundf(10.0 * sin(PI * minf(k * 1.4, 1.0)) * (1.0 - k * 0.5))
	var side_dir := dir.orthogonal() * width
	var reach := half * (1.0 + 0.5 * k)
	quad(center - dir * reach, center + side_dir * 1.3, center + dir * reach, center - side_dir * 1.3, PyreFx.DEEP)
	quad(center - dir * reach, center + side_dir, center + dir * reach, center - side_dir, PyreFx.FLAME)
	quad(center - dir * reach, center + side_dir * 0.4, center + dir * reach, center - side_dir * 0.4, PyreFx.CORE)
	for index: int in flames:
		var at := center + dir * half * lerpf(-0.7, 0.7, (index + 0.5) / flames)
		var frame := int(_time * 12.0 + noise(index + 10) * FLAME_FRAMES) % FLAME_FRAMES
		sprite(FLAME_MID if k < 0.7 else FLAME_SMALL, FLAME_FRAMES, frame, at + Vector2(0.0, 4.0), false, noise(index + 20) > 0.5)


## Estilo liso (ver [ElementPalette]): risco de luz fofo em cinza (a rampa
## pinta), labaredas lisas atrás; no estouro o risco incha e as chamas sobem.
func _paint_smooth(center: Vector2, dir: Vector2, half: float, left: float, flames: int) -> void:
	var k := 0.0 if left > BURST else 1.0 - left / BURST
	var grow := ease_out(_time / 0.06) * (1.0 + 0.5 * k)
	var from := center - dir * half * grow
	var to := center + dir * half * grow
	for index: int in flames:
		var at := center + dir * half * grow * lerpf(-0.7, 0.7, (index + 0.5) / flames)
		var frame := int(_time * 12.0 + noise(index + 10) * FLAME_FRAMES) % FLAME_FRAMES
		var tall := lerpf(16.0, 34.0, sin(PI * minf(k * 1.4, 1.0))) * (1.0 - 0.6 * k * k)
		FlameSheets.draw(self, 1, at + Vector2(0.0, 3.0), frame, noise(index + 20) > 0.5, Color.WHITE, true, false, tall)
	var flicker := 0.85 + 0.15 * sin(_time * 40.0 + noise(3) * TAU)
	var fade := 1.0 - k
	var swell := 1.0 + 7.0 * sin(PI * minf(k * 1.4, 1.0))
	FlameSheets.streak(self, from, to, 6.0 * swell, Color(0.45, 0.45, 0.45, 0.35 * fade))
	FlameSheets.streak(self, from, to, 4.0 * swell, Color(0.8, 0.8, 0.8, flicker * fade))
	FlameSheets.streak(self, from, to, 1.6 * swell, Color(1, 1, 1, fade))
