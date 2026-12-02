extends SheetVisual
## Visual do herói com folha de sprites (um lado; o outro é espelhado).
##
## Escuta os sinais do [Hero]; o herói não sabe que este nó existe. A
## jogabilidade manda no tempo: os quadros dos golpes seguem as fases do
## [AttackData] (antecipação, ativo, recuperação) e a esquiva segue a duração
## dela, então mexer nos números do combate não desalinha a animação.
##
## Os efeitos presos ao corpo usam os marcadores da folha ([method
## ActorSheet.marker]): o [WeaponTrail] segue a lâmina de verdade e a
## [ActorGlow] acende na lanterna/velas e na arma carregada.

## Centro do giro da arma (peito), relativo aos pés: o rastro é interpolado
## em arco em volta dele, não em linha reta entre dois quadros.
## Quanto a animação de andar acelera quando faz as vezes da corrida.
const RUN_FALLBACK_SPEED := 1.5
const SWING_CENTER := Vector2(0.0, -40.0)
const TRAIL_SUBSTEPS := 3
const GHOST := Color(0.55, 0.68, 0.80)
const AIM := Color(0.75, 0.15, 0.12, 0.55)
const GHOST_INTERVAL := 0.035
const GHOST_LIFE := 0.25

@export var hero: Hero

var _animation: StringName = &"idle"
var _time: float = 0.0
## Tempo desde o início da animação atual.
var _animation_time: float = 0.0
var _time_scale: float = 1.0
var _attack: AttackData
var _ghosts: Array[Dictionary] = []  # { "at": Vector2 (global), "region": Rect2, "left": bool, "life": float }
var _ghost_timer: float = 0.0
var _trail: WeaponTrail
var _aura: ActorGlow
## Posição (fracionária) no golpe no quadro anterior; < 0 = sem golpe.
var _last_swing: float = -1.0
var _impact_done: bool = false
## Último quadro mostrado, para soltar o passo só na troca de quadro.
var _last_frame: int = -1


func _ready() -> void:
	super()
	if hero == null:
		hero = owner as Hero
	hero.animation_requested.connect(_on_animation_requested)
	hero.attack_started.connect(_on_attack_started)
	# Filhos ficam prontos antes do pai: espera o herói resolver seus nós.
	if not hero.is_node_ready():
		await hero.ready
	hero.health.damaged.connect(func(_amount: int, _source: Node) -> void: flash())
	_trail = WeaponTrail.new()
	_trail.name = "WeaponTrail"
	_trail.color = hero.hero_class.trail_color
	add_child(_trail)
	_aura = ActorGlow.new()
	_aura.name = "Aura"
	_aura.color = hero.data.glow_color
	_aura.weapon_color = hero.hero_class.trail_color
	add_child(_aura)


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	_animation_time += delta * _time_scale
	var frame := _current_frame()
	show_frame(_animation, frame, hero.facing)
	if frame != _last_frame:
		_last_frame = frame
		_footstep(frame)
	body.modulate.a = _body_alpha()
	_update_trail()
	_update_aura()

	hero.afterimage_time = maxf(hero.afterimage_time - delta, 0.0)
	if _animation == &"dodge" or hero.afterimage_time > 0.0:
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = GHOST_INTERVAL
			_ghosts.append({"at": global_position, "region": body.region_rect, "left": facing_left, "life": 1.0})
	for ghost: Dictionary in _ghosts:
		ghost["life"] = float(ghost["life"]) - delta / GHOST_LIFE
	_ghosts = _ghosts.filter(func(ghost: Dictionary) -> bool: return float(ghost["life"]) > 0.0)


func _draw() -> void:
	# Rastro da esquiva: cópias do quadro, esfriando.
	for ghost: Dictionary in _ghosts:
		var pivot := sheet.pivot * sheet.scale
		var size := sheet.frame_size * sheet.scale
		var at: Vector2 = (ghost["at"] as Vector2) - global_position - pivot
		var target := Rect2(at, size)
		if ghost["left"]:
			# Largura negativa só espelha o quadro: o canto continua sendo o
			# de cima à esquerda, então ele é o do quadro já espelhado em
			# volta dos pés.
			target = Rect2(at.x + 2.0 * pivot.x - size.x, at.y, -size.x, size.y)
		draw_texture_rect_region(sheet.texture, target, ghost["region"], Color(GHOST, 0.45 * float(ghost["life"])))
	if _animation == &"dead":
		return
	# Indicador discreto de para onde o golpe vai sair.
	var dir := hero.facing
	var ground_dir := dir
	var ground_side := Vector2(0.0, 0.5)
	draw_colored_polygon(
		PackedVector2Array([ground_dir * 21.0, ground_dir * 17.0 + ground_side * 3.0, ground_dir * 17.0 - ground_side * 3.0]),
		AIM,
	)


# --- Efeitos presos ao corpo ---------------------------------------------------

## Alimenta o rastro com a posição da arma do fim da antecipação até o começo
## da recuperação (a arma passa do ponto antes de voltar).
func _update_trail() -> void:
	if _trail == null:
		return
	var counts := sheet.phases(_animation) if _is_attacking() else []
	if counts.size() != 3 or not sheet.has_marker(&"weapon_tip") or hero.hero_class.ranged:
		_last_swing = -1.0
		return
	var swing := _attack_position()
	var from := float(counts[0]) - 0.5
	var to := float(counts[0] + counts[1]) + 1.0
	if swing >= from and swing <= to:
		var start := maxf(_last_swing, from) if _last_swing >= 0.0 else swing
		for step: int in range(1, TRAIL_SUBSTEPS + 1):
			var at := lerpf(start, swing, float(step) / TRAIL_SUBSTEPS)
			_trail.add_sample(global_position + _weapon_point(&"weapon_base", at), global_position + _weapon_point(&"weapon_tip", at))
		if _attack.heavy and not _impact_done and swing >= float(counts[0]) + 1.0:
			_impact_done = true
			_heavy_impact()
	_last_swing = swing


## Marcador da arma numa posição fracionária do golpe: nos cortes, gira em
## arco em volta do peito entre o quadro atual e o próximo.
func _weapon_point(marker_name: StringName, swing: float) -> Vector2:
	var centered := maxf(swing - 0.5, 0.0)
	var frame := int(centered)
	var a := marker_at(marker_name, _animation, frame) - SWING_CENTER
	var b := marker_at(marker_name, _animation, frame + 1) - SWING_CENTER
	var t := centered - float(frame)
	if _attack.heavy:
		return SWING_CENTER + a.lerp(b, t)  # golpe de cima para baixo: desce reto
	return SWING_CENTER + Vector2.from_angle(lerp_angle(a.angle(), b.angle(), t)) * lerpf(a.length(), b.length(), t)


## O golpe pesado bate no chão: anel, poeira e faíscas onde a arma desce.
func _heavy_impact() -> void:
	var ground := hero.facing * (hero.hero_class.reach + 6.0)
	var at := hero.global_position + ground
	Vfx.ring(at, Color(hero.hero_class.trail_color, 0.8), 30.0)
	Vfx.dust(at, 7)
	Vfx.sparks(at + Vector2(0, -4), Vector2.UP, 5)


func _update_aura() -> void:
	if _aura == null:
		return
	# Folha sem marcadores (personagem importado) não tem onde acender a luz.
	_aura.enabled = _animation != &"dead" and sheet.has_marker(&"glow")
	var frame := _current_frame()
	if sheet.has_marker(&"glow"):
		_aura.glow_at = marker_at(&"glow", _animation, frame)
		_aura.lit = sheet.marker_lit(&"glow", _animation, frame)
	_aura.weapon_at = marker_at(&"weapon_tip", _animation, frame)
	# A arma acende enquanto o golpe pesado é erguido e apaga logo depois.
	var target := 0.0
	if _is_attacking() and _attack.heavy:
		var since_active := _animation_time - _attack.windup
		target = clampf(_animation_time / _attack.windup, 0.0, 1.0) if since_active < 0.0 else maxf(1.0 - since_active / 0.18, 0.0)
	_aura.charge = target


# --- Auxiliares ----------------------------------------------------------------

func _is_attacking() -> bool:
	return _attack != null and String(_animation).begins_with("attack")


func _current_frame() -> int:
	if _is_attacking():
		return _attack_frame()
	match _animation:
		&"dodge":
			return sheet.frame_at_progress(_animation, _animation_time / hero.dodge_duration)
		&"hurt":
			return sheet.frame_at_progress(_animation, _animation_time / hero.hurt_stun)
	return sheet.frame_at(_animation, _animation_time)


## Quadro do golpe a partir da fase em que ele está.
func _attack_frame() -> int:
	var counts := sheet.phases(_animation)
	if counts.size() != 3:
		return sheet.frame_at_progress(_animation, _animation_time / _attack.total_duration())
	return clampi(int(_attack_position()), 0, sheet.frame_count(_animation) - 1)


## Posição fracionária no golpe, em quadros (2.5 = meio do terceiro quadro).
## Cada fase do [AttackData] estica ou encolhe os quadros dela.
func _attack_position() -> float:
	var counts := sheet.phases(_animation)
	var durations: Array[float] = [_attack.windup, _attack.active, _attack.recovery]
	var time := _animation_time
	var first := 0.0
	for phase: int in 3:
		var frames := float(counts[phase])
		if time < durations[phase] or phase == 2:
			var progress := time / maxf(durations[phase], 0.001)
			return first + minf(progress * frames, frames - 0.001)
		time -= durations[phase]
		first += frames
	return first


## Som e poeira do passo quando o quadro é um dos que o pé toca o chão.
func _footstep(frame: int) -> void:
	if not (_animation == &"move" or _animation == &"run") or not hero.is_on_floor():
		return
	if not sheet.steps(_animation).has(float(frame)) and not sheet.steps(_animation).has(frame):
		return
	var sprinting := _animation == &"run"
	Sfx.play(&"step", -9.0 if sprinting else -12.0)
	Vfx.dust(hero.global_position, 4 if sprinting else 2)


## Transparência da esquiva e piscar da invulnerabilidade pós-dano.
func _body_alpha() -> float:
	if _animation == &"dodge":
		return 0.6
	if hero.is_in_mercy() and fmod(_time, 0.12) < 0.06:
		return 0.35
	return 1.0


func _on_animation_requested(animation: StringName) -> void:
	# Folha sem animação de queda: usa a de pulo.
	if animation == &"fall" and not sheet.has_animation(animation):
		animation = &"jump"
	# Folha sem animação de pulo: usa a de andar.
	if animation == &"jump" and not sheet.has_animation(animation):
		animation = &"move"
	# Folha sem animação de corrida: usa a de andar, mais depressa.
	_time_scale = 1.0
	if animation == &"run" and not sheet.has_animation(animation):
		animation = &"move"
		_time_scale = RUN_FALLBACK_SPEED
	# Folha sem golpe no ar: usa o primeiro golpe do chão.
	if (animation == &"attack_air" or animation == &"attack_run") and not sheet.has_animation(animation):
		animation = &"attack_1"
	if not sheet.has_animation(animation):
		return
	hero.animated_steps = not sheet.steps(animation).is_empty()
	if animation != _animation or String(animation).begins_with("attack"):
		_animation_time = 0.0
	_animation = animation
	_last_frame = -1
	match animation:
		&"dodge":
			squash = Vector2(1.2, 0.8)
		&"hurt":
			squash = Vector2(0.8, 1.2)


func _on_attack_started(attack: AttackData) -> void:
	_attack = attack
	_animation_time = 0.0
	_last_swing = -1.0
	_impact_done = false
	_trail.clear()
	_trail.heavy = attack.heavy
	squash = Vector2(0.9, 1.08) if not attack.heavy else Vector2(0.82, 1.18)
