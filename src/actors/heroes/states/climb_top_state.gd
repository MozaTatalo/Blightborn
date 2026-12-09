class_name ClimbTopState
extends HeroState
## Chegando ao topo de uma escada de mão: quando as mãos alcançam a beira, o
## herói apoia os braços, sobe o joelho e fica de pé no andar (animação
## "climb_top"). Curto, sem controle e sem apanhar, para não ficar preso no
## meio da beira; termina de pé no topo da escada.
##
## Com {"down": true} faz o contrário (entrar na escada por cima): a mesma
## animação de trás pra frente ("climb_top_down") e termina pendurado na
## escada, na altura em que a subida começaria (estado Climb).
##
## A altura acompanha o desenho quadro a quadro (RISE), então a folha não
## precisa ser mais alta que as outras. Não depende da folha: o servidor roda
## o mesmo passo.

## Quanto os pés estão abaixo do topo em cada quadro (tools/art/import_climb_top.py).
const RISE: Array[float] = [61.0, 58.0, 43.0, 37.0, 27.0, 0.0, 0.0]
## Quadros por segundo da animação (igual ao meta.json).
const FPS := 12.0

var _time: float = 0.0
var _top: Vector2 = Vector2.ZERO
var _down: bool = false


## Altura abaixo do topo em que a subida vira a chegada (mãos na beira).
static func reach() -> float:
	return RISE[0]


func enter(msg: Dictionary = {}) -> void:
	hero.hurtbox.set_invulnerable(&"ledge", true)
	hero.input_buffer.clear()
	hero.velocity = Vector2.ZERO
	_top = msg.get("top", hero.global_position)
	_down = msg.get("down", false)
	_time = 0.0
	if not _down:
		# Já começou mais perto do topo: pula os quadros que ficariam abaixo.
		var below: float = hero.global_position.y - _top.y
		for index in RISE.size():
			if RISE[index] <= below + 0.5:
				_time = index / FPS
				break
	hero.animation_start = _time
	hero.play_animation(&"climb_top_down" if _down else &"climb_top")
	hero.animation_start = 0.0
	_place()


func exit() -> void:
	hero.hurtbox.set_invulnerable(&"ledge", false)


func physics_update(delta: float) -> void:
	hero.input_buffer.clear()
	hero.velocity = Vector2.ZERO
	_time += delta
	if _time >= RISE.size() / FPS:
		if _down:
			hero.global_position = Vector2(_top.x, _top.y + reach())
			transition_to(&"Climb")
			return
		hero.global_position = _top
		hero.block_ladder()
		hero.grounded = true
		transition_to(&"Idle")
		return
	_place()


func _place() -> void:
	var index := mini(int(_time * FPS), RISE.size() - 1)
	if _down:
		index = RISE.size() - 1 - index
	hero.global_position = Vector2(_top.x, _top.y + RISE[index])
	hero.grounded = false


func save_state() -> Dictionary:
	return {"time": _time, "top": _top, "down": _down}


func load_state(state: Dictionary) -> void:
	_time = state["time"]
	_top = state["top"]
	_down = state["down"]
