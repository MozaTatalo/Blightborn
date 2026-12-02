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
	if hero.velocity.y < 0.0 and not hero.input.held(HeroInput.JUMP):
		hero.cut_jump()
	hero.set_facing(hero.get_move_input())
	hero.run(delta)
	if hero.grounded:
		hero.feedback.landed()
		transition_to(rest_state())
