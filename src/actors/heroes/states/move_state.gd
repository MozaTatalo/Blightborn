extends HeroState
## Andando no chão, para a esquerda ou para a direita.

## Intervalo (s) entre passos (som e poeira).
const STEP_INTERVAL := 0.3

var _step_left: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_step_left = STEP_INTERVAL * 0.5
	hero.play_animation(&"move")


func physics_update(delta: float) -> void:
	if try_combat_actions():
		return
	if not hero.is_on_floor():
		transition_to(&"Air")
		return
	var input_dir := hero.get_move_input()
	if input_dir.is_zero_approx():
		transition_to(&"Idle")
		return
	hero.set_facing(input_dir)
	hero.run(delta)

	_step_left -= delta
	if _step_left <= 0.0:
		_step_left = STEP_INTERVAL
		Sfx.play(&"step", -12.0)
		Vfx.dust(hero.global_position, 2)
