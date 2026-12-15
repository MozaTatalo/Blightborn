extends HeroState
## Stagger ao levar dano: perde o controle por [member Hero.hurt_stun] segundos
## e é empurrado para longe da fonte do dano.
##
## msg: { "knockback_dir": Vector2 } (em tela; pode ser zero) e, se o golpe
## tem força própria (o laço que puxa), { "speed": px/s } e { "stop_x": x
## do mundo onde o arrasto acaba } (na frente de quem puxa, não embaixo dele).

## Arrastado, pode passar do tempo do tranco até chegar: no máximo isto (s).
const DRAG_GRACE := 0.5

var _time_left: float = 0.0
## Puxado pelo laço: segue arrastado até o fim, sem frear.
var _dragged: bool = false
var _stop_x: float = INF


func enter(msg: Dictionary = {}) -> void:
	var knock_dir: Vector2 = msg.get("knockback_dir", Vector2.ZERO)
	hero.velocity = hero.velocity_toward(knock_dir, float(msg.get("speed", hero.hurt_knockback)))
	_dragged = msg.has("speed")
	_stop_x = float(msg.get("stop_x", INF))
	hero.input_buffer.clear()
	_time_left = hero.hurt_stun
	hero.play_animation(&"hurt")


func physics_update(delta: float) -> void:
	if try_skill_rescue(hero.hurt_stun - _time_left):
		return
	_time_left -= delta
	if _dragged:
		hero.step(delta)
		# Chegou aos pés de quem puxa: para ali.
		if _stop_x != INF and signf(_stop_x - hero.global_position.x) != signf(hero.velocity.x):
			if not is_zero_approx(hero.velocity.x):
				hero.global_position.x = _stop_x
			hero.velocity.x = 0.0
		# Só solta quando chega (ou, preso em alguma coisa, meio segundo depois).
		if _time_left <= 0.0 and (is_zero_approx(hero.velocity.x) or _time_left <= -DRAG_GRACE):
			hero.velocity.x = 0.0
			transition_to(rest_state())
		return
	hero.apply_friction(delta)
	if _time_left <= 0.0:
		transition_to(rest_state())


func save_state() -> Dictionary:
	return {"time_left": _time_left, "dragged": _dragged, "stop_x": _stop_x}


func load_state(state: Dictionary) -> void:
	_time_left = state["time_left"]
	_dragged = state.get("dragged", false)
	_stop_x = state.get("stop_x", INF)
