extends HeroState
## Estado terminal. Nenhuma transição sai daqui; respawn/game over é decidido
## fora do herói (escutando [signal Hero.died]).


## Falso enquanto o corpo ainda está caindo.
var _fallen := false


func enter(_msg: Dictionary = {}) -> void:
	hero.velocity.x = 0.0
	hero.hurtbox.set_deferred("monitorable", false)
	hero.current_attack = null
	hero.hitbox.deactivate()
	# Morrendo no ar, o corpo só desaba quando encosta no chão.
	_fallen = hero.is_on_floor()
	hero.play_animation(&"dead" if _fallen else &"hurt")


func physics_update(delta: float) -> void:
	hero.apply_friction(delta)  # quem morre no ar ainda cai
	if not _fallen and hero.is_on_floor():
		_fallen = true
		hero.play_animation(&"dead")
