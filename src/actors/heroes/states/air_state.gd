extends HeroState
## No ar: subindo de um pulo ou caindo. Dá para andar para os lados (com
## menos controle), atacar, usar habilidade e esquivar. Soltar o botão de
## pulo cedo encurta a subida. Volta para o chão em Idle ou Move.


var _falling: bool = false
var _started: bool = false
## Subindo do quique do golpe para baixo: não é pulo, então soltar o botão de
## pulo não encurta a subida.
var _bounced: bool = false


func enter(msg: Dictionary = {}) -> void:
	_started = false
	_bounced = bool(msg.get("bounce", false))
	_pose()


func physics_update(delta: float) -> void:
	if try_skill() or try_dodge() or try_jump():
		return
	if try_heavy():
		return
	if hero.input_buffer.consume(&"attack") and not hero.combo.is_empty() and try_attack(0):
		return
	if try_climb():
		return
	if hero.velocity.y >= 0.0:
		_bounced = false
	# Segurar "Pular" ou "Subir/Pular" (↑) mantém o pulo cheio; soltar corta.
	if hero.velocity.y < 0.0 and not _bounced and not hero.input.held(HeroInput.JUMP | HeroInput.UP):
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


func save_state() -> Dictionary:
	return {"bounced": _bounced}


func load_state(state: Dictionary) -> void:
	_bounced = state.get("bounced", false)
