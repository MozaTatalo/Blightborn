class_name ChargeFx
extends SkillFx
## Carga: fagulhas são puxadas de longe para o peito do herói enquanto ele
## segura o golpe, e um brilho cresce no centro. Dura o tempo da antecipação.

const MOTES := 26


func _init() -> void:
	light_energy = 1.6


func _process(delta: float) -> void:
	super(delta)
	if _light:
		# Ao contrário dos outros efeitos, a luz cresce até o fim.
		_light.energy = light_energy * clampf(_time / duration, 0.0, 1.0)


func _paint(t: float) -> void:
	var center := SideView.CHEST
	for index: int in MOTES:
		# Cada fagulha parte num momento diferente e faz a viagem inteira.
		var start := noise(index) * 0.7
		var local := (t - start) / 0.3
		if local <= 0.0 or local >= 1.0:
			continue
		var from := Vector2.from_angle(noise(index + 50) * TAU) * (radius + 30.0 * noise(index + 90))
		from.y *= 0.7
		var at := center + from * (1.0 - local * local)
		var tail := center + from * (1.0 - pow(maxf(local - 0.12, 0.0), 2.0))
		draw_line(tail, at, Color(color, 0.9), 1.0)
		draw_rect(Rect2(at.round(), Vector2(1, 1)), Color(1, 1, 1, 1.0))
	# Brilho que pulsa e cresce no centro.
	var size := (3.0 + 9.0 * t) * (0.85 + 0.15 * sin(_time * 30.0))
	quad(center + Vector2(-size, 0), center + Vector2(0, -size * 1.6), center + Vector2(size, 0), center + Vector2(0, size * 1.6), Color(color, 0.5))
	quad(center + Vector2(-size * 0.4, 0), center + Vector2(0, -size), center + Vector2(size * 0.4, 0), center + Vector2(0, size), Color(1, 1, 1, 0.8))
