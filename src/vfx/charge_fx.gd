class_name ChargeFx
extends SkillFx
## Carga: fagulhas são puxadas de longe para o peito do herói enquanto ele
## segura o golpe, e uma estrela de pixel art cresce no centro. Com a cor do
## fogo, a estrela é de brasa e labaredas nascem aos pés. Dura o tempo da
## antecipação.

const MOTES := 26
const FPS := 15.0
const GLINT_FRAMES := 6
const GLINT: Texture2D = preload("res://assets/vfx/glint.png")
const GLINT_FIRE: Texture2D = preload("res://assets/vfx/glint_fire.png")
const FLAME_FRAMES := 8
const FLAMES: Array[Texture2D] = [preload("res://assets/vfx/fire_small.png"), preload("res://assets/vfx/fire_mid.png")]


func _init() -> void:
	light_energy = 1.6


func _ready() -> void:
	use_smooth()
	super()
	opaque()


func _process(delta: float) -> void:
	super(delta)
	if _light:
		# Ao contrário dos outros efeitos, a luz cresce até o fim.
		_light.energy = light_energy * clampf(_time / duration, 0.0, 1.0)


func _paint(_t: float) -> void:
	if smooth:
		_paint_smooth(clampf(_time / duration, 0.0, 1.0))
		return
	# Anda em passos de quadro, como animação desenhada.
	var t := floorf(_time * FPS) / FPS / duration
	var fire := color.is_equal_approx(PyreFx.FLAME)
	var center := SideView.CHEST
	var shade := color.darkened(0.5)
	if fire:
		_flames(t)
	for index: int in MOTES:
		# Cada fagulha parte num momento diferente e faz a viagem inteira.
		var start := noise(index) * 0.7
		var local := (t - start) / 0.3
		if local <= 0.0 or local >= 1.0:
			continue
		var from := Vector2.from_angle(noise(index + 50) * TAU) * (radius + 30.0 * noise(index + 90))
		from.y *= 0.7
		var at := (center + from * (1.0 - local * local)).round()
		var tail := (center + from * (1.0 - pow(maxf(local - 0.15, 0.0), 2.0))).round()
		var big := noise(index + 70) > 0.6
		draw_rect(Rect2(tail, Vector2(1, 1)), shade)
		draw_rect(Rect2(((at + tail) * 0.5).round(), Vector2(1, 1)), color)
		draw_rect(Rect2(at, Vector2(2, 2) if big else Vector2(1, 1)), Color.WHITE)
	# Estrela que cresce e pisca um quadro para trás.
	var frame := int(t * GLINT_FRAMES) - (1 if int(_time * FPS) % 3 == 0 else 0)
	sprite(GLINT_FIRE if fire else GLINT, GLINT_FRAMES, frame, center, true, false, Color.WHITE if fire else color)


## Labaredas nascendo aos pés enquanto o fogo é chamado.
func _flames(t: float) -> void:
	for index: int in 5:
		var born := 0.12 * index
		if t < born:
			continue
		var x := (index - 2) * 9.0 * (1.0 if index % 2 == 0 else -1.0) * 0.8
		var sheet := FLAMES[1 if t - born > 0.4 and index < 3 else 0]
		var frame := int(_time * 12.0 + noise(index) * FLAME_FRAMES) % FLAME_FRAMES
		sprite(sheet, FLAME_FRAMES, frame, Vector2(x, 0.0), false, noise(index + 5) > 0.5)


## Estilo liso (ver [ElementPalette]): fagulhas fofas com rastro, uma estrela
## de luz que cresce no peito e labaredas lisas aos pés, tudo em cinza que a
## rampa do elemento pinta.
func _paint_smooth(t: float) -> void:
	var center := SideView.CHEST
	for index: int in 5:
		var born := 0.12 * index
		if t < born:
			continue
		var x := (index - 2) * 9.0 * (1.0 if index % 2 == 0 else -1.0) * 0.8
		var frame := int(_time * 12.0 + noise(index) * FLAME_FRAMES) % FLAME_FRAMES
		var tall := lerpf(10.0, 30.0 if index < 3 else 20.0, clampf((t - born) / 0.5, 0.0, 1.0))
		FlameSheets.draw(self, 1 if tall > 20.0 else 0, Vector2(x, 0.0), frame, noise(index + 5) > 0.5,
				Color.WHITE, true, false, tall)
	for index: int in MOTES:
		var start := noise(index) * 0.7
		var local := (t - start) / 0.3
		if local <= 0.0 or local >= 1.0:
			continue
		var from := Vector2.from_angle(noise(index + 50) * TAU) * (radius + 30.0 * noise(index + 90))
		from.y *= 0.7
		var at := center + from * (1.0 - local * local)
		var tail := center + from * (1.0 - pow(maxf(local - 0.2, 0.0), 2.0))
		var big := noise(index + 70) > 0.6
		FlameSheets.streak(self, tail, at, 2.8 if big else 2.0, Color(0.85, 0.85, 0.85))
	var glow := ease_out(t)
	var flicker := 0.9 + 0.1 * sin(_time * 50.0)
	FlameSheets.dot(self, center, 4.0 + 10.0 * glow, Color(0.6, 0.6, 0.6, 0.7 * flicker))
	FlameSheets.dot(self, center, 2.0 + 4.0 * glow, Color(1, 1, 1, flicker))
	var arm := 6.0 + 16.0 * glow
	FlameSheets.streak(self, center - Vector2(arm, 0), center + Vector2(arm, 0), 2.2, Color(1, 1, 1, flicker))
	FlameSheets.streak(self, center - Vector2(0, arm * 0.7), center + Vector2(0, arm * 0.7), 2.0, Color(1, 1, 1, flicker))
