extends EnemyState
## Persegue o herói. No alcance, espera um instante (tempo de reação) e ataca
## se houver vaga; sem vaga, circula o alvo em vez de ficar parado.

## Faixa do tempo de reação (s) ao chegar no alcance.
const REACTION_TIME := Vector2(0.1, 0.45)
const STRAFE_SPEED_FACTOR := 0.45

var _reaction_left: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_reaction_left = randf_range(REACTION_TIME.x, REACTION_TIME.y)
	enemy.play_animation(&"chase")


func physics_update(delta: float) -> void:
	if not enemy.has_target():
		transition_to(&"Idle")
		return

	var to_target := enemy.to_target()
	enemy.set_facing(to_target)

	var direction := enemy.direction_to_target()
	var speed := enemy.move_speed
	if to_target.length() <= enemy.attack_range:
		_reaction_left -= delta
		if _reaction_left <= 0.0 and enemy.can_start_attack():
			transition_to(&"Attack")
			return
		direction = to_target.normalized().orthogonal() * enemy.strafe_sign
		speed *= STRAFE_SPEED_FACTOR

	direction += enemy.separation() * 1.5
	var target_velocity := enemy.velocity_toward(direction, speed)
	enemy.velocity = enemy.velocity.move_toward(target_velocity, enemy.acceleration * delta)
	enemy.move_and_slide()
