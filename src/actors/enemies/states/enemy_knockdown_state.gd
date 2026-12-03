extends EnemyState
## Derrubado por um golpe forte: sai do chão, voa de costas, fica caído
## por [member Enemy.knockdown_time] e se levanta em [member Enemy.getup_time].
## Golpe que lança ([member Hitbox.launch]) joga para cima em vez de para
## trás. Continua apanhando o tempo todo: no ar, outro golpe que derruba
## lança de novo (malabarismo).
##
## Quem derruba: os golpes marcados em [member AttackData.knocks_down],
## [member AttackData.launch] e [member SkillStrike.knocks_down] (ver
## [method Enemy._on_damaged]). Chefes ([member Enemy.unflinching]) não caem.

enum Phase { AIR, DOWN, GET_UP }

## Fração do empurrão do golpe que vira velocidade para trás.
const BACK_FACTOR := 0.8
## Num lançamento ele sobe quase reto: sobra só este tanto do empurrão.
const LAUNCH_BACK_FACTOR := 0.25
## Tempo mínimo (s) no ar: o chão só conta depois de sair dele.
const MIN_AIR := 0.08

var _phase: Phase = Phase.AIR
var _time: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	var back := signf(enemy.last_hit_direction.x)
	if back != 0.0:
		# Cai de costas: de frente para quem bateu.
		enemy.set_facing(Vector2(-back, 0.0))
	var launch := enemy.last_hit_launch
	var push := enemy.last_hit_knockback * (LAUNCH_BACK_FACTOR if launch > 0.0 else BACK_FACTOR)
	enemy.velocity = Vector2(back * push, -(launch if launch > 0.0 else enemy.knockdown_pop))
	enemy.last_hit_launch = 0.0
	_phase = Phase.AIR
	_time = 0.0
	enemy.play_animation(&"knockdown_air")


func physics_update(delta: float) -> void:
	_time += delta
	match _phase:
		Phase.AIR:
			enemy.step(delta)
			if _time >= MIN_AIR and enemy.is_on_floor():
				_phase = Phase.DOWN
				_time = 0.0
				enemy.play_animation(&"knockdown")
				Vfx.dust(enemy.global_position, 5)
				Sfx.play(&"enemy_death", -12.0)
		Phase.DOWN:
			enemy.apply_friction(delta)
			if _time >= enemy.knockdown_time:
				_phase = Phase.GET_UP
				_time = 0.0
				enemy.play_animation(&"getup")
		Phase.GET_UP:
			enemy.apply_friction(delta)
			if _time >= enemy.getup_time:
				transition_to(&"Chase")
