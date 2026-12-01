extends HeroState
## Parado no chão. Sai para Move, Air, Attack, Skill ou Dodge.


func enter(_msg: Dictionary = {}) -> void:
	hero.play_animation(&"idle")


func physics_update(delta: float) -> void:
	if try_combat_actions():
		return
	if not hero.is_on_floor():
		transition_to(&"Air")
		return
	if not hero.get_move_input().is_zero_approx():
		transition_to(&"Move")
		return
	hero.apply_friction(delta)
