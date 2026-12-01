extends HeroState
## Estado terminal. Nenhuma transição sai daqui; respawn/game over é decidido
## fora do herói (escutando [signal Hero.died]).


func enter(_msg: Dictionary = {}) -> void:
	hero.velocity.x = 0.0
	hero.hurtbox.set_deferred("monitorable", false)
	hero.current_attack = null
	hero.hitbox.deactivate()
	hero.play_animation(&"dead")


func physics_update(delta: float) -> void:
	hero.apply_friction(delta)  # quem morre no ar ainda cai
