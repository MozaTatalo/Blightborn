extends EnemyState
## Corpo nas mãos de um golpe: arrastado, puxado, juntado, suspenso no ar ou
## preso no chão por um [Displacement]. Não anda nem bate; continua apanhando
## (outro golpe com deslocamento troca o que está acontecendo).
##
## Ao acabar: no ar, despenca derrubado; no chão, volta a perseguir.
##
## msg: { "move": Displacement, "source": Node2D, "point": Vector2 }

## Chegou: distância (px) em que o puxão dá o alvo por entregue.
const ARRIVE := 3.0
## Ganho do arrasto: fração da distância ao lugar certo fechada por segundo.
const CARRY_GAIN := 30.0

var _move: Displacement
var _source: Node2D
var _point: Vector2
var _time_left: float = 0.0
## CARRY: posição do alvo em relação a quem arrasta, guardada no acerto.
var _offset: Vector2


func enter(msg: Dictionary = {}) -> void:
	_move = msg["move"]
	_source = msg.get("source")
	_point = msg.get("point", enemy.global_position)
	_time_left = _move.time
	enemy.hitbox.deactivate()
	enemy.windup_progress = 0.0
	if is_instance_valid(_source):
		var side := _side()
		_offset = enemy.global_position - _source.global_position
		# Sempre à frente de quem arrasta, nunca atravessado nele.
		_offset.x = side * maxf(_offset.x * side, _move.gap)
		if _move.level:
			_offset.y = 0.0
	if _move.kind == Displacement.Kind.HANG:
		enemy.velocity = Vector2.ZERO
	enemy.play_animation(&"stagger")


func physics_update(delta: float) -> void:
	_time_left -= delta
	var done := _time_left <= 0.0
	match _move.kind:
		Displacement.Kind.CARRY:
			if not is_instance_valid(_source):
				done = true
			else:
				_follow(_source.global_position + _offset, delta, _move.follow_height)
		Displacement.Kind.PULL:
			if not is_instance_valid(_source):
				done = true
			else:
				done = _follow(_source.global_position + Vector2(_side() * _move.gap, 0.0), delta, _move.follow_height) or done
		Displacement.Kind.GATHER:
			done = _follow(_point, delta, false) or done
		Displacement.Kind.HANG:
			enemy.velocity = Vector2.ZERO
			enemy.move_and_slide()
		Displacement.Kind.PIN:
			enemy.velocity.x = 0.0
			enemy.step(delta)
	if done:
		_release()


## Lado de quem bateu para o qual o alvo fica (+1 direita, -1 esquerda).
func _side() -> float:
	var facing: Variant = _source.get(&"facing")
	if facing is Vector2 and not is_zero_approx((facing as Vector2).x):
		return signf((facing as Vector2).x)
	return 1.0 if enemy.global_position.x >= _source.global_position.x else -1.0


## Leva o corpo para [param target] sem passar de [member Displacement.force].
## Devolve [code]true[/code] quando chegou.
func _follow(target: Vector2, delta: float, height: bool) -> bool:
	var gap := target - enemy.global_position
	enemy.velocity.x = clampf(gap.x * CARRY_GAIN, -_move.force, _move.force)
	if height:
		enemy.velocity.y = clampf(gap.y * CARRY_GAIN, -_move.force, _move.force)
		enemy.move_and_slide()
	else:
		enemy.step(delta)
	return absf(gap.x) <= ARRIVE and (not height or absf(gap.y) <= ARRIVE * 2.0)


func _release() -> void:
	enemy.velocity.x = 0.0
	if not enemy.is_on_floor() and enemy.state_machine.has_state(&"Knockdown"):
		# Solto no ar: cai de costas, sem empurrão novo.
		transition_to(&"Knockdown", {"drop": true})
	elif _move.stun > 0.0 and enemy.state_machine.has_state(&"Stagger"):
		# Entregue e tonto: fica em pé, parado, apanhável.
		enemy.last_hit_knockback = 0.0
		transition_to(&"Stagger", {"time": _move.stun})
	else:
		transition_to(&"Chase")
