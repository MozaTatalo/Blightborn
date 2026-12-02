extends HeroState
## No ar: subindo de um pulo ou caindo. Dá para andar para os lados (com
## menos controle), atacar, usar habilidade e esquivar. Soltar o botão de
## pulo cedo encurta a subida. Volta para o chão em Idle ou Move.


func enter(_msg: Dictionary = {}) -> void:
	hero.play_animation(&"jump")


func physics_update(delta: float) -> void:
	if try_skill() or try_dodge() or try_jump():
		return
	if hero.input_buffer.consume(&"attack") and not hero.combo.is_empty() and try_attack(0):
		return
	if hero.velocity.y < 0.0 and not Input.is_action_pressed(&"jump"):
		hero.cut_jump()
	hero.set_facing(hero.get_move_input())
	hero.run(delta)
	if hero.is_on_floor():
		Vfx.dust(hero.global_position, 3)
		Sfx.play(&"step", -8.0)
		transition_to(rest_state())
