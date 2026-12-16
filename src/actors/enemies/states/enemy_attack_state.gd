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

enum Phase { WINDUP, ACTIVE, GAP, RECOVERY, HOLD }

## A mira para de acompanhar o alvo este tempo (s) antes do golpe.
const AIM_LOCK_TIME := 0.2
## Afundar (&"burrow"): fração da antecipação gasta descendo; depois disso o
## monte de terra corre atrás do alvo a esta velocidade (px/s).
const BURROW_SINK := 0.36
const BURROW_SPEED := 380.0

var _move: EnemyMove
var _phase: Phase = Phase.WINDUP
var _phase_time_left: float = 0.0
## Altura da área rente ao chão de [member EnemyMove.ground_reach].
const GROUND_WAVE_HEIGHT := 32.0
## Laço (&"lasso"): faixa em que a corda passa, medida dos pés para cima.
const LASSO_TOP := -96.0
const LASSO_HEIGHT := 84.0

## Enforcar (&"hang"): o tempo até o arrastado chegar, a subida do braço e
## o teto do tempo segurando (o enforcado tem o próprio relógio,
## [constant HangedState.HOLD_MAX]; este é só a garantia).
const REEL_MAX := 0.9
const HOIST_TIME := 0.45
const HOLD_CAP := HangedState.HOLD_MAX + 0.6
## Dano que, levado segurando alguém, o faz largar a corda.
const HOLD_BREAK := 80
## Atordoado (s) quando a corda arrebenta ou ele larga: a janela do grupo.
const CUT_STAGGER := 1.5
## Recuperação (s) depois do tranco.
const YANK_RECOVERY := 0.55

var _windup: float = 0.5
## Enforcar: já ergueu o herói; tempo na fase HOLD; dano levado nela.
var _hoisted: bool = false
var _hold_time: float = 0.0
var _hold_taken: int = 0
## Onde o alvo estava quando a mira travou: o cuspe cai ali.
var _aim_point: Vector2 = Vector2.ZERO
## Golpes (ou gotas) da sequência que já saíram.
var _done: int = 0
## Dano levado durante a antecipação (golpe que se interrompe).
var _taken: int = 0
## Afundado (&"burrow"): some até surgir embaixo do alvo.
var _hidden: bool = false
## Aríete: tempo correndo na fase ativa.
var _charged: float = 0.0


func enter(msg: Dictionary = {}) -> void:
	_move = msg.get("move", enemy.repertoire()[0])
	Scope.join(enemy, &"enemy_spitting" if _move.spit else &"enemy_attacking")
	enemy.velocity.x = 0.0
	enemy.rest_move(_move)
	_done = 0
	_taken = 0
	_charged = 0.0
	_hoisted = false
	_hold_time = 0.0
	_hold_taken = 0
	if (_move.interrupt_damage > 0 or _move.special == &"hang") and not enemy.health.damaged.is_connected(_on_damaged):
		enemy.health.damaged.connect(_on_damaged)
	# A virada de fase: um instante só dele, sem apanhar.
	if _move.special == &"rage":
		enemy.hurtbox.set_invulnerable(&"rage", true)
	_start_phase(Phase.WINDUP)


func exit() -> void:
	if enemy.health.damaged.is_connected(_on_damaged):
		enemy.health.damaged.disconnect(_on_damaged)
	_set_hidden(false)
	enemy.hurtbox.set_invulnerable(&"rage", false)
	# Saiu do golpe segurando alguém (apanhou pesado, morreu...): larga a corda.
	enemy.noose_throw = false
	_drop_victim()
	Scope.leave(enemy, &"enemy_attacking")
	Scope.leave(enemy, &"enemy_spitting")
	enemy.hitbox.deactivate()
	enemy.hitbox.use_box(Rect2())
	enemy.windup_progress = 0.0


func physics_update(delta: float) -> void:
	_phase_time_left -= delta

	match _phase:
		Phase.WINDUP:
			enemy.windup_progress = 1.0 - clampf(_phase_time_left / _windup, 0.0, 1.0)
			if _move.special == &"bury_ward":
				var pyre := enemy.ward()
				if pyre != null:
					enemy.set_facing(pyre.global_position - enemy.global_position)
			elif _move.special == &"burrow":
				# Afunda; embaixo da terra, o monte corre atrás do alvo (é o aviso).
				if enemy.windup_progress >= BURROW_SINK:
					_set_hidden(true)
					if enemy.has_target() and _phase_time_left > AIM_LOCK_TIME:
						var gap := enemy.target_position().x - enemy.global_position.x
						enemy.global_position.x += signf(gap) * minf(absf(gap), BURROW_SPEED * delta)
			elif _phase_time_left > AIM_LOCK_TIME and enemy.has_target():
				enemy.set_facing(enemy.to_target())
				_aim_point = enemy.target_position()
			enemy.apply_friction(delta)
			if _phase_time_left <= 0.0:
				_start_phase(Phase.ACTIVE)
		Phase.ACTIVE:
			enemy.step(delta)
			if _move.stick_time > 0.0:
				_charge(delta)
				return
			if _phase_time_left <= 0.0:
				_done += 1
				if _done >= (_move.spit_count if _move.spit else _move.hits):
					_start_phase(Phase.RECOVERY)
				else:
					# Sequência: a próxima gota sai direto; o próximo golpe, depois da pausa.
					_start_phase(Phase.ACTIVE if _move.spit else Phase.GAP)
		Phase.GAP:
			if enemy.has_target():
				enemy.set_facing(enemy.to_target())
			enemy.apply_friction(delta)
			if _phase_time_left <= 0.0:
				_start_phase(Phase.ACTIVE)
		Phase.HOLD:
			_hold(delta)
		Phase.RECOVERY:
			# Saltando para trás (recuo da estocada): segue o embalo até pousar.
			if _move.recoil > 0.0 and not enemy.is_on_floor():
				enemy.step(delta)
			else:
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
			enemy.play_animation(_windup_animation())
			EnemySounds.play(enemy, _windup_animation())
			# Levantar os mortos: eles começam a romper a terra junto com a
			# conjuração, não depois dela (pedido do Italo, 2026-12-11).
			if _move.special == &"raise_dead" and not _move.cast_late:
				enemy.special_cast.emit(&"raise_dead")
		Phase.ACTIVE:
			_phase_time_left = _move.active
			enemy.windup_progress = 0.0
			if _move.special != &"":
				_cast()
				return
			if _move.spit:
				if _done < _move.spit_count - 1:
					_phase_time_left = _move.spit_gap
				_spit()
				return
			enemy.velocity = enemy.velocity_toward(enemy.facing, _move.lunge)
			# Numa sequência só o último golpe derruba: os outros têm que acertar.
			enemy.hitbox.knockdown = enemy.attack_knocks_down and _done >= _move.hits - 1
			# O golpe pega onde a garra passa no desenho.
			# Golpe com animação própria mede a própria arma (slam_strike);
			# ground_reach estica a área rente ao chão (onda de terra).
			var box := enemy.strike_box(_anim(&"strike"))
			if _move.ground_reach > 0.0:
				box = box.merge(Rect2(0.0, -GROUND_WAVE_HEIGHT, _move.ground_reach, GROUND_WAVE_HEIGHT))
			enemy.hitbox.use_box(box)
			enemy.hitbox.activate(roundi(enemy.attack_damage * _move.damage_scale),
				enemy.attack_knockback * _move.knockback_scale)
			if _move.lunge >= 200.0:
				Vfx.dust(enemy.global_position, 3)
			enemy.play_animation(_anim(&"strike"))
			EnemySounds.play(enemy, _anim(&"strike"))
			# A pá cravou: a onda de choque sai correndo pelo chão.
			if _move.wave_range > 0.0:
				GroundWave.cast(enemy, _move)
		Phase.GAP:
			_phase_time_left = _move.hit_gap
			enemy.hitbox.deactivate()
			enemy.play_animation(_anim(&"recover"))
		Phase.HOLD:
			_hold_time = 0.0
			enemy.hitbox.deactivate()
			enemy.hitbox.use_box(Rect2())
		Phase.RECOVERY:
			_phase_time_left = enemy.attack_recovery * _move.recovery_scale
			enemy.hitbox.deactivate()
			enemy.hitbox.use_box(Rect2())
			# Enforcar: a corda pegou alguém; em vez de recuar, puxa e ergue.
			if _move.special == &"hang" and is_instance_valid(enemy.noose_victim):
				_start_phase(Phase.HOLD)
				return
			if _move.recoil > 0.0 and enemy.is_on_floor():
				enemy.leap_back(_move.recoil)
			# Quem surgiu da terra termina de sair dela em vez de recuar; quem
			# cuspiu termina o cuspe (a animação dele já volta à guarda).
			if _move.special != &"burrow" and not _move.hold_pose and not _move.spit:
				enemy.play_animation(_anim(&"recover"))


func _windup_animation() -> StringName:
	match _move.special:
		&"bury_ward":
			return &"spit_windup"
		&"raise_dead":
			return &"raise"
		&"burrow":
			return &"burrow"
		&"lasso", &"hang", &"dirt_toss":
			return &"spit_windup"
		&"rage":
			return &"rage"
	return &"spit_windup" if _move.spit else _anim(&"windup")


## Aríete: corre com o golpe ligado até bater numa parede (crava e fica
## preso [member EnemyMove.stick_time], de costas abertas) ou até
## [member EnemyMove.charge_time] (para e recua normal).
func _charge(delta: float) -> void:
	_charged += delta
	enemy.velocity.x = enemy.facing.x * _move.lunge
	if enemy.wall_ahead(enemy.facing.x, 26.0) or enemy.is_on_wall():
		enemy.velocity = Vector2.ZERO
		Vfx.dust(enemy.global_position + Vector2(enemy.facing.x * 60.0, 0.0), 8)
		Sfx.play(&"boss_stomp", -2.0, 0.8)
		_start_phase(Phase.RECOVERY)
		_phase_time_left = _move.stick_time
		enemy.play_animation(&"stuck")
		return
	if _charged >= maxf(_move.charge_time, _move.active) or not enemy.floor_ahead(enemy.facing.x, 40.0):
		enemy.velocity.x = 0.0
		_start_phase(Phase.RECOVERY)


## O golpe especial faz efeito (fim da antecipação).
func _cast() -> void:
	match _move.special:
		&"bury_ward":
			enemy.play_animation(&"spit_mid")
			var pyre := enemy.ward()
			if pyre != null:
				pyre.health.take_damage(roundi(pyre.health.max_health * _move.ward_damage), enemy)
			if _move.clods > 0:
				DirtClod.volley(enemy, _move)
		&"dirt_toss":
			enemy.play_animation(&"spit_mid")
			EnemySounds.play(enemy, &"spit_mid")
			DirtClod.volley(enemy, _move)
		&"exhume":
			# A Carcaça que ele arrancou da terra sai da mão: a sala a solta
			# voando dali ([ThrownBody], [member Enemy.thrown_in]).
			enemy.play_animation(_anim(&"strike"))
			EnemySounds.play(enemy, _anim(&"strike"))
			enemy.cast_point = ThrownBody.release_point(enemy)
		&"raise_dead":
			# Em geral os mortos já estão saindo (chamados no começo da
			# conjuração); a Sentença só vale agora.
			if _move.cast_late:
				enemy.special_cast.emit(&"raise_dead")
		&"lasso", &"hang":
			enemy.noose_throw = _move.special == &"hang"
			# A corda estica até [member EnemyMove.max_range]: quem ela pega
			# é puxado para os pés dele ([method Enemy.is_pulling]).
			enemy.play_animation(Enemy.PULL_ANIMATION)
			EnemySounds.play(enemy, Enemy.PULL_ANIMATION)
			enemy.hitbox.knockdown = false
			enemy.hitbox.use_box(Rect2(20.0, LASSO_TOP, _move.max_range - 20.0, LASSO_HEIGHT))
			enemy.hitbox.activate(roundi(enemy.attack_damage * _move.damage_scale), 0.0)
		&"burrow":
			# O monte de terra chegou: surge ali e o golpe pega quem está em cima.
			_set_hidden(false)
			enemy.play_animation(&"spawn")
			EnemySounds.play(enemy, &"spawn")
			enemy.hitbox.knockdown = true
			enemy.hitbox.use_box(Rect2(-48.0, -96.0, 96.0, 96.0))
			enemy.hitbox.activate(roundi(enemy.attack_damage * _move.damage_scale),
				enemy.attack_knockback * _move.knockback_scale)
			Vfx.dust(enemy.global_position, 6)
			# A terra que ele rompe voa em torrões para os dois lados.
			if _move.clods > 0:
				DirtClod.burst(enemy, _move)
	if _move.special != &"raise_dead":
		enemy.special_cast.emit(_move.special)


## Afundado: sem corpo para acertar até surgir.
func _set_hidden(hidden: bool) -> void:
	if _hidden == hidden:
		return
	_hidden = hidden
	enemy.hurtbox.set_invulnerable(&"burrow", hidden)


func _on_damaged(amount: int, _source: Node) -> void:
	if _phase == Phase.HOLD:
		_hold_taken += amount
		if _hoisted and _hold_taken >= HOLD_BREAK:
			_drop_victim()
		return
	if _move.interrupt_damage <= 0 or _phase != Phase.WINDUP or _hidden:
		return
	_taken += amount
	if _taken >= _move.interrupt_damage:
		transition_to(&"Stagger")


## Animação da fase [param phase] para o golpe atual: a própria do golpe
## (prefixo [member EnemyMove.animation]) ou a comum.
func _anim(phase: StringName) -> StringName:
	if _move.animation == &"":
		return phase
	return StringName("%s_%s" % [_move.animation, phase])


func _spit() -> void:
	# Várias gotas: caem em fila, a do meio no alvo e as outras antes e depois.
	var slot := float(_done) - float(_move.spit_count - 1) * 0.5
	var side := -1.0 if _aim_point.x < enemy.global_position.x else 1.0
	var point := _aim_point + Vector2(side * slot * _move.spit_spread, 0.0)
	if _move.spit_track and enemy.has_target():
		point = enemy.target_position()
		enemy.set_facing(enemy.to_target())
	# Arredondada ao passo do retrato: o cliente desenha a mesma gota.
	var aim := BoneShard.aim_at(enemy, point) if _move.shard else AcidSpit.aim_at(enemy, point, _move.spit_loft)
	enemy.spit_aim = (aim / NetProtocol.SPIT_AIM_STEP).round() * NetProtocol.SPIT_AIM_STEP
	var damage := roundi(enemy.attack_damage * _move.damage_scale)
	var knockback := enemy.attack_knockback * _move.knockback_scale
	if _move.shard:
		BoneShard.spawn(enemy, enemy.spit_aim, damage, knockback)
	else:
		AcidSpit.spawn(enemy, enemy.spit_aim, damage, knockback)
	enemy.play_animation(AcidSpit.ANIMATION)
	EnemySounds.play(enemy, AcidSpit.ANIMATION)


## Enforcar, depois do arremesso: espera o arrastado chegar à frente dele,
## ergue pela corda e segura até a corda arrebentar, alguém o fazer largar
## ou o enforcado levar o tranco ([HangedState]).
func _hold(delta: float) -> void:
	_hold_time += delta
	enemy.apply_friction(delta)
	var victim := enemy.noose_victim
	if not _hoisted:
		if not is_instance_valid(victim) or victim.health.is_dead:
			enemy.noose_victim = null
			_start_phase(Phase.RECOVERY)
			return
		var state := victim.state_machine.get_current_state_name()
		if state == &"Hurt" and _hold_time < REEL_MAX:
			return  # ainda vem sendo arrastado
		# Escapou no caminho (habilidade, esquiva...) ou parou longe demais.
		var gap := absf(victim.global_position.x - enemy.global_position.x)
		if not state in [&"Hurt", &"Idle", &"Move"] or gap > NooseRope.HANG_X + 40.0:
			enemy.noose_victim = null
			_start_phase(Phase.RECOVERY)
			return
		_hoisted = true
		_hold_time = 0.0
		_hold_taken = 0
		enemy.set_facing(victim.global_position - enemy.global_position)
		victim.global_position.x = enemy.global_position.x + signf(enemy.facing.x) * NooseRope.HANG_X
		victim.state_machine.transition_to(&"Hanged", {"holder": enemy})
		enemy.play_animation(&"hoist")
		EnemySounds.play(enemy, &"hoist")
		return
	if is_instance_valid(victim):
		if _hold_time >= HOIST_TIME and enemy.animation_now == &"hoist":
			enemy.play_animation(&"hoist_hold")
		if _hold_time >= HOLD_CAP:
			_drop_victim()
		return
	# O enforcado saiu da corda: como?
	if enemy.noose_outcome == &"yank":
		enemy.play_animation(&"yank")
		_phase = Phase.RECOVERY
		_phase_time_left = YANK_RECOVERY
		return
	enemy.last_hit_direction = Vector2.ZERO
	enemy.last_hit_knockback = 0.0
	transition_to(&"Stagger", {"time": CUT_STAGGER})


## Larga quem estiver na corda (pendurado cai solto; arrastado só para de vir).
func _drop_victim() -> void:
	var victim := enemy.noose_victim
	if not is_instance_valid(victim):
		enemy.noose_victim = null
		return
	if victim.state_machine.get_current_state_name() == &"Hanged":
		(victim.state_machine.current_state as HangedState).let_go(&"dropped")
	else:
		enemy.noose_victim = null
