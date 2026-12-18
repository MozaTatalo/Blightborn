extends HeroState
## Esquiva: um arranco reto para o lado, com i-frames durante toda a duração.
## Lado: o do direcional; sem direcional, para onde o herói está virado.
## Funciona no chão e no ar (a gravidade só volta quando o arranco acaba).
## O herói não colide com inimigos, então atravessa um cerco.
## Esquiva perfeita (um golpe passou pelos i-frames) abre a janela do revide:
## Z na hora corta a esquiva (ver [method HeroState.try_riposte]).

var _time_left: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	hero.set_facing(hero.get_move_input())
	hero.velocity = Vector2(hero.facing.x * hero.dodge_speed, 0.0)
	hero.hurtbox.set_invulnerable(&"dodge", true)
	hero.perfect_dodge_awarded = false
	hero.feedback.dodged()
	hero.input_buffer.clear()
	_time_left = hero.dodge_duration
	hero.play_animation(&"dodge")


func exit() -> void:
	hero.hurtbox.set_invulnerable(&"dodge", false)
	hero.start_dodge_cooldown()


func physics_update(delta: float) -> void:
	_time_left -= delta
	# Esquiva perfeita: o Z corta a esquiva e sai como revide.
	if hero.riposte_left > 0.0 and try_riposte():
		return
	hero.step(delta, false)
	if _time_left <= 0.0:
		transition_to(rest_state())


func save_state() -> Dictionary:
	return {"time_left": _time_left}


func load_state(state: Dictionary) -> void:
	_time_left = state["time_left"]
