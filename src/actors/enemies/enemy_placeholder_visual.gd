extends Node2D
## Visual provisório de inimigo, desenhado e animado em código.
##
## O mais importante aqui é a leitura do ataque: na antecipação o corpo recua,
## avermelha e uma marca vermelha cresce no chão onde o golpe vai cair.
## Vermelho no chão = perigo, sempre.

const ROT := Color(0.38, 0.42, 0.30)
const ROT_DARK := Color(0.22, 0.25, 0.19)
const RAGS := Color(0.24, 0.20, 0.18)
const EYES := Color(0.95, 0.85, 0.35)
const DANGER := Color(0.85, 0.12, 0.08)

@export var enemy: Enemy

var _animation: StringName = &"spawn"
var _time: float = 0.0
var _animation_time: float = 0.0
var _squash: Vector2 = Vector2.ONE
var _flash: float = 0.0


func _ready() -> void:
	if enemy == null:
		enemy = owner as Enemy
	enemy.animation_requested.connect(_on_animation_requested)
	_time = randf() * 10.0
	# Filhos ficam prontos antes do pai: espera o inimigo resolver seus nós.
	if not enemy.is_node_ready():
		await enemy.ready
	enemy.health.damaged.connect(func(_amount: int, _source: Node) -> void: _flash = 1.0)


func _process(delta: float) -> void:
	_time += delta
	_animation_time += delta
	_flash = maxf(_flash - delta / 0.12, 0.0)
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-10.0 * delta))
	queue_redraw()


func _draw() -> void:
	var alpha := 1.0
	var rise := 1.0
	var rotation_fall := 0.0
	var lean := 0.0
	var bob := 0.0
	match _animation:
		&"spawn":
			rise = clampf(_animation_time / 0.7, 0.05, 1.0)
		&"chase":
			bob = absf(sin(_time * 9.0)) * -1.5
			lean = enemy.facing.x * 0.12
		&"windup":
			lean = -enemy.facing.x * 0.3 * enemy.windup_progress
			bob = -2.0 * enemy.windup_progress
		&"strike":
			lean = enemy.facing.x * 0.4
		&"recover":
			lean = enemy.facing.x * 0.25
			bob = 1.0
		&"dead":
			var fall := clampf(_animation_time / 0.4, 0.0, 1.0)
			rotation_fall = fall * PI * 0.5 * (1.0 if enemy.last_hit_direction.x >= 0.0 else -1.0)
			alpha = clampf((2.2 - _animation_time) / 0.8, 0.0, 1.0)

	_draw_telegraph()

	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 8.0 * rise, Color(0, 0, 0, 0.5 * alpha))

	draw_set_transform(Vector2(0.0, roundf(bob)), lean + rotation_fall, _squash * Vector2(1.0, rise))
	_draw_body(alpha)

	if _animation != &"dead" and _animation != &"spawn":
		_draw_health_bar()


## Marca vermelha no chão, onde o golpe vai cair. Cresce com a antecipação.
func _draw_telegraph() -> void:
	var progress := enemy.windup_progress
	if progress <= 0.0:
		return
	var reach := enemy.hitbox.reach + 10.0
	var center := Vector2(enemy.facing.x, enemy.facing.y * 0.7) * reach * 0.8
	draw_set_transform(center, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 15.0, Color(DANGER, 0.12 + 0.1 * progress))
	draw_circle(Vector2.ZERO, 15.0 * progress, Color(DANGER, 0.3 + 0.25 * progress))
	draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 20, Color(DANGER, 0.8), 1.0)


func _draw_body(alpha: float) -> void:
	var facing_x := 1.0 if enemy.facing.x >= 0.0 else -1.0
	var danger := enemy.windup_progress
	var stride := sin(_time * 9.0) * 2.0 if _animation == &"chase" else 0.0
	# Pernas tortas.
	draw_rect(Rect2(-4.0 + stride * 0.5, -7, 2, 7), _tint(ROT_DARK, alpha))
	draw_rect(Rect2(2.0 - stride * 0.5, -7, 2, 7), _tint(ROT_DARK, alpha))
	# Tronco curvado e trapos.
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-5, -19), Vector2(5, -20), Vector2(4, -6), Vector2(-4, -6),
		]),
		_tint(ROT.lerp(DANGER, danger * 0.45), alpha),
	)
	draw_rect(Rect2(-4, -11, 8, 5), _tint(RAGS, alpha))
	# Braços: pendem ao andar, erguem na antecipação, esticam no golpe.
	var arm_end := Vector2(facing_x * 7.0, -8.0)
	if _animation == &"windup":
		arm_end = Vector2(-facing_x * 3.0, -18.0).lerp(Vector2(-facing_x * 5.0, -30.0), danger)
	elif _animation == &"strike":
		arm_end = Vector2(enemy.facing.x * 15.0, -13.0 + enemy.facing.y * 6.0)
	elif _animation == &"recover":
		arm_end = Vector2(facing_x * 9.0, -3.0)
	draw_line(Vector2(facing_x * 3.0, -17.0), arm_end, _tint(ROT_DARK, alpha), 2.0)
	draw_line(Vector2(-facing_x * 3.0, -17.0), Vector2(-facing_x * 5.0, -8.0 + stride), _tint(ROT_DARK, alpha), 2.0)
	# Cabeça caída para frente e olhos acesos.
	draw_rect(Rect2(-3.0 + facing_x * 2.0, -25, 6, 6), _tint(ROT, alpha))
	if enemy.facing.y > -0.5 and _animation != &"dead":
		var eye := EYES.lerp(DANGER.lightened(0.3), danger)
		draw_rect(Rect2(-2.0 + facing_x * 3.0, -23, 1, 1), Color(eye, alpha))
		draw_rect(Rect2(1.0 + facing_x * 2.0, -23, 1, 1), Color(eye, alpha))


func _draw_health_bar() -> void:
	var ratio := float(enemy.health.current_health) / float(enemy.health.max_health)
	if ratio >= 1.0:
		return
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-8, -33, 16, 3), Color(0, 0, 0, 0.8))
	draw_rect(Rect2(-7, -32, 14.0 * ratio, 1), Color(0.7, 0.12, 0.1))


func _tint(color: Color, alpha: float) -> Color:
	var out := color.lerp(Color.WHITE, _flash)
	out.a = alpha
	return out


func _on_animation_requested(animation: StringName) -> void:
	_animation = animation
	_animation_time = 0.0
	match animation:
		&"stagger":
			_squash = Vector2(0.7, 1.3)
		&"strike":
			_squash = Vector2(1.35, 0.75)
		&"dead":
			_squash = Vector2(1.3, 0.7)
