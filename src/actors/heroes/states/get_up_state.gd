extends HeroState
## Levantando depois de ser derrubado: [member Hero.getup_time] segundos sem
## controle e ainda sem apanhar. Ao ficar de pé ganha um resto de
## invulnerabilidade ([member Hero.getup_mercy]) para conseguir reagir.

var _time_left: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	hero.hurtbox.set_invulnerable(&"down", true)
	hero.input_buffer.clear()
	_time_left = hero.getup_time
	hero.play_animation(&"getup")
	hero.feedback.got_up()


func exit() -> void:
	hero.hurtbox.set_invulnerable(&"down", false)


func physics_update(delta: float) -> void:
	_time_left -= delta
	hero.apply_friction(delta)
	if _time_left <= 0.0:
		hero.grant_mercy(hero.getup_mercy)
		transition_to(rest_state())


func save_state() -> Dictionary:
	return {"time_left": _time_left}


func load_state(state: Dictionary) -> void:
	_time_left = state["time_left"]
