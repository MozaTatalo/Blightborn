extends Node2D
## Visual provisório do herói, desenhado e animado em código até existirem
## sprites.
##
## Escuta os sinais do [Hero] como um AnimatedSprite2D faria: trocar por
## sprites reais é substituir este nó, sem mexer no Hero. Toda a "animação"
## aqui é procedural: esmaga/estica, balanço ao andar, arco da lâmina, rastro
## da esquiva e clarão ao levar dano.

const CLOAK := Color(0.27, 0.24, 0.27)
const CLOAK_DARK := Color(0.17, 0.15, 0.18)
const SKIN := Color(0.72, 0.64, 0.56)
const SCARF := Color(0.50, 0.11, 0.10)
const STEEL := Color(0.78, 0.80, 0.82)
const SLASH := Color(1.0, 0.93, 0.75)
const GHOST := Color(0.55, 0.68, 0.80)

@export var hero: Hero

var _animation: StringName = &"idle"
var _time: float = 0.0
## Tempo desde o início da animação atual.
var _animation_time: float = 0.0
var _squash: Vector2 = Vector2.ONE
var _flash: float = 0.0
var _attack: AttackData
var _swing_side: float = 1.0
var _ghosts: Array[Dictionary] = []  # { "at": Vector2 (global), "life": float }
var _ghost_timer: float = 0.0


func _ready() -> void:
	if hero == null:
		hero = owner as Hero
	hero.animation_requested.connect(_on_animation_requested)
	hero.attack_started.connect(_on_attack_started)
	# Filhos ficam prontos antes do pai: espera o herói resolver seus nós.
	if not hero.is_node_ready():
		await hero.ready
	hero.health.damaged.connect(_on_damaged)


func _process(delta: float) -> void:
	_time += delta
	_animation_time += delta
	_flash = maxf(_flash - delta / 0.12, 0.0)
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-12.0 * delta))

	if _animation == &"dodge":
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.035
			_ghosts.append({"at": global_position, "life": 1.0})
	for ghost: Dictionary in _ghosts:
		ghost["life"] = float(ghost["life"]) - delta / 0.25
	_ghosts = _ghosts.filter(func(ghost: Dictionary) -> bool: return float(ghost["life"]) > 0.0)
	queue_redraw()


func _draw() -> void:
	# Rastro da esquiva.
	for ghost: Dictionary in _ghosts:
		var offset: Vector2 = (ghost["at"] as Vector2) - global_position
		draw_set_transform(offset)
		_draw_silhouette(Color(GHOST, 0.4 * float(ghost["life"])))

	# Sombra iso (elipse 2:1).
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.5))

	if _animation == &"dead":
		_draw_dead()
		return

	# Indicador discreto de direção no chão.
	var dir := hero.facing
	var side := Vector2(-dir.y, dir.x)
	var ground_dir := Vector2(dir.x, dir.y * 0.6)
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(
		PackedVector2Array([
			ground_dir * 15.0,
			ground_dir * 11.0 + Vector2(side.x, side.y * 0.6) * 3.0,
			ground_dir * 11.0 - Vector2(side.x, side.y * 0.6) * 3.0,
		]),
		Color(0.75, 0.15, 0.12, 0.7),
	)

	var weapon_behind := dir.y < -0.2
	var bob := 0.0
	var lean := 0.0
	if _animation == &"move":
		bob = absf(sin(_time * 14.0)) * -1.5
		lean = dir.x * 0.08
	elif _animation == &"idle":
		bob = sin(_time * 2.5) * 0.6
	elif _animation == &"hurt":
		lean = -dir.x * 0.25

	draw_set_transform(Vector2(0.0, roundf(bob)), lean, _squash)
	if weapon_behind:
		_draw_weapon()
	_draw_body()
	if not weapon_behind:
		_draw_weapon()


# --- Partes -------------------------------------------------------------------

func _draw_body() -> void:
	var facing_x := 1.0 if hero.facing.x >= 0.0 else -1.0
	var walking := _animation == &"move"
	var stride := sin(_time * 14.0) * 2.0 if walking else 0.0
	# Pernas.
	draw_rect(Rect2(-3.0 + stride * 0.5, -6, 2, 6), _tint(CLOAK_DARK))
	draw_rect(Rect2(1.0 - stride * 0.5, -6, 2, 6), _tint(CLOAK_DARK))
	# Manto: trapézio com a barra balançando.
	var sway := sin(_time * (10.0 if walking else 2.0)) * (1.5 if walking else 0.5)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-4, -21), Vector2(4, -21),
			Vector2(6.0 + sway, -5), Vector2(-6.0 + sway, -5),
		]),
		_tint(CLOAK),
	)
	draw_rect(Rect2(-1, -20, 2, 15), _tint(CLOAK_DARK))
	# Cachecol (cor de identificação) e ponta ao vento.
	draw_rect(Rect2(-4, -22, 8, 2), _tint(SCARF))
	draw_rect(Rect2(-5.0 * facing_x - 1.0, -21.0 + sway * 0.5, 2, 5), _tint(SCARF))
	# Capuz e rosto.
	draw_rect(Rect2(-4, -29, 8, 8), _tint(CLOAK_DARK))
	draw_rect(Rect2(-3, -30, 6, 2), _tint(CLOAK_DARK))
	if hero.facing.y > -0.5:
		draw_rect(Rect2(-2.0 + facing_x, -27, 4, 4), _tint(SKIN))
		draw_rect(Rect2(-1.0 + facing_x * 2.0, -26, 1, 1), _tint(Color.BLACK))


func _draw_weapon() -> void:
	var hand := Vector2(hero.facing.x * 3.0, -13.0)
	var angle := _weapon_angle()
	var blade_dir := Vector2.from_angle(angle)
	blade_dir.y *= 0.75
	var length := 15.0 if _attack == null or not _attack.heavy or not _is_attacking() else 18.0
	draw_line(hand - blade_dir * 2.0, hand + blade_dir * 3.0, _tint(CLOAK_DARK), 3.0)
	draw_line(hand + blade_dir * 3.0, hand + blade_dir * length, _tint(STEEL), 2.0)
	_draw_slash(hand)


## Arco luminoso durante a fase ativa do golpe (e um pouco depois).
func _draw_slash(center: Vector2) -> void:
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
	var radius := 24.0 if _attack.heavy else 20.0
	draw_set_transform(center, 0.0, Vector2(1.0, 0.7))
	draw_arc(Vector2.ZERO, radius, from, to, 14, Color(SLASH, 0.9 * fade), 3.0 if _attack.heavy else 2.0)
	draw_arc(Vector2.ZERO, radius - 3.0, from, to, 14, Color(SLASH, 0.35 * fade), 3.0)


func _draw_silhouette(color: Color) -> void:
	draw_colored_polygon(
		PackedVector2Array([Vector2(-4, -21), Vector2(4, -21), Vector2(6, -5), Vector2(-6, -5)]), color
	)
	draw_rect(Rect2(-4, -30, 8, 9), color)
	draw_rect(Rect2(-3, -6, 6, 6), color)


func _draw_dead() -> void:
	# Tomba para o lado e fica no chão.
	var fall := clampf(_animation_time / 0.45, 0.0, 1.0)
	fall = 1.0 - pow(1.0 - fall, 2.0)
	var side := 1.0 if hero.facing.x >= 0.0 else -1.0
	draw_set_transform(Vector2.ZERO, fall * PI * 0.5 * -side, Vector2(1.0, lerpf(1.0, 0.7, fall)))
	_draw_body()


# --- Auxiliares ----------------------------------------------------------------

func _is_attacking() -> bool:
	return _attack != null and String(_animation).begins_with("attack")


## Ângulo da lâmina: recua na antecipação, varre na fase ativa, assenta depois.
func _weapon_angle() -> float:
	var base := hero.facing.angle()
	if not _is_attacking():
		return base + 0.9  # descansando, apontada para baixo/lado
	var half_arc := 1.5 if _attack.heavy else 1.15
	var back := base - (half_arc + 0.5) * _swing_side
	var front := base + half_arc * _swing_side
	var t := _animation_time
	if t < _attack.windup:
		return lerp_angle(base + 0.9, back, t / _attack.windup)
	t -= _attack.windup
	if t < _attack.active:
		return lerp_angle(back, front, t / _attack.active)
	return front


## Aplica clarão de dano, piscar pós-dano e transparência da esquiva.
func _tint(color: Color) -> Color:
	var out := color.lerp(Color.WHITE, _flash)
	if _animation == &"dodge":
		out.a = 0.55
	elif hero.is_in_mercy() and fmod(_time, 0.12) < 0.06:
		out.a = 0.35
	return out


func _on_animation_requested(animation: StringName, _direction: int) -> void:
	if animation != _animation or String(animation).begins_with("attack"):
		_animation_time = 0.0
	_animation = animation
	match animation:
		&"dodge":
			_squash = Vector2(1.3, 0.7)
		&"hurt":
			_squash = Vector2(0.75, 1.25)


func _on_attack_started(attack: AttackData) -> void:
	_attack = attack
	_animation_time = 0.0
	_swing_side = -_swing_side
	_squash = Vector2(0.85, 1.12) if not attack.heavy else Vector2(0.75, 1.25)


func _on_damaged(_amount: int, _source: Node) -> void:
	_flash = 1.0
