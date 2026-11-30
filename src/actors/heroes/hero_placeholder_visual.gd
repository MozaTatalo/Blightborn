extends Node2D
## Visual provisório do herói, desenhado em código até existirem sprites.
##
## Escuta [signal Hero.animation_requested] como um AnimatedSprite2D faria:
## trocar por sprites reais é substituir este nó, sem mexer no Hero.

const COLORS := {
	&"idle": Color(0.62, 0.58, 0.52),
	&"move": Color(0.70, 0.66, 0.58),
	&"dodge": Color(0.35, 0.45, 0.55, 0.6),
	&"hurt": Color(0.85, 0.25, 0.20),
	&"dead": Color(0.25, 0.20, 0.20),
}
const ATTACK_COLOR := Color(0.85, 0.75, 0.45)

@export var hero: Hero

var _color: Color = COLORS[&"idle"]
var _attacking: bool = false


func _ready() -> void:
	if hero == null:
		hero = owner as Hero
	hero.animation_requested.connect(_on_animation_requested)


func _process(_delta: float) -> void:
	queue_redraw()  # Mantém o indicador de direção atualizado.


func _draw() -> void:
	# Sombra iso (elipse 2:1) e corpo.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(-4, -22, 8, 22), _color)
	draw_rect(Rect2(-3, -28, 6, 6), _color.lightened(0.15))
	# Direção: seta no chão e "arma" apontando para onde o herói olha.
	var dir := hero.facing
	var side := Vector2(-dir.y, dir.x)
	var tip := dir * 16.0
	draw_colored_polygon(
		PackedVector2Array([tip, dir * 10.0 + side * 3.0, dir * 10.0 - side * 3.0]),
		Color(0.8, 0.15, 0.15),
	)
	var hand := Vector2(0, -12)
	draw_line(hand, hand + dir * 14.0, Color(0.85, 0.85, 0.8), 2.0)
	# Durante o golpe, mostra a área atingida.
	if _attacking:
		draw_circle(hero.hitbox.position + Vector2(0, -6), 9.0, Color(1.0, 0.9, 0.6, 0.35))


func _on_animation_requested(animation: StringName, _direction: int) -> void:
	_attacking = not COLORS.has(animation)
	_color = COLORS.get(animation, ATTACK_COLOR)
