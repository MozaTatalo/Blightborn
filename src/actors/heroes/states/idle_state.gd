extends HeroState
## Parado. Sai para Move, Attack ou Dodge.


func enter(_msg: Dictionary = {}) -> void:
	hero.play_animation(&"idle")


func physics_update(delta: float) -> void:
	if try_combat_actions():
		return
	if not hero.get_move_input().is_zero_approx():
		transition_to(&"Move")
		return
	hero.apply_friction(delta)
