class_name SlashFx
extends SkillFx
## Corte: uma lua crescente que rasga o ar na frente do herói e some afinando.
## [member downward] escolhe se o fio desce ou sobe; [member cleave] faz o
## corte alto, de cima para baixo, até o chão.

var downward: bool = true
var cleave: bool = false


func _init() -> void:
	duration = 0.24


func _paint(t: float) -> void:
	var center := Vector2(maxf(distance - 10.0, 0.0), SideView.CHEST.y)
	var reach := radius + 12.0
	var from := deg_to_rad(-78.0)
	var to := deg_to_rad(62.0)
	if cleave:
		center.y -= 4.0
		reach += 8.0
		from = deg_to_rad(-125.0)
		to = deg_to_rad(72.0)
	elif not downward:
		var swap := from
		from = to
		to = swap
	# A ponta corre na frente; a cauda vem atrás apagando o arco.
	var head := lerpf(from, to, ease_out(t / 0.4))
	var tail := lerpf(from, to, ease_out((t - 0.3) / 0.7))
	var fade := 1.0 - t * t
	var width := (11.0 if heavy else 8.0) * (1.0 - 0.5 * t)
	crescent(center, reach + 2.0, tail, head, width + 4.0, Color(color.darkened(0.45), 0.5 * fade))
	crescent(center, reach, tail, head, width, Color(color, 0.95 * fade))
	crescent(center, reach - 1.0, tail, head, width * 0.45, Color(1, 1, 1, fade))
	# Fagulhas presas ao fio.
	for index: int in 5:
		var angle := lerpf(tail, head, noise(index))
		var at := center + Vector2.from_angle(angle) * (reach + 2.0 + 10.0 * t * noise(index + 20))
		draw_rect(Rect2(at.round(), Vector2(1, 1)), Color(1, 1, 1, fade))
