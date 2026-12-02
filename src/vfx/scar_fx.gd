class_name ScarFx
extends SkillFx
## Cicatriz no ar: o risco fino que um corte rápido deixa para trás. Fica
## parado, tremendo de leve, e no fim de [member duration] estoura num clarão.
## Vários riscos com o mesmo fim estouram juntos (ver Sete Covas).

## Segundos finais em que o risco estoura.
const BURST := 0.16


func _init() -> void:
	duration = 0.6
	light_energy = 0.0


func _paint(_t: float) -> void:
	var center := Vector2(distance, SideView.CHEST.y + (noise(1) - 0.5) * 14.0)
	var dir := Vector2.from_angle(deg_to_rad(lerpf(-50.0, 50.0, noise(2))))
	var half := radius * 1.3 + 6.0
	var left := duration - _time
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
