extends EnemyState
## Sem alvo (herói morto ou ausente): fica parado.


func enter(_msg: Dictionary = {}) -> void:
	enemy.play_animation(&"idle")


func physics_update(delta: float) -> void:
	enemy.apply_friction(delta)
	if enemy.has_target():
		transition_to(&"Chase")
