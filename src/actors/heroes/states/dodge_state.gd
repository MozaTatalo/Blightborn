extends HeroState
## Esquiva com i-frames durante toda a duração.
## Direção: o input atual; sem input, para onde o herói está virado.

var _time_left: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	var input_dir := hero.get_move_input()
	var dir := input_dir if not input_dir.is_zero_approx() else hero.facing
	hero.set_facing(dir)
	hero.velocity = hero.velocity_toward(dir, hero.dodge_speed)
	hero.hurtbox.invulnerable = true
	hero.input_buffer.clear()
	_time_left = hero.dodge_duration
	hero.play_animation(&"dodge")


func exit() -> void:
	hero.hurtbox.invulnerable = false
	hero.start_dodge_cooldown()


func physics_update(delta: float) -> void:
	_time_left -= delta
	hero.move_and_slide()
	if _time_left <= 0.0:
		transition_to(&"Idle" if hero.get_move_input().is_zero_approx() else &"Move")
