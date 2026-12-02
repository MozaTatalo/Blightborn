extends HeroState
## Habilidade em execução: toca as batidas da [SkillData] em fila.
##
## Cada batida é um golpe completo (antecipação, ativo, recuperação) e solta
## seus acertos no começo da fase ativa. Não dá para cancelar: a mana já foi
## gasta e o herói está comprometido até o fim. Em troca, do degrau III em
## diante o dano não interrompe, e a suprema (IV) é invulnerável.
##
## msg: { "skill": SkillData }

enum Phase { WINDUP, ACTIVE, RECOVERY }

## Pausa dramática (s reais) na entrada da suprema.
const ULTIMATE_FREEZE := 0.32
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


func enter(msg: Dictionary = {}) -> void:
	_skill = msg["skill"]
	hero.set_facing(hero.get_attack_aim())
	hero.input_buffer.clear()
	hero.unstoppable = _skill.is_unstoppable()
	if _skill.is_invulnerable():
		hero.hurtbox.set_invulnerable(&"skill", true)
		GameFeel.hitstop(ULTIMATE_FREEZE)
		GameFeel.shake(0.5)
	Sfx.play(&"skill_ult" if _skill.tier >= 4 else &"skill_cast", -3.0, 1.3 - 0.12 * _skill.tier)
	Vfx.cast(hero.global_position, hero.hero_class.trail_color, _skill.tier)
	if _skill.dim > 0.0:
		Vfx.dim(hero, _skill.dim, _skill.total_duration())
	if _skill.zoom != 1.0:
		GameFeel.focus(_skill.zoom, _skill.total_duration())
	hero.skill_started.emit(_skill)
	_start_beat(0)


func exit() -> void:
	hero.unstoppable = false
	hero.hurtbox.set_invulnerable(&"skill", false)
	hero.hitbox.deactivate()


func physics_update(delta: float) -> void:
	_phase_time_left -= delta
	match _phase:
		Phase.WINDUP:
			hero.apply_friction(delta)
			if _phase_time_left <= 0.0:
				_start_phase(Phase.ACTIVE)
		Phase.ACTIVE:
			hero.step(delta)
			if _awaiting_land:
				# Mergulho: o golpe só acontece quando ele bate no chão.
				if hero.is_on_floor() or _phase_time_left <= -LAND_TIMEOUT:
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
	match _beat.charge:
		&"blade":
			Vfx.charge(hero.global_position, hero.hero_class.trail_color, _beat.windup)
		&"fire":
			Vfx.charge(hero.global_position, PyreFx.FLAME, _beat.windup, 70.0)
	_start_phase(Phase.WINDUP)


func _start_phase(phase: Phase) -> void:
	_phase = phase
	match phase:
		Phase.WINDUP:
			_phase_time_left = _beat.windup
		Phase.ACTIVE:
			_phase_time_left = _beat.active
			hero.velocity = hero.velocity_toward(hero.facing, _beat.lunge_speed)
			if _beat.rise != 0.0:
				hero.velocity.y = -_beat.rise
			if _beat.lunge_speed >= AFTERIMAGE_LUNGE or _beat.rise != 0.0:
				hero.afterimage_time = _beat.active + 0.06
			_awaiting_land = _beat.land_strike
			if not _awaiting_land:
				hero.release_strikes(_beat)
			# Pose segurada (sem acerto nem movimento) não faz barulho de golpe.
			if not _beat.strikes.is_empty() or _beat.rise != 0.0:
				Sfx.play(&"swing_heavy" if _beat.heavy else &"swing", -5.0)
		Phase.RECOVERY:
			_phase_time_left = _beat.recovery


func _next_beat() -> void:
	if _beat_index + 1 < _skill.beats.size():
		_start_beat(_beat_index + 1)
	else:
		transition_to(rest_state())
