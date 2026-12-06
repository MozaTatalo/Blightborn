extends HeroState
## No ar: subindo de um pulo ou caindo. Dá para andar para os lados (com
## menos controle), atacar, usar habilidade e esquivar. Soltar o botão de
## pulo cedo encurta a subida. Volta para o chão em Idle ou Move.


var _falling: bool = false
var _started: bool = false


func enter(_msg: Dictionary = {}) -> void:
	_started = false
	_pose()


func physics_update(delta: float) -> void:
	if try_skill() or try_dodge() or try_jump():
		return
	if hero.input_buffer.consume(&"attack") and not hero.combo.is_empty() and try_attack(0):
		return
	if try_climb():
		return
	if hero.velocity.y < 0.0 and not hero.input.held(HeroInput.JUMP):
		hero.cut_jump()
	hero.set_facing(hero.get_move_input())
	hero.run(delta)
	_pose()
	if hero.grounded:
		hero.feedback.landed()
		transition_to(rest_state())


## Subindo usa a animação de pulo; descendo (ou ao sair andando de uma
## plataforma), a de queda.
func _pose() -> void:
	var falling := hero.velocity.y > 0.0
	if _started and falling == _falling:
		return
	_started = true
	_falling = falling
	hero.play_animation(&"fall" if falling else &"jump")
