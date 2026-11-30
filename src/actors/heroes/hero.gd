class_name Hero
extends CharacterBody2D
## Herói jogável.
##
## O Hero é um orquestrador fino: guarda parâmetros e expõe ajudantes. O
## comportamento (andar, atacar, esquivar...) vive nos estados filhos da
## [StateMachine] e o dano vive nos componentes. Heróis específicos (com
## talentos e combos próprios) devem herdar esta cena ou trocar os dados.

## Pedido de animação. Quem desenha o herói (placeholder hoje, sprites amanhã)
## escuta este sinal; o herói não conhece a parte visual.
## [param direction] segue [method IsoMath.direction_8].
signal animation_requested(animation: StringName, direction: int)
signal died

@export_group("Movimento")
## Velocidade no chão (px/s). Na tela a horizontal fica ~1,41x maior (iso 2:1).
@export var move_speed: float = 70.0
@export var acceleration: float = 900.0
@export var friction: float = 1100.0

@export_group("Esquiva")
@export var dodge_speed: float = 190.0
@export var dodge_duration: float = 0.22
@export var dodge_cooldown: float = 0.45

@export_group("Dano recebido")
## Duração do stagger ao levar dano.
@export var hurt_stun: float = 0.25
@export var hurt_knockback: float = 110.0

@export_group("Combate")
## Golpes do combo básico, em ordem.
@export var combo: Array[AttackData] = []

@onready var state_machine: StateMachine = $StateMachine
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hitbox: Hitbox = $Hitbox
@onready var input_buffer: InputBuffer = $InputBuffer

## Direção (em tela, normalizada) para onde o herói está virado.
var facing: Vector2 = Vector2(0.0, 1.0)

var _dodge_cooldown_left: float = 0.0


func _ready() -> void:
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	hitbox.aim(facing)


func _physics_process(delta: float) -> void:
	_dodge_cooldown_left = maxf(_dodge_cooldown_left - delta, 0.0)


# --- Ajudantes usados pelos estados -----------------------------------------

## Direção de movimento pedida pelo jogador, em tela.
func get_move_input() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


## Direção (em tela) para onde mirar o golpe. Ataque no clique do mouse mira
## no cursor; no teclado/controle, na direção do movimento. Pode ser zero
## (mantém o [member facing] atual).
func get_attack_aim() -> Vector2:
	if input_buffer.was_last_press_from_mouse(&"attack"):
		return global_position.direction_to(get_global_mouse_position())
	return get_move_input()


## Velocidade em tela para andar em [param screen_dir] a [param speed] no chão.
func velocity_toward(screen_dir: Vector2, speed: float) -> Vector2:
	return IsoMath.screen_dir_to_velocity(screen_dir, speed)


## Desacelera até parar e move.
func apply_friction(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	move_and_slide()


func set_facing(screen_dir: Vector2) -> void:
	if screen_dir.is_zero_approx():
		return
	facing = screen_dir.normalized()
	hitbox.aim(facing)


func play_animation(animation: StringName) -> void:
	animation_requested.emit(animation, IsoMath.direction_8(facing))


func can_dodge() -> bool:
	return _dodge_cooldown_left <= 0.0


func start_dodge_cooldown() -> void:
	_dodge_cooldown_left = dodge_cooldown


# --- Reações a componentes --------------------------------------------------

func _on_damaged(_amount: int, source: Node) -> void:
	if health.is_dead:
		return  # _on_died cuida disso.
	var knock_dir := Vector2.ZERO
	if source is Node2D:
		knock_dir = ((source as Node2D).global_position.direction_to(global_position))
	state_machine.transition_to(&"Hurt", {"knockback_dir": knock_dir})


func _on_died() -> void:
	state_machine.transition_to(&"Dead")
	died.emit()
