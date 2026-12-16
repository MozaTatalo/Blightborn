class_name LassoRope
extends Node2D
## A corda do laço do Carrasco, da mão dele em diante. Na animação ele
## arremessa a forca; daqui para a frente a corda é uma linha esticada até
## quem ela pegou (ou até o fim do alcance, rente ao chão, se errou), com a
## laçada na ponta. Encurta conforme o herói é arrastado.
##
## É só desenho e não viaja pela rede: nasce quando a animação do puxão
## começa ([method Enemy.play_animation]) e morre quando ela acaba, tanto no
## jogo local quanto no boneco do cliente.

## Mão dele com o braço estendido, relativa aos pés, olhando para a direita.
const HAND := Vector2(97.0, -59.0)
## A animação leva este tempo (s) até o braço estender: antes disso a corda
## ainda é a do desenho.
const DELAY := 0.09
## Velocidade com que a ponta voa (px/s).
const FLY_SPEED := 1500.0
## Altura (acima dos pés) onde a laçada aperta o herói.
const CATCH_HEIGHT := 30.0
const LOOP_RADIUS := 6.0
const ROPE := Color(0.45, 0.32, 0.22)
const ROPE_DARK := Color(0.27, 0.18, 0.13)
const OUTLINE := Color(0.09, 0.07, 0.07)

var reach: float = 300.0

var _enemy: Enemy
var _age: float = 0.0
var _length: float = 0.0
var _caught: Node2D
## Já pegou alguém e soltou: a corda fica frouxa na mão.
var _slack: bool = false


static func attach(to: Enemy) -> LassoRope:
	var rope := LassoRope.new()
	rope._enemy = to
	for move: EnemyMove in to.moves:
		if move.special == &"lasso" or move.special == &"hang":
			rope.reach = move.max_range
	rope.z_index = 2
	to.add_child(rope)
	return rope


func _process(delta: float) -> void:
	if not is_instance_valid(_enemy) or not _enemy.is_pulling():
		queue_free()
		return
	_age += delta
	if _age >= DELAY:
		_length = minf(_length + FLY_SPEED * delta, reach)
	if _caught != null and (not is_instance_valid(_caught) or not _held(_caught)):
		_caught = null
		_slack = true
	if _caught == null and not _slack:
		_caught = _find_caught()
	queue_redraw()


## Está sendo arrastado agora?
func _held(hero: Node2D) -> bool:
	return hero is Hero and (hero as Hero).state_machine.get_current_state_name() == &"Hurt"


func _find_caught() -> Node2D:
	var side := _side()
	for node: Node in Scope.nodes(_enemy, &"hero"):
		var hero := node as Node2D
		if hero == null or not _held(hero):
			continue
		var ahead := (hero.global_position.x - _enemy.global_position.x) * side
		if ahead > 0.0 and ahead <= reach + 40.0:
			return hero
	return null


func _side() -> float:
	return -1.0 if _enemy.facing.x < 0.0 else 1.0


func _draw() -> void:
	var holding := _caught != null and is_instance_valid(_caught)
	if _age < DELAY and not holding:
		return
	var side := _side()
	var from := Vector2(HAND.x * side, HAND.y)
	var to: Vector2
	if holding:
		to = to_local(_caught.global_position + Vector2(-8.0 * side, -CATCH_HEIGHT))
	elif _slack:
		# Soltou: a corda pende frouxa da mão até o chão, em barriga.
		var end := Vector2(from.x - 26.0 * side, -3.0)
		var belly := Vector2(from.x + 2.0 * side, -6.0)
		var hang := PackedVector2Array()
		for index: int in 9:
			var t := index / 8.0
			hang.append(from.lerp(belly, t).lerp(belly.lerp(end, t), t).round())
		draw_polyline(hang, OUTLINE, 4.0)
		draw_polyline(hang, ROPE, 2.0)
		return
	else:
		# Errou: a ponta voa em frente e vai caindo até o chão no fim do alcance.
		var ratio := clampf(_length / maxf(reach, 1.0), 0.0, 1.0)
		to = Vector2(side * maxf(HAND.x + 8.0, _length), lerpf(HAND.y + 6.0, -5.0, ratio))
	var along := to - from
	var total := along.length()
	if total < 2.0:
		return
	var step := along / total
	# Corda torcida: contorno escuro por baixo e fios claros e escuros alternados.
	draw_line(from.round(), to.round(), OUTLINE, 4.0)
	var walked := 0.0
	var light := true
	while walked < total:
		var piece := minf(4.0, total - walked)
		draw_line((from + step * walked).round(), (from + step * (walked + piece)).round(), ROPE if light else ROPE_DARK, 2.0)
		walked += piece
		light = not light
	# A laçada na ponta: aperta em volta de quem pegou; solta, vai aberta.
	var size := Vector2(9.0, 5.0) if holding else Vector2(LOOP_RADIUS, LOOP_RADIUS)
	var centre := (to + (Vector2(8.0 * side, 0.0) if holding else step * (LOOP_RADIUS - 1.0))).round()
	var ring := PackedVector2Array()
	for index: int in 17:
		var angle := TAU * index / 16.0
		ring.append(centre + Vector2(cos(angle) * size.x, sin(angle) * size.y).round())
	draw_polyline(ring, OUTLINE, 4.0)
	draw_polyline(ring, ROPE, 2.0)
