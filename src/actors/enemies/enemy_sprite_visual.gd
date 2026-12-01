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
## Cor doente da praga: pústulas, esporos e o rastro da garra.
const BLIGHT_GLOW := Color(0.8, 0.95, 0.35)
const CLAW_TRAIL := Color(0.85, 0.9, 0.5)

@export var enemy: Enemy

var _animation: StringName = &"spawn"
var _animation_time: float = 0.0
var _trail: WeaponTrail
var _glow: ActorGlow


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
	_trail = WeaponTrail.new()
	_trail.name = "ClawTrail"
	_trail.color = CLAW_TRAIL
	add_child(_trail)
	_glow = ActorGlow.new()
	_glow.name = "Glow"
	_glow.color = BLIGHT_GLOW
	_glow.weapon_color = DANGER
	_glow.radius = 11.0
	_glow.particles = ActorGlow.Particles.SPORES
	add_child(_glow)


func _process(delta: float) -> void:
	super(delta)
	_animation_time += delta
	show_frame(_animation, _current_frame(), enemy.facing)
	var tint := Color.WHITE.lerp(DANGER_TINT, enemy.windup_progress)
	tint.a = _alpha()
	body.modulate = tint
	_update_effects()


func _draw() -> void:
	_draw_telegraph()
	var rise := clampf(_animation_time / SPAWN_TIME, 0.2, 1.0) if _animation == &"spawn" else 1.0
	draw_shadow(10.0 * rise, 0.5 * _alpha())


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
	var top := -sheet.pivot.y * 0.72
	canvas.draw_rect(Rect2(-10, top, 20, 3), Color(0, 0, 0, 0.8))
	canvas.draw_rect(Rect2(-9, top + 1, 18.0 * ratio, 1), Color(0.7, 0.12, 0.1))


## Pústula acesa, garra que avermelha na antecipação e o rastro do golpe.
func _update_effects() -> void:
	if _glow == null or not sheet.has_marker(&"glow"):
		return
	var direction := IsoMath.direction_8(enemy.facing)
	var frame := _current_frame()
	_glow.enabled = _animation != &"dead" and _animation != &"spawn"
	_glow.glow_at = sheet.marker(&"glow", _animation, frame, direction)
	_glow.lit = sheet.marker_lit(&"glow", _animation, frame, direction)
	var tip := sheet.marker(&"weapon_tip", _animation, frame, direction)
	_glow.weapon_at = tip
	_glow.charge = 0.7 * enemy.windup_progress
	if _animation == &"strike" or (_animation == &"recover" and _animation_time < 0.08):
		_trail.add_sample(global_position + sheet.marker(&"weapon_base", _animation, frame, direction), global_position + tip)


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
	# O rastro começa de onde a garra estava no alto da antecipação.
	if animation == &"strike" and _trail != null and sheet.has_marker(&"weapon_tip"):
		var direction := IsoMath.direction_8(enemy.facing)
		var last := sheet.frame_count(&"windup") - 1
		_trail.clear()
		_trail.add_sample(global_position + sheet.marker(&"weapon_base", &"windup", last, direction),
				global_position + sheet.marker(&"weapon_tip", &"windup", last, direction))
	_animation = animation
	_animation_time = 0.0
	match animation:
		&"stagger":
			squash = Vector2(0.8, 1.2)
		&"strike":
			squash = Vector2(1.2, 0.85)
