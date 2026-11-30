extends SheetVisual
## Visual do herói com folha de sprites (8 direções).
##
## Escuta os sinais do [Hero]; o herói não sabe que este nó existe. A
## jogabilidade manda no tempo: os quadros dos golpes seguem as fases do
## [AttackData] (antecipação, ativo, recuperação) e a esquiva segue a duração
## dela, então mexer nos números do combate não desalinha a animação.

const SLASH := Color(1.0, 0.93, 0.75)
const GHOST := Color(0.55, 0.68, 0.80)
const AIM := Color(0.75, 0.15, 0.12, 0.55)
const GHOST_INTERVAL := 0.035
const GHOST_LIFE := 0.25

@export var hero: Hero

var _animation: StringName = &"idle"
var _time: float = 0.0
## Tempo desde o início da animação atual.
var _animation_time: float = 0.0
var _attack: AttackData
var _swing_side: float = 1.0
var _ghosts: Array[Dictionary] = []  # { "at": Vector2 (global), "region": Rect2, "life": float }
var _ghost_timer: float = 0.0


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


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	_animation_time += delta
	show_frame(_animation, _current_frame(), hero.facing)
	body.modulate.a = _body_alpha()

	if _animation == &"dodge":
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = GHOST_INTERVAL
			_ghosts.append({"at": global_position, "region": body.region_rect, "life": 1.0})
	for ghost: Dictionary in _ghosts:
		ghost["life"] = float(ghost["life"]) - delta / GHOST_LIFE
	_ghosts = _ghosts.filter(func(ghost: Dictionary) -> bool: return float(ghost["life"]) > 0.0)


func _draw() -> void:
	# Rastro da esquiva: cópias do quadro, esfriando.
	for ghost: Dictionary in _ghosts:
		var at: Vector2 = (ghost["at"] as Vector2) - global_position - sheet.pivot
		draw_texture_rect_region(sheet.texture, Rect2(at, sheet.frame_size), ghost["region"], Color(GHOST, 0.45 * float(ghost["life"])))
	draw_shadow(8.0)
	if _animation == &"dead":
		return
	# Indicador discreto de para onde o golpe vai sair.
	var dir := hero.facing
	var side := Vector2(-dir.y, dir.x)
	var ground_dir := Vector2(dir.x, dir.y * 0.6)
	var ground_side := Vector2(side.x, side.y * 0.6)
	draw_colored_polygon(
		PackedVector2Array([ground_dir * 16.0, ground_dir * 12.0 + ground_side * 3.0, ground_dir * 12.0 - ground_side * 3.0]),
		AIM,
	)


## Arco luminoso durante a fase ativa do golpe (e um pouco depois).
func _draw_overlay(canvas: CanvasItem) -> void:
	if not _is_attacking():
		return
	var since_active := _animation_time - _attack.windup
	var linger := _attack.active + 0.1
	if since_active < 0.0 or since_active > linger:
		return
	var progress := clampf(since_active / _attack.active, 0.0, 1.0)
	var fade := 1.0 - clampf((since_active - _attack.active) / 0.1, 0.0, 1.0)
	var base := hero.facing.angle()
	var half_arc := 1.5 if _attack.heavy else 1.15
	var from := base - half_arc * _swing_side
	var to := lerpf(from, base + half_arc * _swing_side, progress)
	var radius := 26.0 if _attack.heavy else 22.0
	canvas.draw_set_transform(Vector2(hero.facing.x * 3.0, -14.0), 0.0, Vector2(1.0, 0.7))
	canvas.draw_arc(Vector2.ZERO, radius, from, to, 14, Color(SLASH, 0.9 * fade), 3.0 if _attack.heavy else 2.0)
	canvas.draw_arc(Vector2.ZERO, radius - 3.0, from, to, 14, Color(SLASH, 0.35 * fade), 3.0)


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
	var durations: Array[float] = [_attack.windup, _attack.active, _attack.recovery]
	var time := _animation_time
	var first := 0
	for phase: int in 3:
		var frames := int(counts[phase])
		if time < durations[phase] or phase == 2:
			var progress := time / maxf(durations[phase], 0.001)
			return first + clampi(int(progress * frames), 0, frames - 1)
		time -= durations[phase]
		first += frames
	return first


## Transparência da esquiva e piscar da invulnerabilidade pós-dano.
func _body_alpha() -> float:
	if _animation == &"dodge":
		return 0.6
	if hero.is_in_mercy() and fmod(_time, 0.12) < 0.06:
		return 0.35
	return 1.0


func _on_animation_requested(animation: StringName, _direction: int) -> void:
	if not sheet.has_animation(animation):
		return
	if animation != _animation or String(animation).begins_with("attack"):
		_animation_time = 0.0
	_animation = animation
	match animation:
		&"dodge":
			squash = Vector2(1.2, 0.8)
		&"hurt":
			squash = Vector2(0.8, 1.2)


func _on_attack_started(attack: AttackData) -> void:
	_attack = attack
	_animation_time = 0.0
	# O arco acompanha o sprite: 1º golpe da direita para a esquerda, 2º volta.
	_swing_side = 1.0 if attack.animation == &"attack_2" else -1.0
	squash = Vector2(0.9, 1.08) if not attack.heavy else Vector2(0.82, 1.18)
