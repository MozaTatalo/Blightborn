class_name MoonFx
extends SkillFx
## Giro: a lâmina dá a volta no herói. Visto de lado é um anel achatado na
## altura do peito, com a metade de trás mais apagada, e a poeira do chão
## sendo empurrada para os dois lados.

const SQUASH := 0.34


func _init() -> void:
	duration = 0.32


func _paint(t: float) -> void:
	var center := SideView.CHEST + Vector2(0.0, 4.0)
	var fade := 1.0 - t * t
	var width := (10.0 if heavy else 7.0) * (1.0 - 0.4 * t)
	# Começa atrás, passa pela frente e fecha a volta.
	var start := PI
	var head := start + TAU * 1.08 * ease_out(t / 0.5)
	var tail := start + TAU * 1.08 * ease_out((t - 0.25) / 0.75)
	_half(center, tail, head, width, fade, true)
	_half(center, tail, head, width, fade, false)
	# Poeira rasteira empurrada para fora.
	var push := radius * ease_out(t / 0.7)
	for index: int in 10:
		var dir := -1.0 if index % 2 == 0 else 1.0
		var at := Vector2(dir * (push * (0.5 + 0.5 * noise(index))), -1.0 - 6.0 * t * noise(index + 40))
		draw_rect(Rect2(at.round(), Vector2(2, 1)), Color(color.lerp(Color(0.6, 0.55, 0.5), 0.6), 0.7 * fade))


## Desenha só o trecho do arco que está atrás ([param back]) ou na frente.
func _half(center: Vector2, tail: float, head: float, width: float, fade: float, back: bool) -> void:
	var steps := 24
	for index: int in steps:
		var a0 := lerpf(tail, head, float(index) / steps)
		var a1 := lerpf(tail, head, float(index + 1) / steps)
		if (sin((a0 + a1) * 0.5) < 0.0) != back:
			continue
		var strength := (0.35 if back else 1.0) * fade
		# O fio é mais grosso perto da ponta que corre.
		var thick := width * (0.35 + 0.65 * float(index + 1) / steps)
		_segment(center, radius + 2.0, a0, a1, thick + 3.0, Color(color.darkened(0.45), 0.45 * strength))
		_segment(center, radius, a0, a1, thick, Color(color, 0.95 * strength))
		_segment(center, radius - 1.0, a0, a1, thick * 0.4, Color(1, 1, 1, strength))


func _segment(center: Vector2, arc_radius: float, a0: float, a1: float, thick: float, tint: Color) -> void:
	var d0 := Vector2(cos(a0), sin(a0) * SQUASH)
	var d1 := Vector2(cos(a1), sin(a1) * SQUASH)
	var inner := maxf(arc_radius - thick, 1.0)
	quad(center + d0 * arc_radius, center + d1 * arc_radius, center + d1 * inner, center + d0 * inner, tint)
