extends EnemyState
## Atordoado por um golpe: interrompe o que fazia e é empurrado.


var _time_left: float = 0.0


## msg: { "time": s } para um atordoamento mais longo que o normal (a corda
## do Enforcar arrebentou).
func enter(msg: Dictionary = {}) -> void:
	_time_left = float(msg.get("time", enemy.stagger_time))
	enemy.velocity = enemy.velocity_toward(enemy.last_hit_direction, enemy.last_hit_knockback)
	enemy.play_animation(&"stagger")


func physics_update(delta: float) -> void:
	_time_left -= delta
	enemy.apply_friction(delta)
	if _time_left <= 0.0:
		transition_to(&"Chase")
