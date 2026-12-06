extends HeroState
## Parado no chão. Sai para Move, Air, Attack, Skill, Dodge ou Emote.


func enter(_msg: Dictionary = {}) -> void:
	hero.play_animation(&"idle")


func physics_update(delta: float) -> void:
	if try_combat_actions() or try_emote():
		return
	if try_climb():
		return
	if not hero.grounded:
		transition_to(&"Air")
		return
	if not hero.get_move_input().is_zero_approx():
		transition_to(&"Move")
		return
	hero.apply_friction(delta)
