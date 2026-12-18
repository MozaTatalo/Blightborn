extends HeroState
## Habilidade em execução: toca as batidas da [SkillData] em fila.
##
## Cada batida é um golpe completo (antecipação, ativo, recuperação) e solta
## seus acertos no começo da fase ativa. Não dá para cancelar: a mana já foi
## gasta e o herói está comprometido até o fim. Em troca, ele é invulnerável
## do começo ao fim de qualquer habilidade (fonte `skill` no [Hurtbox]): nada
## o machuca, interrompe nem derruba enquanto ela dura.
##
## msg: { "skill": SkillData, "signature": bool, "in_combo": bool }. Com
## "signature" é a assinatura do herói (Z segurado, [SignatureData]): mesma
## execução, mas sem invulnerabilidade e sem avisar a barra de habilidades.
##
## Peças de combo (ver docs/04_Sistemas/Habilidades no Combo.md):
## - no ar ([member SkillData.airborne]) o herói paira enquanto ela dura e a
##   subida das batidas é de verdade (no chão continua só de desenho);
## - Emendar ([member SkillData.chase]): antes da primeira batida ele
##   reaparece colado no último inimigo que acertou;
## - acertou, a habilidade cancela na suprema; e Abrir e Emendar
##   ([member SkillData.hands_back]) deixam cortar a recuperação da última
##   batida com golpe, pulo ou outra habilidade.

enum Phase { WINDUP, ACTIVE, RECOVERY }

## Avanço (px/s) a partir do qual a batida deixa rastro de vultos.
const AFTERIMAGE_LUNGE := 150.0
## Tempo máximo (s) que um mergulho espera o chão além da fase ativa.
const LAND_TIMEOUT := 0.8
## Peça de combo no ar: fração da gravidade enquanto dura e o tranco para
## cima (px/s) ao começar, para ele parar de cair.
const HOVER_GRAVITY := 0.2
const HOVER_POP := 40.0
## Emendar: distância máxima (px) do alvo e a folga (px) com que ele
## reaparece ao lado dele.
const CHASE_REACH := 420.0
const CHASE_GAP := 20.0
## Abrir num inimigo pesado: velocidade (px/s) com que o herói vai até ele,
## distância (px) em que para e tempo máximo (s) do deslize.
const ZIP_SPEED := 520.0
const ZIP_STOP := 30.0
const ZIP_TIMEOUT := 0.6

var _skill: SkillData
var _beat_index: int = 0
var _beat: AttackData
var _phase: Phase = Phase.WINDUP
var _phase_time_left: float = 0.0
## A batida atual ainda espera tocar o chão para soltar os acertos.
var _awaiting_land: bool = false
## Assinatura (Z segurado): não é habilidade, então não fica invulnerável.
var _signature: bool = false
## Saiu no ar e paira até acabar.
var _air: bool = false
## Acertos do herói ([member ComboMeter.total]) quando ela começou.
var _hits_at_start: int = 0
var _zip_time: float = 0.0


func enter(msg: Dictionary = {}) -> void:
	_skill = msg["skill"]
	_signature = msg.get("signature", false)
	hero.set_facing(hero.get_attack_aim())
	hero.input_buffer.clear()
	hero.current_skill = _skill
	_hits_at_start = hero.combo_meter.total
	hero.pull_anchor = null
	_zip_time = 0.0
	if _skill.chase:
		# A forma (chão ou ar) é a de onde o alvo está, não de onde ele saiu.
		_chase()
		_skill = _skill.form(not hero.grounded)
	_air = _skill.airborne and not hero.grounded
	hero.skill_hover = _air
	if _air:
		# Para de cair e para de subir: fica onde estava, descendo devagar.
		hero.velocity.y = -HOVER_POP
		hero.gravity_scale = HOVER_GRAVITY
	hero.unstoppable = _skill.is_unstoppable()
	hero.hurtbox.set_invulnerable(&"skill", not _signature)
	hero.feedback.skill_cast(_skill)
	if not _signature:
		hero.skill_started.emit(_skill)
	else:
		hero.signature_started.emit(_skill)
	# No meio de um combo a suprema que entra nele pula a carga inicial.
	var first := _skill.combo_skip if _skill.chains and bool(msg.get("in_combo", false)) else 0
	_start_beat(clampi(first, 0, _skill.beats.size() - 1))


func exit() -> void:
	hero.current_skill = null
	hero.skill_hover = false
	hero.pull_anchor = null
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
			if _zip(delta):
				return
			hero.apply_friction(delta)
			if _try_cancel():
				return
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
			if _beat.rise > 0.0 and _air:
				hero.velocity.y = -_beat.rise
			elif _beat.rise > 0.0:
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
		_reward()
		transition_to(rest_state())


## A habilidade acertou alguém desde que começou.
func _connected() -> bool:
	return hero.combo_meter.total > _hits_at_start


## Cancelamentos da recuperação, só para peça de combo que acertou: a
## suprema que entra no combo ([member SkillData.chains]) corta qualquer
## batida; Abrir e Emendar deixam cortar a última batida com outra
## habilidade, Forte, Z ou pulo.
func _try_cancel() -> bool:
	if _signature or not _skill.is_combo_piece() or not _connected():
		return false
	if try_skill(SkillData.ULTIMATE):
		_reward()
		return true
	if not _skill.hands_back or _beat_index + 1 < _skill.beats.size():
		return false
	if try_skill() or try_heavy() or try_jump():
		return true
	if hero.input_buffer.consume(&"attack") and not hero.combo.is_empty():
		return try_attack(0)
	return false


## Emendar: os golpes de "uma vez por combo" voltam e, se há um alvo no
## combo ao alcance, o herói some e reaparece colado nele, virado para ele.
func _chase() -> void:
	hero.reset_combo()
	hero.air_jump_spent = false
	var target := hero.combo_meter.target()
	if target == null or hero.global_position.distance_to(target.global_position) > CHASE_REACH:
		return
	var side := signf(target.global_position.x - hero.global_position.x)
	if is_zero_approx(side):
		side = signf(hero.facing.x) if not is_zero_approx(hero.facing.x) else 1.0
	# Do lado de cá do alvo; se a parede não deixa, do outro lado.
	var spot := target.global_position - Vector2(side * CHASE_GAP, 0.0)
	if _walled(target.global_position, spot):
		side = -side
		spot = target.global_position - Vector2(side * CHASE_GAP, 0.0)
		if _walled(target.global_position, spot):
			return
	var from := hero.global_position
	hero.global_position = spot
	hero.velocity = Vector2.ZERO
	hero.set_facing(Vector2(side, 0.0))
	var landed := target is CharacterBody2D and (target as CharacterBody2D).is_on_floor()
	hero.grounded = landed
	if landed:
		hero.apply_floor_snap()
	hero.feedback.vanished(from, spot)


## Abrir num inimigo pesado: o puxão não move o alvo, então o herói é que
## desliza até a frente dele ([member Hero.pull_anchor]). Verdadeiro
## enquanto está indo (a recuperação espera).
func _zip(delta: float) -> bool:
	var anchor := hero.pull_anchor
	if anchor == null:
		return false
	_zip_time += delta
	var gap := anchor.global_position.x - hero.global_position.x if is_instance_valid(anchor) else 0.0
	if not is_instance_valid(anchor) or absf(gap) <= ZIP_STOP or _zip_time > ZIP_TIMEOUT:
		hero.pull_anchor = null
		hero.velocity.x = 0.0
		return false
	hero.set_facing(Vector2(signf(gap), 0.0))
	hero.velocity.x = signf(gap) * ZIP_SPEED
	hero.afterimage_time = 0.08
	hero.step(delta)
	return true


## Há parede entre [param from] e [param to] (na altura do peito)?
func _walled(from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from + SideView.CHEST, to + SideView.CHEST, 1)
	return not hero.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Fecho que acertou devolve carga para a assinatura (Aurélio: Brasa).
func _reward() -> void:
	if _skill.ember_gain > 0.0 and _connected() and hero.signature.is_active():
		hero.signature.bonus(_skill.ember_gain, hero.gains_mana)


func save_state() -> Dictionary:
	return {
		"skill": _skill, "beat_index": _beat_index, "phase": _phase,
		"time_left": _phase_time_left, "awaiting_land": _awaiting_land, "signature": _signature,
		"air": _air, "hits_at_start": _hits_at_start, "zip_time": _zip_time,
	}


func load_state(state: Dictionary) -> void:
	_skill = state["skill"]
	_beat_index = state["beat_index"]
	_beat = _skill.beats[_beat_index]
	_phase = state["phase"]
	_phase_time_left = state["time_left"]
	_awaiting_land = state["awaiting_land"]
	_signature = state.get("signature", false)
	_air = state.get("air", false)
	_hits_at_start = state.get("hits_at_start", 0)
	_zip_time = state.get("zip_time", 0.0)
