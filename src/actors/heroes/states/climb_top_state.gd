class_name ClimbTopState
extends HeroState
## Chegando ao topo de uma escada de mão: quando as mãos alcançam a beira, o
## herói apoia os braços, sobe o joelho e fica de pé no andar (animação
## "climb_top"). Curto, sem controle e sem apanhar, para não ficar preso no
## meio da beira; termina de pé no topo da escada.
##
## A altura acompanha o desenho quadro a quadro (RISE), então a folha não
## precisa ser mais alta que as outras. Não depende da folha: o servidor roda
## o mesmo passo.

## Quanto os pés estão abaixo do topo em cada quadro (tools/art/import_climb_top.py).
const RISE: Array[float] = [61.0, 58.0, 47.0, 35.0, 28.0, 14.0, 0.0, 0.0]
## Quadros por segundo da animação (igual ao meta.json).
const FPS := 12.0

var _time: float = 0.0
var _top: Vector2 = Vector2.ZERO


## Altura abaixo do topo em que a subida vira a chegada (mãos na beira).
static func reach() -> float:
	return RISE[0]


func enter(msg: Dictionary = {}) -> void:
	hero.hurtbox.set_invulnerable(&"ledge", true)
	hero.input_buffer.clear()
	hero.velocity = Vector2.ZERO
	_top = msg.get("top", hero.global_position)
	# Já começou mais perto do topo: pula os quadros que ficariam abaixo.
	var below: float = hero.global_position.y - _top.y
	_time = 0.0
	for index in RISE.size():
		if RISE[index] <= below + 0.5:
			_time = index / FPS
			break
	hero.animation_start = _time
	hero.play_animation(&"climb_top")
	hero.animation_start = 0.0
	_place()


func exit() -> void:
	hero.hurtbox.set_invulnerable(&"ledge", false)


func physics_update(delta: float) -> void:
	hero.input_buffer.clear()
	hero.velocity = Vector2.ZERO
	_time += delta
	if _time >= RISE.size() / FPS:
		hero.global_position = _top
		hero.block_ladder()
		hero.grounded = true
		transition_to(&"Idle")
		return
	_place()


func _place() -> void:
	var index := mini(int(_time * FPS), RISE.size() - 1)
	hero.global_position = Vector2(_top.x, _top.y + RISE[index])
	hero.grounded = false


func save_state() -> Dictionary:
	return {"time": _time, "top": _top}


func load_state(state: Dictionary) -> void:
	_time = state["time"]
	_top = state["top"]
