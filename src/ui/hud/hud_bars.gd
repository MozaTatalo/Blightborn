extends Control
## Barras de vida e fôlego do herói (canto superior esquerdo).
##
## A vida perdida fica um instante em claro antes de escoar ("barra fantasma"):
## mostra o tamanho do golpe que acabou de entrar.

const FRAME := Color(0.04, 0.03, 0.03, 0.9)
const HEALTH := Color(0.62, 0.08, 0.08)
const HEALTH_GHOST := Color(0.9, 0.82, 0.7)
const STAMINA := Color(0.62, 0.66, 0.30)
const STAMINA_EMPTY := Color(0.5, 0.2, 0.15)
const GHOST_DELAY := 0.45

@export var hero: Hero
@export var health_size: Vector2 = Vector2(110, 7)
@export var stamina_size: Vector2 = Vector2(84, 4)

var _ghost_ratio: float = 1.0
var _ghost_wait: float = 0.0
var _shake: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if hero:
		hero.health.damaged.connect(_on_damaged)


func _process(delta: float) -> void:
	if hero == null:
		return
	_shake = maxf(_shake - delta * 5.0, 0.0)
	var ratio := _health_ratio()
	if _ghost_wait > 0.0:
		_ghost_wait -= delta
	elif _ghost_ratio > ratio:
		_ghost_ratio = maxf(_ghost_ratio - delta * 0.6, ratio)
	_ghost_ratio = maxf(_ghost_ratio, ratio)
	queue_redraw()


func _draw() -> void:
	if hero == null:
		return
	var origin := Vector2(8, 8) + Vector2(randf_range(-2, 2), randf_range(-2, 2)).round() * _shake
	var ratio := _health_ratio()
	draw_rect(Rect2(origin - Vector2.ONE, health_size + Vector2(2, 2)), FRAME)
	draw_rect(Rect2(origin, Vector2(health_size.x * _ghost_ratio, health_size.y)), HEALTH_GHOST)
	var health_color := HEALTH
	if ratio < 0.35:
		health_color = HEALTH.lightened(0.25 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0)))
	draw_rect(Rect2(origin, Vector2(health_size.x * ratio, health_size.y)), health_color)
	draw_rect(Rect2(origin, Vector2(health_size.x * ratio, 1)), health_color.lightened(0.3))

	var stamina_origin := origin + Vector2(0, health_size.y + 3)
	var stamina_ratio := hero.stamina.current / hero.stamina.max_stamina
	draw_rect(Rect2(stamina_origin - Vector2.ONE, stamina_size + Vector2(2, 2)), FRAME)
	if stamina_ratio <= 0.0:
		draw_rect(Rect2(stamina_origin, stamina_size), Color(STAMINA_EMPTY, 0.6))
	draw_rect(Rect2(stamina_origin, Vector2(stamina_size.x * stamina_ratio, stamina_size.y)), STAMINA)


func _health_ratio() -> float:
	return float(hero.health.current_health) / float(hero.health.max_health)


func _on_damaged(_amount: int, _source: Node) -> void:
	_ghost_wait = GHOST_DELAY
	_shake = 1.0
