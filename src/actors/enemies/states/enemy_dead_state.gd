extends EnemyState
## Morte: é arremessado pelo último golpe, tomba, mancha o chão e some.

const CORPSE_TIME := 2.2

var _time_left: float = 0.0
var _stained: bool = false


func enter(_msg: Dictionary = {}) -> void:
	_time_left = CORPSE_TIME
	enemy.remove_from_group(&"enemies")
	enemy.hurtbox.set_deferred("monitorable", false)
	enemy.collision_layer = 0
	enemy.velocity = enemy.velocity_toward(enemy.last_hit_direction, enemy.last_hit_knockback * 1.4)
	enemy.play_animation(&"dead")
	EnemySounds.play(enemy, &"dead")


func physics_update(delta: float) -> void:
	_time_left -= delta
	enemy.apply_friction(delta)
	if not _stained and enemy.velocity.is_zero_approx():
		_stained = true
		Vfx.stain(enemy.global_position, randf_range(6.0, 9.0), enemy.blood_color)
	if _time_left <= 0.0:
		enemy.queue_free()
