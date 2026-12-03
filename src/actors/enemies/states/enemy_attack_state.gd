extends EnemyState
## Golpe em três fases, como o do herói: windup -> active -> recovery.
##
## Regras de leitura (ver docs/04_Sistemas/Game Feel e Impacto.md):
## - a antecipação é longa e visível (corpo recua e brilha de leve em vermelho);
## - a mira trava um pouco antes do golpe: esquivar para o lado funciona;
## - o golpe é um bote: ele arma de longe e avança na fase ativa, cobrindo o
##   chão entre os dois (recuar ou esquivar através dele escapa);
## - a recuperação é longa: errar o golpe abre a janela de punição.

enum Phase { WINDUP, ACTIVE, RECOVERY }

## A mira para de acompanhar o alvo este tempo (s) antes do golpe.
const AIM_LOCK_TIME := 0.2

var _phase: Phase = Phase.WINDUP
var _phase_time_left: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	enemy.add_to_group(&"enemy_attacking")
	enemy.velocity.x = 0.0
	_start_phase(Phase.WINDUP)


func exit() -> void:
	enemy.remove_from_group(&"enemy_attacking")
	enemy.hitbox.deactivate()
	enemy.hitbox.use_box(Rect2())
	enemy.windup_progress = 0.0


func physics_update(delta: float) -> void:
	_phase_time_left -= delta

	match _phase:
		Phase.WINDUP:
			enemy.windup_progress = 1.0 - clampf(_phase_time_left / enemy.attack_windup, 0.0, 1.0)
			if _phase_time_left > AIM_LOCK_TIME and enemy.has_target():
				enemy.set_facing(enemy.to_target())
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
			_phase_time_left = enemy.attack_windup
			enemy.play_animation(&"windup")
			Sfx.play(&"growl", -6.0)
		Phase.ACTIVE:
			_phase_time_left = enemy.attack_active
			enemy.windup_progress = 0.0
			enemy.velocity = enemy.velocity_toward(enemy.facing, enemy.attack_lunge)
			enemy.hitbox.knockdown = enemy.attack_knocks_down
			# O golpe pega onde a garra passa no desenho.
			enemy.hitbox.use_box(enemy.strike_box())
			enemy.hitbox.activate(enemy.attack_damage, enemy.attack_knockback)
			Vfx.dust(enemy.global_position, 3)
			enemy.play_animation(&"strike")
			Sfx.play(&"enemy_swing", -6.0)
		Phase.RECOVERY:
			_phase_time_left = enemy.attack_recovery
			enemy.hitbox.deactivate()
			enemy.play_animation(&"recover")
