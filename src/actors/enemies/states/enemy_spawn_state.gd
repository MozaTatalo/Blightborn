extends EnemyState
## Surgindo do chão. Invulnerável e inofensivo até terminar: dá tempo de o
## jogador ver de onde vem a ameaça.

const DURATION := 0.8

var _time_left: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_time_left = DURATION
	enemy.hurtbox.set_invulnerable(&"spawn", true)
	enemy.play_animation(&"spawn")
	EnemySounds.play(enemy, &"spawn")
	Vfx.dust(enemy.global_position, 8)


func exit() -> void:
	enemy.hurtbox.set_invulnerable(&"spawn", false)


func physics_update(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		transition_to(&"Chase")
