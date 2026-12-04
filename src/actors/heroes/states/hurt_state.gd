extends HeroState
## Stagger ao levar dano: perde o controle por [member Hero.hurt_stun] segundos
## e é empurrado para longe da fonte do dano.
##
## msg: { "knockback_dir": Vector2 } (em tela; pode ser zero)

var _time_left: float = 0.0


func enter(msg: Dictionary = {}) -> void:
	var knock_dir: Vector2 = msg.get("knockback_dir", Vector2.ZERO)
	hero.velocity = hero.velocity_toward(knock_dir, hero.hurt_knockback)
	hero.input_buffer.clear()
	_time_left = hero.hurt_stun
	hero.play_animation(&"hurt")


func physics_update(delta: float) -> void:
	if try_skill_rescue(hero.hurt_stun - _time_left):
		return
	_time_left -= delta
	hero.apply_friction(delta)
	if _time_left <= 0.0:
		transition_to(rest_state())


func save_state() -> Dictionary:
	return {"time_left": _time_left}


func load_state(state: Dictionary) -> void:
	_time_left = state["time_left"]
