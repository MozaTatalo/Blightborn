extends HeroState
## Andando ou correndo no chão, para a esquerda ou para a direita. A corrida
## (dois toques na direção) usa a animação "run", passos mais curtos e mais poeira.

## Intervalo (s) entre passos (som e poeira).
const STEP_INTERVAL := 0.3
const SPRINT_STEP_INTERVAL := 0.19

var _step_left: float = 0.0
var _sprinting: bool = false


func enter(_msg: Dictionary = {}) -> void:
	hero.reset_combo()
	_step_left = STEP_INTERVAL * 0.5
	_sprinting = hero.is_sprinting()
	hero.play_animation(&"run" if _sprinting else &"move")


func physics_update(delta: float) -> void:
	if try_combat_actions():
		return
	if try_climb():
		return
	if not hero.grounded:
		transition_to(&"Air")
		return
	var input_dir := hero.get_move_input()
	if input_dir.is_zero_approx():
		transition_to(&"Idle")
		return
	hero.set_facing(input_dir)
	hero.run(delta)
	if hero.is_sprinting() != _sprinting:
		_sprinting = hero.is_sprinting()
		hero.play_animation(&"run" if _sprinting else &"move")
		if _sprinting:
			hero.feedback.sprint_started()

	# Com os passos marcados na animação, o som sai do quadro do pé no chão.
	if hero.animated_steps:
		return
	_step_left -= delta
	if _step_left <= 0.0:
		_step_left = SPRINT_STEP_INTERVAL if _sprinting else STEP_INTERVAL
		hero.feedback.stepped(_sprinting)


func save_state() -> Dictionary:
	return {"step_left": _step_left, "sprinting": _sprinting}


func load_state(state: Dictionary) -> void:
	_step_left = state["step_left"]
	_sprinting = state["sprinting"]
