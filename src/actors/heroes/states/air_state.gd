extends HeroState
## No ar: subindo de um pulo ou caindo. Dá para andar para os lados (com
## menos controle), atacar, usar habilidade e esquivar. Soltar o botão de
## pulo cedo encurta a subida. Volta para o chão em Idle ou Move.


var _falling: bool = false
var _started: bool = false
## Subindo do quique do golpe para baixo: não é pulo, então soltar o botão de
## pulo não encurta a subida.
var _bounced: bool = false
## Mergulho de habilidade em curso (ver [method _skill_dive]) e há quanto tempo.
var _diving: bool = false
var _dive_time: float = 0.0

## Pose do mergulho de habilidade e tempo máximo (s) que ele espera o chão.
const DIVE_POSE := &"attack_down_air"
const DIVE_TIMEOUT := 1.0


func enter(msg: Dictionary = {}) -> void:
	_started = false
	_diving = false
	_bounced = bool(msg.get("bounce", false))
	_pose()


func exit() -> void:
	hero.skill_dive = -1


func physics_update(delta: float) -> void:
	if hero.skill_dive >= 0:
		_skill_dive(delta)
		return
	if try_skill() or try_dodge() or try_late_chain() or try_jump():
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


## Mergulho da habilidade pedida no combo aéreo: desce reto e rápido, com a
## lâmina apontada para o chão, e solta a habilidade ao pousar.
func _skill_dive(delta: float) -> void:
	if not _diving:
		_diving = true
		_dive_time = 0.0
		hero.play_animation(DIVE_POSE)
	_dive_time += delta
	hero.velocity = Vector2(0.0, Hero.SKILL_DIVE_SPEED)
	hero.afterimage_time = 0.08
	hero.step(delta, false)
	if not hero.grounded and _dive_time < DIVE_TIMEOUT:
		return
	var index := hero.skill_dive
	hero.skill_dive = -1
	_diving = false
	if not hero.grounded:
		_started = false
		return
	hero.velocity = Vector2.ZERO
	hero.feedback.landed()
	hero.input_buffer.press(Hero.SKILL_ACTIONS[index])
	if not try_skill():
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
	return {"bounced": _bounced, "diving": _diving, "dive_time": _dive_time}


func load_state(state: Dictionary) -> void:
	_bounced = state.get("bounced", false)
	_diving = state.get("diving", false)
	_dive_time = state.get("dive_time", 0.0)
