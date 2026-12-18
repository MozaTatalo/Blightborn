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
## Fração da velocidade que sobra depois de quicar na parede.
const BOUNCE_FACTOR := 0.5
## Malabarismo (golpe com [member Hitbox.juggle] no ar): gravidade enquanto
## ele está sendo segurado no alto, e quanto ele acompanha o lado de quem bate.
## Ver docs/04_Sistemas/Combate Aereo.md. Números provisórios.
const JUGGLE_GRAVITY := 0.55
const JUGGLE_FOLLOW := 0.9
const JUGGLE_PUSH := 4.0
## A cada golpe do malabarismo ele se ajeita até este tanto (px) para a altura
## de quem bate: os dois ficam lado a lado e o golpe seguinte não passa por
## cima nem por baixo, seja qual for o ritmo de quem aperta.
const JUGGLE_ALIGN := 8.0

var _phase: Phase = Phase.AIR
var _time: float = 0.0
## Bate na parede e volta (uma vez), com esta velocidade de lado.
var _bounce: bool = false
var _fly_speed: float = 0.0
## Quica no chão ao cair (px/s para cima), uma vez; 0 = fica caído.
var _floor_bounce: float = 0.0


## msg (tudo opcional; vem de um [Displacement], ver [method Enemy._displace]):
## { "fling": Vector2 } velocidade pronta em vez do tombo comum;
## { "bounce": bool } quica na parede; { "drop": true } só despenca de onde está.
func enter(msg: Dictionary = {}) -> void:
	var back := signf(enemy.last_hit_direction.x)
	if back != 0.0:
		# Cai de costas: de frente para quem bateu.
		enemy.set_facing(Vector2(-back, 0.0))
	if msg.has("fling"):
		enemy.velocity = msg["fling"]
	elif msg.get("drop", false):
		# Despenca: nada de subir o resto do último lançamento.
		enemy.velocity = Vector2(0.0, maxf(enemy.velocity.y, 0.0))
	else:
		var launch := enemy.last_hit_launch
		var push := enemy.last_hit_knockback * (LAUNCH_BACK_FACTOR if launch > 0.0 else BACK_FACTOR)
		enemy.velocity = Vector2(back * push, -(launch if launch > 0.0 else enemy.knockdown_pop))
	enemy.last_hit_launch = 0.0
	_bounce = msg.get("bounce", false)
	_floor_bounce = float(msg.get("floor_bounce", 0.0))
	enemy.gravity_scale = 1.0
	_fly_speed = enemy.velocity.x
	_phase = Phase.AIR
	_time = 0.0
	enemy.play_animation(&"knockdown_air")


func physics_update(delta: float) -> void:
	_time += delta
	match _phase:
		Phase.AIR:
			enemy.step(delta)
			if _bounce and enemy.is_on_wall() and absf(_fly_speed) > 1.0:
				# Bateu na parede: volta com metade da força.
				_bounce = false
				enemy.velocity = Vector2(-_fly_speed * BOUNCE_FACTOR, minf(enemy.velocity.y, -enemy.knockdown_pop * 0.6))
				Vfx.dust(enemy.global_position + SideView.CHEST, 5)
				Sfx.play(&"knockdown", -8.0)
			if _time >= MIN_AIR and enemy.is_on_floor() and _floor_bounce > 0.0 and not enemy.floor_bounced and not enemy.air_spent:
				# Martelo: bate no chão e quica de volta, uma vez; a conta do
				# ar continua (o quique não é cair de vez).
				enemy.floor_bounced = true
				enemy.velocity = Vector2(enemy.velocity.x * 0.4, -_floor_bounce)
				enemy.gravity_scale = JUGGLE_GRAVITY
				_floor_bounce = 0.0
				_time = 0.0
				enemy.play_animation(&"knockdown_air")
				Vfx.dust(enemy.global_position, 8)
				GameFeel.shake(0.35)
				EnemySounds.play(enemy, &"knockdown")
			elif _time >= MIN_AIR and enemy.is_on_floor():
				# Caiu: a conta de golpes no ar zera (ver Enemy.air_limit).
				enemy.air_load = 0.0
				enemy.floor_bounced = false
				enemy.gravity_scale = 1.0
				_phase = Phase.DOWN
				_time = 0.0
				enemy.play_animation(&"knockdown")
				Vfx.dust(enemy.global_position, 5)
				EnemySounds.play(enemy, &"knockdown")
		Phase.DOWN:
			enemy.apply_friction(delta)
			if _time >= enemy.knockdown_time:
				_phase = Phase.GET_UP
				_time = 0.0
				enemy.play_animation(&"getup")
				if enemy.air_spent:
					# Estourou o limite no ar: levanta sem apanhar.
					enemy.hurtbox.set_invulnerable(&"air_limit", true)
		Phase.GET_UP:
			enemy.apply_friction(delta)
			if _time >= maxf(enemy.getup_time, Enemy.AIR_LIMIT_GETUP_GUARD if enemy.air_spent else 0.0):
				enemy.air_spent = false
				enemy.otg_spent = false
				transition_to(&"Chase")


func exit() -> void:
	enemy.hurtbox.set_invulnerable(&"air_limit", false)
	enemy.gravity_scale = 1.0


## Ainda voando (não caído no chão nem levantando).
func is_airborne() -> bool:
	return _phase == Phase.AIR


## Golpe do combo aéreo: sobe de novo a [param pop] px/s, perto de quem bate
## ([param source]), e passa a cair devagar. A animação não recomeça.
func juggle(pop: float, source: Node2D) -> void:
	if _phase != Phase.AIR:
		return
	var side := signf(enemy.last_hit_direction.x)
	var follow := 0.0
	if source is CharacterBody2D:
		follow = (source as CharacterBody2D).velocity.x * JUGGLE_FOLLOW
	enemy.velocity = Vector2(follow + side * JUGGLE_PUSH, -pop)
	enemy.gravity_scale = JUGGLE_GRAVITY
	if source != null:
		var level := clampf(source.global_position.y - enemy.global_position.y, -JUGGLE_ALIGN, JUGGLE_ALIGN)
		enemy.move_and_collide(Vector2(0.0, level))
	_fly_speed = enemy.velocity.x
