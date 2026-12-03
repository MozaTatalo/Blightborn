extends EnemyState
## Golpe em três fases, como o do herói: windup -> active -> recovery.
##
## Regras de leitura (ver docs/04_Sistemas/Game Feel e Impacto.md):
## - a antecipação é longa e visível (corpo recua e brilha de leve: vermelho
##   para golpe do corpo, verde para o cuspe);
## - a mira trava um pouco antes do golpe: esquivar para o lado funciona;
## - o bote arma de longe e avança na fase ativa, cobrindo o chão entre os
##   dois (recuar ou esquivar através dele escapa);
## - a recuperação é longa: errar o golpe abre a janela de punição.
##
## O golpe vem do repertório do inimigo ([EnemyMove]), escolhido pelo estado
## Chase. msg: { "move": EnemyMove }; sem ele, o primeiro do repertório.

enum Phase { WINDUP, ACTIVE, RECOVERY }

## A mira para de acompanhar o alvo este tempo (s) antes do golpe.
const AIM_LOCK_TIME := 0.2

var _move: EnemyMove
var _phase: Phase = Phase.WINDUP
var _phase_time_left: float = 0.0
var _windup: float = 0.5
## Onde o alvo estava quando a mira travou: o cuspe cai ali.
var _aim_point: Vector2 = Vector2.ZERO


func enter(msg: Dictionary = {}) -> void:
	_move = msg.get("move", enemy.repertoire()[0])
	enemy.add_to_group(&"enemy_spitting" if _move.spit else &"enemy_attacking")
	enemy.velocity.x = 0.0
	enemy.rest_move(_move)
	_start_phase(Phase.WINDUP)


func exit() -> void:
	enemy.remove_from_group(&"enemy_attacking")
	enemy.remove_from_group(&"enemy_spitting")
	enemy.hitbox.deactivate()
	enemy.hitbox.use_box(Rect2())
	enemy.windup_progress = 0.0


func physics_update(delta: float) -> void:
	_phase_time_left -= delta

	match _phase:
		Phase.WINDUP:
			enemy.windup_progress = 1.0 - clampf(_phase_time_left / _windup, 0.0, 1.0)
			if _phase_time_left > AIM_LOCK_TIME and enemy.has_target():
				enemy.set_facing(enemy.to_target())
				_aim_point = enemy.target_position()
			enemy.apply_friction(delta)
			if _phase_time_left <= 0.0:
				_start_phase(Phase.ACTIVE)
		Phase.ACTIVE:
			enemy.step(delta)
			if _phase_time_left <= 0.0:
				_start_phase(Phase.RECOVERY)
		Phase.RECOVERY:
			enemy.apply_friction(delta)
			if _phase_time_left <= 0.0:
				transition_to(&"Chase")


func _start_phase(phase: Phase) -> void:
	_phase = phase
	match phase:
		Phase.WINDUP:
			_windup = maxf(enemy.attack_windup * _move.windup_scale, 0.05)
			_phase_time_left = _windup
			_aim_point = enemy.target_position() if enemy.has_target() else enemy.global_position + enemy.facing * _move.engage
			enemy.play_animation(&"spit_windup" if _move.spit else &"windup")
			Sfx.play(&"growl", -6.0)
		Phase.ACTIVE:
			_phase_time_left = _move.active
			enemy.windup_progress = 0.0
			if _move.spit:
				_spit()
				return
			enemy.velocity = enemy.velocity_toward(enemy.facing, _move.lunge)
			enemy.hitbox.knockdown = enemy.attack_knocks_down
			# O golpe pega onde a garra passa no desenho.
			enemy.hitbox.use_box(enemy.strike_box())
			enemy.hitbox.activate(roundi(enemy.attack_damage * _move.damage_scale),
				enemy.attack_knockback * _move.knockback_scale)
			if _move.lunge >= 200.0:
				Vfx.dust(enemy.global_position, 3)
			enemy.play_animation(&"strike")
			Sfx.play(&"enemy_swing", -6.0)
		Phase.RECOVERY:
			_phase_time_left = enemy.attack_recovery * _move.recovery_scale
			enemy.hitbox.deactivate()
			enemy.hitbox.use_box(Rect2())
			enemy.play_animation(&"recover")


func _spit() -> void:
	# Arredondada ao passo do retrato: o cliente desenha a mesma gota.
	enemy.spit_aim = (AcidSpit.aim_at(enemy, _aim_point) / NetProtocol.SPIT_AIM_STEP).round() * NetProtocol.SPIT_AIM_STEP
	AcidSpit.spawn(enemy, enemy.spit_aim, roundi(enemy.attack_damage * _move.damage_scale),
		enemy.attack_knockback * _move.knockback_scale)
	enemy.play_animation(AcidSpit.ANIMATION)
	Sfx.play(&"enemy_swing", -10.0)
