extends HeroState
## Pendurado numa escada de mão ([Ladder]): sobe com "cima", desce com
## "baixo", solta com o pulo. Não bate, não esquiva e não usa habilidade;
## um golpe recebido derruba (o estado Hurt assume e a gravidade volta).
##
## Não guarda nada: a escada é achada de novo a cada passo pela posição, e
## por isso a correção da rede pode refazer os passos sem estado extra.

## A cada quantos pixels de escada toca o som de um degrau.
const RUNG_SOUND_EVERY := 14.0

var _moving: bool = false
var _rung_travel: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	hero.velocity = Vector2.ZERO
	hero.input_buffer.clear()
	_moving = false
	hero.play_animation(&"climb_idle")


func physics_update(delta: float) -> void:
	var ladder := Ladder.near(hero, hero.global_position, 4.0, 4.0)
	if ladder == null:
		_let_go(Vector2.ZERO)
		return
	if hero.input_buffer.consume(&"jump"):
		if hero.input.held(HeroInput.DOWN):
			_let_go(Vector2.ZERO)
		else:
			# Salta para o lado apertado; sem lado, um pulinho no lugar.
			_let_go(Vector2(hero.input.axis() * hero.move_speed, -hero.jump_speed * hero.ladder_jump))
			hero.set_facing(hero.get_move_input())
			hero.feedback.jumped(false)
		return
	# O resto dos pedidos não vale aqui e não fica guardado para depois.
	hero.input_buffer.clear()
	var way := (1.0 if hero.input.held(HeroInput.DOWN) else 0.0) - (1.0 if hero.input.held(HeroInput.UP) else 0.0)
	var at := hero.global_position
	var foot := ladder.foot_global()
	at.x = move_toward(at.x, foot.x, hero.climb_speed * 2.0 * delta)
	at.y += way * hero.climb_speed * delta
	hero.velocity = Vector2.ZERO
	# Subindo, com as mãos já na beira: apoia e sobe para o andar.
	if way < 0.0 and at.y <= ladder.top_y() + ClimbTopState.reach():
		hero.global_position = Vector2(foot.x, at.y)
		transition_to(&"ClimbTop", {"top": Vector2(foot.x, ladder.top_y())})
		return
	if at.y <= ladder.top_y():
		hero.global_position = Vector2(at.x, ladder.top_y())
		_stand()
		return
	if at.y >= foot.y:
		hero.global_position = Vector2(at.x, foot.y)
		_stand()
		return
	_rung_travel += absf(at.y - hero.global_position.y)
	if _rung_travel >= RUNG_SOUND_EVERY:
		_rung_travel = 0.0
		hero.feedback.climbed_rung()
	hero.global_position = at
	hero.grounded = false
	var moving := way != 0.0
	if moving != _moving:
		_moving = moving
		hero.play_animation(&"climb" if moving else &"climb_idle")


## Chegou a uma ponta: fica de pé no andar.
func _stand() -> void:
	hero.block_ladder()
	hero.grounded = true
	transition_to(&"Idle")


func _let_go(push: Vector2) -> void:
	hero.block_ladder()
	hero.velocity = push
	transition_to(&"Air")


func save_state() -> Dictionary:
	return {"moving": _moving}


func load_state(state: Dictionary) -> void:
	_moving = state["moving"]
