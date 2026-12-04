extends HeroState
## Derrubado: o golpe tira o herói do chão, ele voa de costas e fica caído
## por [member Hero.knockdown_time] segundos. Não tem controle e não apanha
## ([Hurtbox] invulnerável do começo ao fim). Depois vai para GetUp.
##
## Quem derruba: qualquer golpe que pega o herói no ar e os golpes marcados
## com [member Hitbox.knockdown] (ver [method Hero._on_damaged]).
##
## msg: { "knockback_dir": Vector2 } (em tela; zero = fica com a velocidade
## que já tem, que é o caso de quando o servidor põe o herói aqui).

## Falso enquanto o corpo ainda está no ar.
var _landed: bool = false
var _time_left: float = 0.0
## Tempo (s) desde o golpe que derrubou.
var _elapsed: float = 0.0


func enter(msg: Dictionary = {}) -> void:
	var knock_dir: Vector2 = msg.get("knockback_dir", Vector2.ZERO)
	if not is_zero_approx(knock_dir.x):
		# Cai de costas: fica de frente para quem bateu e voa para trás.
		hero.set_facing(Vector2(-signf(knock_dir.x), 0.0))
		hero.velocity = Vector2(signf(knock_dir.x) * hero.knockdown_knockback, -hero.knockdown_pop)
	hero.hurtbox.set_invulnerable(&"down", true)
	hero.input_buffer.clear()
	_landed = false
	_elapsed = 0.0
	_time_left = hero.knockdown_time
	hero.play_animation(&"knockdown_air")


func exit() -> void:
	hero.hurtbox.set_invulnerable(&"down", false)


func physics_update(delta: float) -> void:
	if try_skill_rescue(_elapsed):
		return
	_elapsed += delta
	if not _landed:
		hero.step(delta)
		if hero.grounded:
			_landed = true
			hero.feedback.knocked_down()
			hero.play_animation(&"knockdown")
		return
	_time_left -= delta
	hero.apply_friction(delta)
	if _time_left <= 0.0:
		transition_to(&"GetUp")


func save_state() -> Dictionary:
	return {"landed": _landed, "time_left": _time_left, "elapsed": _elapsed}


func load_state(state: Dictionary) -> void:
	_landed = state["landed"]
	_time_left = state["time_left"]
	_elapsed = state.get("elapsed", 0.0)
