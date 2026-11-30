extends HeroState
## Andando. A velocidade é calculada no chão e projetada em iso 2:1.


func enter(_msg: Dictionary = {}) -> void:
	hero.play_animation(&"move")


func physics_update(delta: float) -> void:
	if try_combat_actions():
		return
	var input_dir := hero.get_move_input()
	if input_dir.is_zero_approx():
		transition_to(&"Idle")
		return

	var previous_dir8 := IsoMath.direction_8(hero.facing)
	hero.set_facing(input_dir)
	if IsoMath.direction_8(hero.facing) != previous_dir8:
		hero.play_animation(&"move")  # Troca a direção do sprite.

	var target := hero.velocity_toward(input_dir, hero.move_speed)
	hero.velocity = hero.velocity.move_toward(target, hero.acceleration * delta)
	hero.move_and_slide()
