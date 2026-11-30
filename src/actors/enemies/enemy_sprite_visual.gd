extends SheetVisual
## Visual de inimigo com folha de sprites (8 direções).
##
## O mais importante continua sendo a leitura do ataque: na antecipação os
## braços sobem quadro a quadro conforme o aviso avança, o corpo avermelha e
## a marca vermelha cresce no chão onde o golpe vai cair.
## Vermelho no chão = perigo, sempre.

const DANGER := Color(0.85, 0.12, 0.08)
const DANGER_TINT := Color(1.0, 0.55, 0.5)
## Quanto tempo o corpo fica no chão antes de começar a sumir, e a duração do sumiço.
const CORPSE_HOLD := 1.4
const CORPSE_FADE := 0.8
const SPAWN_TIME := 0.8

@export var enemy: Enemy

var _animation: StringName = &"spawn"
var _animation_time: float = 0.0


func _ready() -> void:
	super()
	squash_recovery = 10.0
	if enemy == null:
		enemy = owner as Enemy
	enemy.animation_requested.connect(_on_animation_requested)
	# Filhos ficam prontos antes do pai: espera o inimigo resolver seus nós.
	if not enemy.is_node_ready():
		await enemy.ready
	enemy.health.damaged.connect(func(_amount: int, _source: Node) -> void: flash())


func _process(delta: float) -> void:
	super(delta)
	_animation_time += delta
	show_frame(_animation, _current_frame(), enemy.facing)
	var tint := Color.WHITE.lerp(DANGER_TINT, enemy.windup_progress)
	tint.a = _alpha()
	body.modulate = tint


func _draw() -> void:
	_draw_telegraph()
	var rise := clampf(_animation_time / SPAWN_TIME, 0.2, 1.0) if _animation == &"spawn" else 1.0
	draw_shadow(8.0 * rise, 0.5 * _alpha())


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
	draw_set_transform(Vector2.ZERO)


## Barra de vida acima da cabeça (só depois de levar dano).
func _draw_overlay(canvas: CanvasItem) -> void:
	if _animation == &"dead" or _animation == &"spawn":
		return
	var ratio := float(enemy.health.current_health) / float(enemy.health.max_health)
	if ratio >= 1.0:
		return
	canvas.draw_rect(Rect2(-8, -38, 16, 3), Color(0, 0, 0, 0.8))
	canvas.draw_rect(Rect2(-7, -37, 14.0 * ratio, 1), Color(0.7, 0.12, 0.1))


func _current_frame() -> int:
	match _animation:
		&"spawn":
			return sheet.frame_at_progress(_animation, _animation_time / SPAWN_TIME)
		&"windup":
			return sheet.frame_at_progress(_animation, enemy.windup_progress)
		&"recover":
			return sheet.frame_at_progress(_animation, _animation_time / enemy.attack_recovery)
		&"stagger":
			return sheet.frame_at_progress(_animation, _animation_time / enemy.stagger_time)
	return sheet.frame_at(_animation, _animation_time)


func _alpha() -> float:
	if _animation != &"dead":
		return 1.0
	return clampf(1.0 - (_animation_time - CORPSE_HOLD) / CORPSE_FADE, 0.0, 1.0)


func _on_animation_requested(animation: StringName) -> void:
	if not sheet.has_animation(animation):
		return
	_animation = animation
	_animation_time = 0.0
	match animation:
		&"stagger":
			squash = Vector2(0.8, 1.2)
		&"strike":
			squash = Vector2(1.2, 0.85)
