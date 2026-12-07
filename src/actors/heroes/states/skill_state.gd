extends HeroState
## Habilidade em execução: toca as batidas da [SkillData] em fila.
##
## Cada batida é um golpe completo (antecipação, ativo, recuperação) e solta
## seus acertos no começo da fase ativa. Não dá para cancelar: a mana já foi
## gasta e o herói está comprometido até o fim. Em troca, ele é invulnerável
## do começo ao fim de qualquer habilidade (fonte `skill` no [Hurtbox]): nada
## o machuca, interrompe nem derruba enquanto ela dura.
##
## msg: { "skill": SkillData, "signature": bool }. Com "signature" é a
## assinatura do herói (Z segurado, [SignatureData]): mesma execução, mas sem
## invulnerabilidade e sem avisar a barra de habilidades.

enum Phase { WINDUP, ACTIVE, RECOVERY }

## Avanço (px/s) a partir do qual a batida deixa rastro de vultos.
const AFTERIMAGE_LUNGE := 150.0
## Tempo máximo (s) que um mergulho espera o chão além da fase ativa.
const LAND_TIMEOUT := 0.8

var _skill: SkillData
var _beat_index: int = 0
var _beat: AttackData
var _phase: Phase = Phase.WINDUP
var _phase_time_left: float = 0.0
## A batida atual ainda espera tocar o chão para soltar os acertos.
var _awaiting_land: bool = false
## Assinatura (Z segurado): não é habilidade, então não fica invulnerável.
var _signature: bool = false


func enter(msg: Dictionary = {}) -> void:
	_skill = msg["skill"]
	_signature = msg.get("signature", false)
	hero.set_facing(hero.get_attack_aim())
	hero.input_buffer.clear()
	hero.unstoppable = _skill.is_unstoppable()
	hero.hurtbox.set_invulnerable(&"skill", not _signature)
	hero.feedback.skill_cast(_skill)
	if not _signature:
		hero.skill_started.emit(_skill)
	else:
		hero.signature_started.emit(_skill)
	_start_beat(0)


func exit() -> void:
	hero.unstoppable = false
	hero.hurtbox.set_invulnerable(&"skill", false)
	hero.hitbox.deactivate()
	hero.lift = 0.0
	hero.lift_speed = 0.0


func physics_update(delta: float) -> void:
	_phase_time_left -= delta
	hero.step_lift(delta)
	match _phase:
		Phase.WINDUP:
			hero.apply_friction(delta)
			if _phase_time_left <= 0.0:
				_start_phase(Phase.ACTIVE)
		Phase.ACTIVE:
			hero.step(delta)
			if _awaiting_land:
				# Mergulho: o golpe só acontece quando ele bate no chão.
				var landed := hero.grounded and hero.lift <= 0.0
				if landed or _phase_time_left <= -LAND_TIMEOUT:
					hero.lift = 0.0
					hero.lift_speed = 0.0
					_awaiting_land = false
					hero.release_strikes(_beat)
					_start_phase(Phase.RECOVERY)
			elif _phase_time_left <= 0.0:
				_start_phase(Phase.RECOVERY)
		Phase.RECOVERY:
			hero.apply_friction(delta)
			if _phase_time_left <= 0.0:
				_next_beat()


func _start_beat(index: int) -> void:
	_beat_index = index
	_beat = _skill.beats[index]
	hero.velocity.x = 0.0
	hero.current_attack = _beat
	hero.play_animation(_beat.animation)
	hero.attack_started.emit(_beat)
	hero.feedback.beat_charged(_beat)
	_start_phase(Phase.WINDUP)


func _start_phase(phase: Phase) -> void:
	_phase = phase
	match phase:
		Phase.WINDUP:
			_phase_time_left = _beat.windup
		Phase.ACTIVE:
			_phase_time_left = _beat.active
			hero.velocity = hero.velocity_toward(hero.facing, _beat.lunge_speed)
			# O salto da habilidade é só de desenho ([member Hero.lift]): o
			# corpo não sai do chão, então não sobe em plataforma por cima.
			# O mergulho (rise < 0) também puxa o corpo para baixo se a
			# habilidade começou no ar.
			if _beat.rise > 0.0:
				hero.lift_speed = _beat.rise
			elif _beat.rise < 0.0:
				hero.lift_speed = _beat.rise if hero.lift > 0.0 else 0.0
				hero.velocity.y = -_beat.rise
			if _beat.lunge_speed >= AFTERIMAGE_LUNGE or _beat.rise != 0.0:
				hero.afterimage_time = _beat.active + 0.06
			_awaiting_land = _beat.land_strike
			if not _awaiting_land:
				hero.release_strikes(_beat)
			# Pose segurada (sem acerto nem movimento) não faz barulho de golpe.
			if not _beat.strikes.is_empty() or _beat.rise != 0.0:
				hero.feedback.swung(_beat.heavy)
		Phase.RECOVERY:
			_phase_time_left = _beat.recovery


func _next_beat() -> void:
	if _beat_index + 1 < _skill.beats.size():
		_start_beat(_beat_index + 1)
	else:
		transition_to(rest_state())


func save_state() -> Dictionary:
	return {
		"skill": _skill, "beat_index": _beat_index, "phase": _phase,
		"time_left": _phase_time_left, "awaiting_land": _awaiting_land, "signature": _signature,
	}


func load_state(state: Dictionary) -> void:
	_skill = state["skill"]
	_beat_index = state["beat_index"]
	_beat = _skill.beats[_beat_index]
	_phase = state["phase"]
	_phase_time_left = state["time_left"]
	_awaiting_land = state["awaiting_land"]
	_signature = state.get("signature", false)
