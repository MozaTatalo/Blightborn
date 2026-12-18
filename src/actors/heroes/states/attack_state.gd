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
## - Cancelar no acerto (estudo do MUGEN, docs/04_Sistemas/Combate Aereo.md):
##   golpe que ACERTOU emenda o próximo (Z, Forte, pulo de perseguição) logo
##   no começo da recuperação; golpe que errou espera a recuperação inteira.
## - Botão Forte: sai diferente conforme onde entra no combo (ver
##   [method HeroState.heavy_route]); cada golpe forte uma vez por combo.
## - Z no ar: corrente aérea ([member Hero.air_combo]); acertando, o herói e
##   quem apanha ficam no alto juntos ([member AttackData.hang] e
##   [member AttackData.juggle]).
##
## msg: { "combo_index": int } ou, para um golpe direcional,
## { "directional": int (toque), "combo_index": int (onde o combo segue), "used": int },
## ou { "heavy": StringName } (golpe forte), ou { "air_index": int } (Z no ar).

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
## a lâmina pega (relativa aos pés: a ponta vai uns 50 px à frente e 14 abaixo).
const DIVE_VELOCITY := Vector2(230.0, 330.0)
## Animações do mergulho: descida em loop e pouso (a entrada é a do golpe).
const DIVE_FALL := &"dive_fall"
const DIVE_LAND := &"dive_land"
const DIVE_BOX := Rect2(-4.0, -16.0, 60.0, 36.0)
## Marcas de [member _used]: golpes direcionais já gastos neste combo.
const USED: Dictionary[StringName, int] = {ClassData.SIDE: 1, ClassData.UP: 2, ClassData.DOWN: 4}
## Passos de física que o pulo do cancelamento espera: se o Z ou o Forte
## chegar logo depois da seta ↑, vale o golpe para cima, não o pulo.
const JUMP_CANCEL_DELAY := 3
## Pulo de perseguição (cancelando um lançador no chão) e salto no ar
## (cancelando um golpe aéreo), em fração do pulo normal.
const CHASE_JUMP := 1.08
const AIR_JUMP := 0.78
## Marca em [member Hero.combo_spent] da corrente do Z no ar (uma por pulo;
## o salto no ar libera de novo).
const AIR_CHAIN := &"air_chain"
## Fonte da invulnerabilidade do revide (antecipação e golpe; ver [Hurtbox]).
const RIPOSTE_GUARD := &"riposte"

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
## Golpe para baixo do ar ([member AttackData.pogo]) em curso.
var _pogo: bool = false
## Golpe forte em curso (chave de [ClassData]) ou vazio.
var _heavy: StringName = &""
## Golpe da corrente do Z no ar em curso, ou -1.
var _air_index: int = -1


func enter(msg: Dictionary = {}) -> void:
	_combo_index = int(msg.get("combo_index", 0))
	_directional = int(msg.get("directional", 0))
	_used = int(msg.get("used", 0))
	_queued = 0
	_plunging = false
	_heavy = msg.get("heavy", &"")
	_air_index = int(msg.get("air_index", -1))
	if _heavy != &"" and not hero.heavies.has(_heavy):
		_heavy = &""
	if _air_index >= hero.air_combo.size():
		_air_index = -1
	if _heavy != &"":
		_attack = hero.heavies[_heavy]
		hero.spend_in_combo(_heavy)
		if _heavy == ClassData.AIR_RISE:
			# Relançar abre a corrente aérea de novo (ele mesmo sai uma vez por combo).
			hero.combo_spent.erase(AIR_CHAIN)
	elif _air_index >= 0:
		_attack = hero.air_combo[_air_index]
		hero.spend_in_combo(AIR_CHAIN)
	else:
		_attack = hero.directional_attack(_directional, not hero.grounded) if _directional != 0 else hero.combo[_combo_index]
	if _attack == null:
		# Direcional que não cabe aqui (ex.: segundo mergulho no mesmo pulo):
		# vira o golpe comum.
		_directional = 0
		_attack = hero.combo[_combo_index]
	if _directional != 0:
		_used |= USED[Hero.directional_key(_directional)]
	_pogo = _attack.pogo > 0.0
	if _pogo:
		hero.dive_spent = true

	if absi(_directional) == 1:
		# Golpe para o lado: vira para o lado dos dois toques.
		hero.set_facing(Vector2(_directional, 0.0))
	elif _directional == 0 and not (_heavy != &"" or _air_index > 0):
		# Mira no início de cada golpe: o lado do movimento pedido (no meio da
		# corrente aérea e nos fortes emendados ele segue de frente pro alvo).
		hero.set_facing(hero.get_attack_aim())
	# No ar o golpe leva o embalo do pulo e usa a animação de golpe aéreo.
	_airborne = not hero.grounded
	# Correndo, o primeiro golpe vira a investida: não freia e usa "attack_run".
	# O arrastão (correndo + Forte) também leva o embalo da corrida.
	_dashing = not _airborne and _directional == 0 and _air_index < 0 and hero.is_sprinting() \
			and ((_heavy == &"" and _combo_index == 0) or _heavy == ClassData.RUN_HEAVY)
	if not _airborne and not _dashing:
		hero.velocity.x = 0.0
	hero.current_attack = _attack
	var animation := _attack.animation
	if _pogo or _heavy != &"" or _air_index >= 0:
		pass  # mergulho, fortes e corrente aérea têm animação própria
	elif _airborne:
		animation = &"attack_air"
	elif _dashing:
		animation = &"attack_run"
	_animation = animation
	hero.play_animation(animation)
	hero.attack_started.emit(_attack)
	# Revide: sai de dentro da esquiva, então o golpe que ele acabou de
	# evitar não pode pegar no meio do corte.
	hero.hurtbox.set_invulnerable(RIPOSTE_GUARD, _heavy == ClassData.RIPOSTE)
	_start_phase(Phase.WINDUP)


func exit() -> void:
	hero.hurtbox.set_invulnerable(RIPOSTE_GUARD, false)
	hero.hitbox.deactivate()
	hero.hitbox.use_box(Rect2())
	hero.hitbox.juggle = 0.0
	hero.jump_cancel_open = false


func physics_update(delta: float) -> void:
	_phase_time_left -= delta
	_note_directional()
	hero.jump_cancel_open = _attack.jump_cancel and hero.swing_connected and _phase != Phase.WINDUP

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
			# No ar, com o golpe conectado, a habilidade pedida vira mergulho
			# e sai no pouso; no chão ela sai na hora.
			if hero.swing_connected and try_skill_dive():
				return
			if try_signature() or try_skill():
				return
			if hero.swing_connected and (_try_jump_cancel() or _try_chain()):
				return
			if _queued != 0 and _phase_time_left <= _attack.recovery * (1.0 - DIRECTIONAL_CANCEL):
				_start_directional()
				return
			if _attack.dodge_cancelable and try_dodge():
				return
			if _phase_time_left <= 0.0:
				_finish()


## Fase ativa do mergulho em diagonal: desce em linha reta para a frente com a
## lâmina apontada e só para no chão. Quem estiver no caminho apanha (cada um
## uma vez) e ele segue descendo: não para no alvo nem quica (o Italo achou o
## quique abusável). No chão: impacto (poeira e tranco na tela).
func _pogo_update(delta: float) -> void:
	hero.velocity = Vector2(hero.facing.x * DIVE_VELOCITY.x, DIVE_VELOCITY.y)
	hero.step(delta, false)
	if hero.grounded:
		# Pouso: agacha, a espada bate no chão e ele levanta. É a recuperação
		# do golpe (curta, mas parado: errar o mergulho tem preço).
		hero.velocity = Vector2.ZERO
		hero.feedback.dive_landed()
		_animation = DIVE_LAND
		hero.play_animation(DIVE_LAND)
		_start_phase(Phase.RECOVERY)
	elif _phase_time_left <= -LAND_TIMEOUT:
		hero.hitbox.deactivate()
		transition_to(rest_state())


## Acertou e pediu pulo: no chão, pulo de perseguição (sobe atrás de quem foi
## lançado); no ar, um salto (um por pulo) que libera a corrente aérea de novo.
func _try_jump_cancel() -> bool:
	if not _attack.jump_cancel or hero.input_buffer.age(&"jump") < JUMP_CANCEL_DELAY:
		return false
	if not hero.grounded and hero.air_jump_spent:
		return false
	hero.input_buffer.consume(&"jump")
	if hero.grounded:
		hero.jump()
		hero.velocity.y *= CHASE_JUMP
	else:
		hero.air_jump_spent = true
		hero.velocity.y = -hero.jump_speed * AIR_JUMP
		hero.combo_spent.erase(AIR_CHAIN)
		hero.feedback.jumped()
	hero.set_facing(hero.get_move_input())
	# Pulo inteiro: soltar a seta não encurta (é perseguição, não pulo comum).
	transition_to(&"Air", {"bounce": true})
	return true


## Acertou: o próximo golpe pedido (Z ou Forte) sai já, sem esperar a
## recuperação. Errar não abre nada (ver [method _finish]).
func _try_chain() -> bool:
	if hero.input_buffer.is_buffered(&"heavy"):
		var key := heavy_route(_heavy, _heavy_after())
		hero.input_buffer.consume(&"heavy")
		if key != &"":
			hero.input_buffer.consume(&"attack")
			transition_to(&"Attack", {"heavy": key})
			return true
	if _queued != 0:
		return false  # o direcional guardado tem a vez
	if not hero.input_buffer.is_buffered(&"attack"):
		return false
	var next := _next_attack()
	if next.is_empty():
		return false
	hero.input_buffer.consume(&"attack")
	transition_to(&"Attack", next)
	return true


## O golpe do Z que vem depois deste (msg do estado Attack), ou vazio se o
## combo acabou aqui. No ar segue a corrente aérea; no chão, o combo.
func _next_attack() -> Dictionary:
	if _heavy != &"" or _pogo or Hero.directional_key(_directional) in [ClassData.UP, ClassData.DOWN]:
		if not hero.grounded and not hero.combo_has_spent(AIR_CHAIN) and not hero.air_combo.is_empty():
			return {"air_index": 0}
		return {}
	if _air_index >= 0:
		return {"air_index": _air_index + 1} if _air_index + 1 < hero.air_combo.size() else {}
	if not hero.grounded:
		if not hero.combo_has_spent(AIR_CHAIN) and not hero.air_combo.is_empty():
			return {"air_index": 0}
		return {}
	var next_index := _next_index()
	if next_index < hero.combo.size():
		return {"combo_index": next_index, "used": _used}
	return {}


## Em que ponto do combo do chão está este golpe, para o Forte que emenda
## (-1 = fora do combo do chão).
func _heavy_after() -> int:
	if _air_index >= 0 or _pogo:
		return -1
	if absi(_directional) == 1:
		return maxi(_combo_index - 1, -1)
	if _directional != 0:
		return -1
	return 0 if _dashing else _combo_index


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
				# Descida: pose de mergulho em loop, de qualquer altura.
				_animation = DIVE_FALL
				hero.play_animation(DIVE_FALL)
				hero.velocity = Vector2(hero.facing.x * DIVE_VELOCITY.x, DIVE_VELOCITY.y)
				hero.afterimage_time = 0.25
				hero.hitbox.affliction = hero.hero_class.affliction
				hero.hitbox.knockdown = false
				hero.hitbox.launch = 0.0
				hero.hitbox.use_box(DIVE_BOX)
				hero.hitbox.activate(hero.attack_damage(_attack), hero.attack_knockback(_attack), false)
				hero.feedback.swung(false)
				return
			if (_directional != 0 or _heavy != &"") and _airborne and not hero.grounded and _attack.land_strike:
				_plunging = true
				hero.play_animation(&"attack_down_air")
				hero.velocity = Vector2(0.0, PLUNGE_SPEED)
				hero.afterimage_time = 0.3
				return
			if _attack.rise > 0.0 and (_heavy != &"" or (_directional != 0 and not _airborne)):
				# Corte que sobe: sai do chão (ou sobe de novo no ar) junto com a lâmina.
				hero.velocity.y = -_attack.rise
				_airborne = true
			elif _attack.rise < 0.0 and _heavy != &"" and not hero.grounded:
				# Martelo: desce junto com o golpe.
				hero.velocity.y = -_attack.rise
			if _dashing:
				hero.velocity = hero.velocity_toward(hero.facing, hero.move_speed * hero.sprint_multiplier * DASH_BOOST)
			elif not (_airborne and not hero.grounded) or _attack.rise > 0.0:
				hero.velocity = hero.velocity_toward(hero.facing, _attack.lunge_speed)
			if _attack.strikes.is_empty():
				hero.hitbox.affliction = hero.hero_class.affliction
				hero.hitbox.knockdown = _attack.knocks_down
				hero.hitbox.launch = _attack.launch
				hero.hitbox.juggle = _attack.juggle
				hero.hitbox.basic = true
				# O golpe pega onde a lâmina passa no desenho desta animação.
				hero.hitbox.use_box(hero.strike_box(_animation))
				hero.hitbox.activate(hero.attack_damage(_attack), hero.attack_knockback(_attack), _attack.heavy)
			else:
				hero.release_strikes(_attack, _animation)
			hero.feedback.swung(_attack.heavy)
		Phase.RECOVERY:
			_phase_time_left = _attack.recovery
			hero.hitbox.deactivate()
			hero.hurtbox.set_invulnerable(RIPOSTE_GUARD, false)


func _finish() -> void:
	if _queued != 0:
		_start_directional()
		return
	# Errou (ou não pediu a tempo): o Forte pedido ainda emenda no fim.
	if hero.input_buffer.is_buffered(&"heavy"):
		var key := heavy_route(_heavy, _heavy_after())
		hero.input_buffer.consume(&"heavy")
		if key != &"":
			hero.input_buffer.consume(&"attack")
			transition_to(&"Attack", {"heavy": key})
			return
	if _air_index >= 0 or _heavy != &"":
		# Corrente aérea e fortes: no fim só segue a corrente do ar.
		var next := _next_attack() if not hero.grounded else {}
		if not next.is_empty() and hero.input_buffer.consume(&"attack"):
			transition_to(&"Attack", next)
			return
		transition_to(rest_state())
		return
	# A investida termina na guarda: o toque seguinte abre o combo do começo.
	# Depois de um fecho (cima ou baixo) o combo acabou.
	var next_index := _next_index()
	if _heavy == &"" and absi(_directional) <= 1 and next_index < hero.combo.size() and hero.input_buffer.consume(&"attack"):
		transition_to(&"Attack", {"combo_index": next_index, "used": _used})
		return
	transition_to(rest_state())


func save_state() -> Dictionary:
	return {
		"combo_index": _combo_index, "phase": _phase, "time_left": _phase_time_left,
		"airborne": _airborne, "dashing": _dashing,
		"directional": _directional, "used": _used, "queued": _queued, "plunging": _plunging,
		"animation": _animation, "pogo": _pogo, "heavy": _heavy, "air_index": _air_index,
	}


func load_state(state: Dictionary) -> void:
	_combo_index = state["combo_index"]
	_directional = state["directional"]
	_used = state["used"]
	_queued = state["queued"]
	_plunging = state["plunging"]
	_pogo = state.get("pogo", false)
	_heavy = state.get("heavy", &"")
	_air_index = state.get("air_index", -1)
	if _heavy != &"":
		_attack = hero.heavies[_heavy]
	elif _air_index >= 0:
		_attack = hero.air_combo[_air_index]
	elif _pogo:
		_attack = hero.directionals[ClassData.DOWN_AIR]
	else:
		_attack = hero.directional_attack(_directional) if _directional != 0 else hero.combo[_combo_index]
	if _directional != 0:
		_used |= USED[Hero.directional_key(_directional)]
	_phase = state["phase"]
	_phase_time_left = state["time_left"]
	_airborne = state["airborne"]
	_dashing = state["dashing"]
	_animation = state.get("animation", _attack.animation)
