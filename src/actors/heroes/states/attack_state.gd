extends HeroState
## Golpe do combo básico, em três fases: windup -> active -> recovery.
##
## - Input de ataque durante o golpe fica no [InputBuffer]; no fim da
##   recuperação ele encadeia o próximo golpe do combo.
## - Esquiva só cancela a recuperação (e só se o golpe permitir): atacar é um
##   compromisso, como pede o pilar de combate técnico.
## - Habilidade também só entra na recuperação, mas cancela qualquer golpe:
##   é assim que o combo emenda numa habilidade.
## - Golpe com acertos próprios ([member AttackData.strikes], classes à
##   distância) dispara os acertos em vez de ligar o hitbox.
##
## msg: { "combo_index": int }

enum Phase { WINDUP, ACTIVE, RECOVERY }

## Quanto a investida acelera sobre a velocidade da corrida durante o corte:
## é o que faz o golpe correndo atravessar mais chão.
const DASH_BOOST := 1.5

var _attack: AttackData
var _combo_index: int = 0
var _phase: Phase = Phase.WINDUP
var _phase_time_left: float = 0.0
## O golpe começou no ar (pular e bater).
var _airborne: bool = false
## O golpe saiu no meio da corrida (investida).
var _dashing: bool = false


func enter(msg: Dictionary = {}) -> void:
	_combo_index = int(msg.get("combo_index", 0))
	_attack = hero.combo[_combo_index]

	# Mira no início de cada golpe: o lado do movimento pedido.
	hero.set_facing(hero.get_attack_aim())
	# No ar o golpe leva o embalo do pulo e usa a animação de golpe aéreo.
	_airborne = not hero.grounded
	# Correndo, o primeiro golpe vira a investida: não freia e usa "attack_run".
	_dashing = not _airborne and _combo_index == 0 and hero.is_sprinting()
	if not _airborne and not _dashing:
		hero.velocity.x = 0.0
	hero.current_attack = _attack
	var animation := _attack.animation
	if _airborne:
		animation = &"attack_air"
	elif _dashing:
		animation = &"attack_run"
	hero.play_animation(animation)
	hero.attack_started.emit(_attack)
	_start_phase(Phase.WINDUP)


func exit() -> void:
	hero.hitbox.deactivate()


func physics_update(delta: float) -> void:
	_phase_time_left -= delta

	match _phase:
		Phase.WINDUP:
			_drift(delta)
			if _phase_time_left <= 0.0:
				_start_phase(Phase.ACTIVE)
		Phase.ACTIVE:
			hero.step(delta)
			if _phase_time_left <= 0.0:
				_start_phase(Phase.RECOVERY)
		Phase.RECOVERY:
			_drift(delta)
			if try_skill():
				return
			if _attack.dodge_cancelable and try_dodge():
				return
			if _phase_time_left <= 0.0:
				_finish()


## Fora da fase ativa: no chão o herói freia; no ar segue o arco do pulo.
func _drift(delta: float) -> void:
	if _airborne and not hero.grounded:
		hero.step(delta)
	elif _dashing and _phase == Phase.WINDUP:
		hero.step(delta)  # a investida chega no golpe com o embalo da corrida
	else:
		hero.apply_friction(delta)


func _start_phase(phase: Phase) -> void:
	_phase = phase
	match phase:
		Phase.WINDUP:
			_phase_time_left = _attack.windup
		Phase.ACTIVE:
			_phase_time_left = _attack.active
			if _dashing:
				hero.velocity = hero.velocity_toward(hero.facing, hero.move_speed * hero.sprint_multiplier * DASH_BOOST)
			elif not (_airborne and not hero.grounded):
				hero.velocity = hero.velocity_toward(hero.facing, _attack.lunge_speed)
			if _attack.strikes.is_empty():
				hero.hitbox.affliction = hero.hero_class.affliction
				var bonus := &"air_mult" if _airborne else (&"dash_mult" if _dashing else &"")
				hero.hitbox.activate(hero.attack_damage(_attack, bonus), hero.attack_knockback(_attack), _attack.heavy)
			else:
				hero.release_strikes(_attack)
			hero.feedback.swung(_attack.heavy)
		Phase.RECOVERY:
			_phase_time_left = _attack.recovery
			hero.hitbox.deactivate()


func _finish() -> void:
	# A investida termina na guarda: o toque seguinte abre o combo do começo.
	var next_index := 0 if _dashing else _combo_index + 1
	if next_index < hero.combo.size() and hero.input_buffer.consume(&"attack") \
			and try_attack(next_index):
		return
	transition_to(rest_state())


func save_state() -> Dictionary:
	return {
		"combo_index": _combo_index, "phase": _phase, "time_left": _phase_time_left,
		"airborne": _airborne, "dashing": _dashing,
	}


func load_state(state: Dictionary) -> void:
	_combo_index = state["combo_index"]
	_attack = hero.combo[_combo_index]
	_phase = state["phase"]
	_phase_time_left = state["time_left"]
	_airborne = state["airborne"]
	_dashing = state["dashing"]
