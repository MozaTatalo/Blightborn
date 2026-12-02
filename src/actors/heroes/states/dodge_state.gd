extends HeroState
## Esquiva: um arranco reto para o lado, com i-frames durante toda a duração.
## Lado: o do direcional; sem direcional, para onde o herói está virado.
## Funciona no chão e no ar (a gravidade só volta quando o arranco acaba).
## O herói não colide com inimigos, então atravessa um cerco.

var _time_left: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	hero.set_facing(hero.get_move_input())
	hero.velocity = Vector2(hero.facing.x * hero.dodge_speed, 0.0)
	hero.hurtbox.set_invulnerable(&"dodge", true)
	hero.perfect_dodge_awarded = false
	Sfx.play(&"dodge", -6.0)
	Vfx.dust(hero.global_position, 5)
	hero.input_buffer.clear()
	_time_left = hero.dodge_duration
	hero.play_animation(&"dodge")


func exit() -> void:
	hero.hurtbox.set_invulnerable(&"dodge", false)
	hero.start_dodge_cooldown()


func physics_update(delta: float) -> void:
	_time_left -= delta
	hero.step(delta, false)
	if _time_left <= 0.0:
		transition_to(rest_state())
