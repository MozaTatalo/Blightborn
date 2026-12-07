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
## - Golpes direcionais: pedidos durante o golpe ficam guardados e emendam
##   um golpe extra na recuperação. Lados (dois toques na seta): corta para
##   aquele lado (vira se preciso) e o combo segue de onde estava. Cima e
##   baixo (atacar segurando a seta; no ar ↓ + Z também abre): fechos na direção em que ele já olha; o de cima tira os pés do
##   chão e o de baixo, no ar, mergulha e só acerta ao pousar. Cada um sai
##   uma vez por combo; depois do de cima só cabe o de baixo, e o de baixo
##   encerra.
##
## msg: { "combo_index": int } ou, para um golpe direcional,
## { "directional": int (toque), "combo_index": int (onde o combo segue), "used": int }

enum Phase { WINDUP, ACTIVE, RECOVERY }

## Quanto a investida acelera sobre a velocidade da corrida durante o corte:
## é o que faz o golpe correndo atravessar mais chão.
const DASH_BOOST := 1.5
## Fração da recuperação que precisa passar antes de o golpe direcional emendar.
const DIRECTIONAL_CANCEL := 0.5
## Velocidade (px/s) do mergulho do fecho para baixo no ar.
const PLUNGE_SPEED := 620.0
## Tempo máximo (s) que o mergulho espera o chão.
const LAND_TIMEOUT := 1.2
## Mergulho em diagonal do ar ([member AttackData.pogo]): velocidade (px/s,
## olhando para a direita) do mergulho para baixo e para a frente, a área que
## a lâmina pega (relativa aos pés: a ponta vai uns 50 px à frente e 14 abaixo)
## e o recuo (px/s) para trás no quique.
const DIVE_VELOCITY := Vector2(230.0, 330.0)
const DIVE_BOX := Rect2(-4.0, -16.0, 60.0, 36.0)
const BOUNCE_BACK := 110.0
## Quanto tempo (s) a lâmina fica parada no alvo antes do quique: é o que deixa
## ver o golpe entrar.
const BOUNCE_HOLD := 0.07
## Marcas de [member _used]: golpes direcionais já gastos neste combo.
const USED: Dictionary[StringName, int] = {ClassData.SIDE: 1, ClassData.UP: 2, ClassData.DOWN: 4}

var _attack: AttackData
var _combo_index: int = 0
var _phase: Phase = Phase.WINDUP
var _phase_time_left: float = 0.0
## O golpe começou no ar (pular e bater).
var _airborne: bool = false
## O golpe saiu no meio da corrida (investida).
var _dashing: bool = false
## Toque do golpe direcional em execução (-1, +1, cima, baixo) ou 0 se é um
## golpe comum do combo. Num direcional, [member _combo_index] é o golpe do
## combo que vem depois dele.
var _directional: int = 0
## Golpes direcionais já gastos neste combo (soma de [constant USED]).
var _used: int = 0
## Toque guardado para emendar na recuperação, ou 0.
var _queued: int = 0
## Fecho para baixo no ar: mergulhando, ainda sem tocar o chão.
var _plunging: bool = false
## Animação que este golpe toca (no ar e na investida não é a do [AttackData]).
var _animation: StringName = &""
## Golpe para baixo do ar ([member AttackData.pogo]) em curso, e se a lâmina
## já acertou alguém (aí o herói quica).
var _pogo: bool = false
var _pogo_hit: bool = false
var _bounce_hold: float = 0.0


func enter(msg: Dictionary = {}) -> void:
	_combo_index = int(msg.get("combo_index", 0))
	_directional = int(msg.get("directional", 0))
	_used = int(msg.get("used", 0))
	_queued = 0
	_plunging = false
	_attack = hero.directional_attack(_directional, not hero.grounded) if _directional != 0 else hero.combo[_combo_index]
	if _directional != 0:
		_used |= USED[Hero.directional_key(_directional)]
	_pogo = _attack.pogo > 0.0
	_pogo_hit = false
	_bounce_hold = 0.0
	if _pogo and not hero.hitbox.hit_landed.is_connected(_on_pogo_hit):
		hero.hitbox.hit_landed.connect(_on_pogo_hit)

	if absi(_directional) == 1:
		# Golpe para o lado: vira para o lado dos dois toques.
		hero.set_facing(Vector2(_directional, 0.0))
	elif _directional == 0:
		# Mira no início de cada golpe: o lado do movimento pedido.
		hero.set_facing(hero.get_attack_aim())
	# No ar o golpe leva o embalo do pulo e usa a animação de golpe aéreo.
	_airborne = not hero.grounded
	# Correndo, o primeiro golpe vira a investida: não freia e usa "attack_run".
	_dashing = not _airborne and _directional == 0 and _combo_index == 0 and hero.is_sprinting()
	if not _airborne and not _dashing:
		hero.velocity.x = 0.0
	hero.current_attack = _attack
	var animation := _attack.animation
	if _pogo:
		pass  # o golpe para baixo do ar tem animação própria
	elif _airborne:
		animation = &"attack_air"
	elif _dashing:
		animation = &"attack_run"
	_animation = animation
	hero.play_animation(animation)
	hero.attack_started.emit(_attack)
	_start_phase(Phase.WINDUP)


func exit() -> void:
	if hero.hitbox.hit_landed.is_connected(_on_pogo_hit):
		hero.hitbox.hit_landed.disconnect(_on_pogo_hit)
	hero.hitbox.deactivate()
	hero.hitbox.use_box(Rect2())


func physics_update(delta: float) -> void:
	_phase_time_left -= delta
	_note_directional()

	match _phase:
		Phase.WINDUP:
			_drift(delta)
			if _phase_time_left <= 0.0:
				_start_phase(Phase.ACTIVE)
		Phase.ACTIVE:
			if _pogo:
				_pogo_update(delta)
				return
			hero.step(delta)
			if _plunging:
				# Mergulho: o golpe só acontece quando ele bate no chão.
				if hero.grounded or _phase_time_left <= -LAND_TIMEOUT:
					_land_plunge()
			elif _phase_time_left <= 0.0:
				_start_phase(Phase.RECOVERY)
		Phase.RECOVERY:
			_drift(delta)
			if try_signature() or try_skill():
				return
			if _queued != 0 and _phase_time_left <= _attack.recovery * (1.0 - DIRECTIONAL_CANCEL):
				_start_directional()
				return
			if _attack.dodge_cancelable and try_dodge():
				return
			if _phase_time_left <= 0.0:
				_finish()


## Fase ativa do mergulho em diagonal: desce em linha reta para a frente com a
## lâmina apontada. Acertou alguém: quica para cima e um pouco para trás e
## volta ao ar (dá para emendar outro). Tocou o chão sem acertar: só pousa.
func _pogo_update(delta: float) -> void:
	if _pogo_hit:
		hero.hitbox.deactivate()
		hero.velocity = Vector2.ZERO
		_bounce_hold += delta
		if _bounce_hold < BOUNCE_HOLD:
			return
		hero.velocity = Vector2(-hero.facing.x * BOUNCE_BACK, -_attack.pogo)
		transition_to(&"Air", {"bounce": true})
		return
	hero.velocity = Vector2(hero.facing.x * DIVE_VELOCITY.x, DIVE_VELOCITY.y)
	hero.step(delta, false)
	if hero.grounded or _phase_time_left <= 0.0:
		hero.feedback.landed()
		transition_to(rest_state())


func _on_pogo_hit(_hurtbox: Hurtbox) -> void:
	_pogo_hit = true


## Guarda o golpe direcional pedido neste passo, se ele ainda cabe.
func _note_directional() -> void:
	var tap := hero.directional_tap
	if tap == 0 or hero.directional_attack(tap) == null:
		return
	var key := Hero.directional_key(tap)
	if _used & USED[key] != 0:
		return
	var current := Hero.directional_key(_directional)
	# O fecho de baixo encerra o combo; depois do de cima só cabe o de baixo.
	if current == ClassData.DOWN or (current == ClassData.UP and key != ClassData.DOWN):
		return
	# No ar não há de onde subir.
	if key == ClassData.UP and (_airborne or not hero.grounded):
		return
	_queued = tap
	if key != ClassData.SIDE:
		# O ataque apertado com a seta virou este golpe: não conta de novo no combo.
		hero.input_buffer.consume(&"attack")


func _start_directional() -> void:
	# Se o jogador deixou "cima" no pulo também, a seta virou golpe, não pulo.
	hero.input_buffer.consume(&"jump")
	var key := Hero.directional_key(_queued)
	transition_to(&"Attack", {"directional": _queued, "combo_index": _next_index(), "used": _used | USED[key]})


## Golpe do combo que vem depois deste.
func _next_index() -> int:
	if _directional != 0:
		return _combo_index
	return 0 if _dashing else _combo_index + 1


## O mergulho tocou o chão: crava a arma e solta o acerto.
func _land_plunge() -> void:
	_plunging = false
	_airborne = false
	hero.velocity.x = 0.0
	# Pousou: a animação entra já no quadro do impacto, sem erguer a arma de novo.
	hero.animation_start = _attack.windup + _attack.active
	hero.play_animation(_attack.animation)
	hero.animation_start = 0.0
	hero.release_strikes(_attack)
	hero.feedback.landed()
	hero.feedback.swung(_attack.heavy)
	_start_phase(Phase.RECOVERY)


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
			if _pogo:
				hero.velocity = Vector2(hero.facing.x * DIVE_VELOCITY.x, DIVE_VELOCITY.y)
				hero.afterimage_time = 0.25
				hero.hitbox.affliction = hero.hero_class.affliction
				hero.hitbox.knockdown = false
				hero.hitbox.launch = 0.0
				hero.hitbox.use_box(DIVE_BOX)
				hero.hitbox.activate(hero.attack_damage(_attack, &"air_mult"), hero.attack_knockback(_attack), false)
				hero.feedback.swung(false)
				return
			if _directional != 0 and _airborne and _attack.land_strike:
				_plunging = true
				hero.play_animation(&"attack_down_air")
				hero.velocity = Vector2(0.0, PLUNGE_SPEED)
				hero.afterimage_time = 0.3
				return
			if _directional != 0 and _attack.rise > 0.0 and not _airborne:
				# Corte que sobe: sai do chão junto com a lâmina.
				hero.velocity.y = -_attack.rise
				_airborne = true
			if _dashing:
				hero.velocity = hero.velocity_toward(hero.facing, hero.move_speed * hero.sprint_multiplier * DASH_BOOST)
			elif not (_airborne and not hero.grounded) or _attack.rise > 0.0:
				hero.velocity = hero.velocity_toward(hero.facing, _attack.lunge_speed)
			if _attack.strikes.is_empty():
				hero.hitbox.affliction = hero.hero_class.affliction
				hero.hitbox.knockdown = _attack.knocks_down
				hero.hitbox.launch = _attack.launch
				# O golpe pega onde a lâmina passa no desenho desta animação.
				hero.hitbox.use_box(hero.strike_box(_animation))
				var bonus := &"air_mult" if _airborne else (&"dash_mult" if _dashing else &"")
				hero.hitbox.activate(hero.attack_damage(_attack, bonus), hero.attack_knockback(_attack), _attack.heavy)
			else:
				hero.release_strikes(_attack, _animation)
			hero.feedback.swung(_attack.heavy)
		Phase.RECOVERY:
			_phase_time_left = _attack.recovery
			hero.hitbox.deactivate()


func _finish() -> void:
	if _queued != 0:
		_start_directional()
		return
	# A investida termina na guarda: o toque seguinte abre o combo do começo.
	# Depois de um fecho (cima ou baixo) o combo acabou.
	var next_index := _next_index()
	if absi(_directional) <= 1 and next_index < hero.combo.size() and hero.input_buffer.consume(&"attack"):
		transition_to(&"Attack", {"combo_index": next_index, "used": _used})
		return
	transition_to(rest_state())


func save_state() -> Dictionary:
	return {
		"combo_index": _combo_index, "phase": _phase, "time_left": _phase_time_left,
		"airborne": _airborne, "dashing": _dashing,
		"directional": _directional, "used": _used, "queued": _queued, "plunging": _plunging,
		"animation": _animation, "pogo": _pogo, "pogo_hit": _pogo_hit, "bounce_hold": _bounce_hold,
	}


func load_state(state: Dictionary) -> void:
	_combo_index = state["combo_index"]
	_directional = state["directional"]
	_used = state["used"]
	_queued = state["queued"]
	_plunging = state["plunging"]
	_pogo = state.get("pogo", false)
	_pogo_hit = state.get("pogo_hit", false)
	_bounce_hold = state.get("bounce_hold", 0.0)
	_attack = hero.directional_attack(_directional, _pogo) if _directional != 0 else hero.combo[_combo_index]
	if _pogo and not hero.hitbox.hit_landed.is_connected(_on_pogo_hit):
		hero.hitbox.hit_landed.connect(_on_pogo_hit)
	if _directional != 0:
		_used |= USED[Hero.directional_key(_directional)]
	_phase = state["phase"]
	_phase_time_left = state["time_left"]
	_airborne = state["airborne"]
	_dashing = state["dashing"]
	_animation = state.get("animation", _attack.animation)
