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

## Avanço (px/s) a partir do qual a batida atravessa inimigos, como a esquiva.
const PHASING_LUNGE := 200.0
## Camada "world".
const WORLD_ONLY_MASK := 1
## Pausa dramática (s reais) na entrada da suprema.
const ULTIMATE_FREEZE := 0.32

var _skill: SkillData
var _beat_index: int = 0
var _beat: AttackData
var _phase: Phase = Phase.WINDUP
var _phase_time_left: float = 0.0
var _normal_mask: int = 0


func enter(msg: Dictionary = {}) -> void:
	_skill = msg["skill"]
	_normal_mask = hero.collision_mask
	hero.set_facing(hero.get_attack_aim())
	hero.input_buffer.clear()
	hero.unstoppable = _skill.is_unstoppable()
	if _skill.is_invulnerable():
		hero.hurtbox.set_invulnerable(&"skill", true)
		GameFeel.hitstop(ULTIMATE_FREEZE)
		GameFeel.shake(0.5)
	Sfx.play(&"skill_ult" if _skill.tier >= 4 else &"skill_cast", -3.0, 1.3 - 0.12 * _skill.tier)
	Vfx.ring(hero.global_position, Color(hero.hero_class.trail_color, 0.9), 14.0 + 8.0 * _skill.tier)
	hero.skill_started.emit(_skill)
	_start_beat(0)


func exit() -> void:
	hero.unstoppable = false
	hero.collision_mask = _normal_mask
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
			hero.move_and_slide()
			if _phase_time_left <= 0.0:
				_start_phase(Phase.RECOVERY)
		Phase.RECOVERY:
			hero.apply_friction(delta)
			if _phase_time_left <= 0.0:
				_next_beat()


func _start_beat(index: int) -> void:
	_beat_index = index
	_beat = _skill.beats[index]
	hero.velocity = Vector2.ZERO
	hero.current_attack = _beat
	hero.play_animation(_beat.animation)
	hero.attack_started.emit(_beat)
	_start_phase(Phase.WINDUP)


func _start_phase(phase: Phase) -> void:
	_phase = phase
	match phase:
		Phase.WINDUP:
			_phase_time_left = _beat.windup
		Phase.ACTIVE:
			_phase_time_left = _beat.active
			hero.velocity = hero.velocity_toward(hero.facing, _beat.lunge_speed)
			if absf(_beat.lunge_speed) >= PHASING_LUNGE:
				hero.collision_mask = WORLD_ONLY_MASK
			hero.release_strikes(_beat)
			Sfx.play(&"swing_heavy" if _beat.heavy else &"swing", -5.0)
		Phase.RECOVERY:
			_phase_time_left = _beat.recovery
			hero.collision_mask = _normal_mask


func _next_beat() -> void:
	if _beat_index + 1 < _skill.beats.size():
		_start_beat(_beat_index + 1)
	elif hero.get_move_input().is_zero_approx():
		transition_to(&"Idle")
	else:
		transition_to(&"Move")
