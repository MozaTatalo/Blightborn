class_name Enemy
extends CharacterBody2D
## Inimigo corpo a corpo básico.
##
## Mesmo desenho do [Hero]: orquestrador fino, comportamento nos estados da
## [StateMachine] (Spawn, Idle, Chase, Attack, Stagger, Dead), dano nos
## componentes, visual escutando [signal animation_requested]. Variações de
## inimigo trocam os números exportados ou os estados.

signal animation_requested(animation: StringName)
signal died(enemy: Enemy)

@export_group("Movimento")
@export var move_speed: float = 46.0
@export var acceleration: float = 420.0
@export var friction: float = 650.0
## Distância (px em tela) em que se afasta de outros inimigos.
@export var separation_radius: float = 18.0

@export_group("Ataque")
## Distância (px em tela) do alvo para começar o golpe.
@export var attack_range: float = 24.0
@export var attack_damage: int = 12
## Antecipação: é o aviso para o jogador. Nunca zerar.
@export var attack_windup: float = 0.55
@export var attack_active: float = 0.12
## Recuperação: janela de punição do jogador.
@export var attack_recovery: float = 0.75
@export var attack_lunge: float = 130.0
@export var attack_knockback: float = 120.0
## Quantos inimigos podem atacar ao mesmo tempo (os outros cercam e esperam).
@export var max_simultaneous_attackers: int = 2

@export_group("Dano recebido")
@export var stagger_time: float = 0.3
## Postura: depois de começar um ataque, golpes leves machucam mas não o
## interrompem; só golpe pesado quebra. Obriga o jogador a ler o aviso e
## esquivar em vez de esmagar o botão.
@export var poise_while_attacking: bool = true
@export var blood_color: Color = Color(0.20, 0.24, 0.08)

@onready var state_machine: StateMachine = $StateMachine
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hitbox: Hitbox = $Hitbox

## Direção (em tela, normalizada) para onde está virado.
var facing: Vector2 = Vector2.DOWN
## Progresso da antecipação do golpe (0 a 1). O visual usa para telegrafar.
var windup_progress: float = 0.0
## Dados do último golpe recebido, lidos pelos estados Stagger e Dead.
var last_hit_direction: Vector2 = Vector2.ZERO
var last_hit_knockback: float = 0.0
var last_hit_heavy: bool = false
## Lado para o qual circula o alvo enquanto espera a vez (+1 ou -1).
var strafe_sign: float = 1.0

var _target: Hero
var _map: ArenaMap


func _ready() -> void:
	add_to_group(&"enemies")
	strafe_sign = 1.0 if randf() < 0.5 else -1.0
	hurtbox.hit_received.connect(_on_hit_received)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	hitbox.aim(facing)


# --- Ajudantes usados pelos estados -----------------------------------------

## [code]true[/code] se existe um herói vivo para perseguir.
func has_target() -> bool:
	if not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group(&"hero") as Hero
	return is_instance_valid(_target) and not _target.health.is_dead


## Vetor (em tela) até o alvo. Chame só se [method has_target].
func to_target() -> Vector2:
	return _target.global_position - global_position


## Direção (em tela) para andar até o alvo. Com um mapa na cena, contorna
## paredes; sem mapa, vai em linha reta. Chame só se [method has_target].
func direction_to_target() -> Vector2:
	if not is_instance_valid(_map):
		_map = get_tree().get_first_node_in_group(&"arena_map") as ArenaMap
	if _map:
		return _map.steer(global_position, _target.global_position)
	return to_target().normalized()


## Empurrão (em tela) para longe de inimigos próximos, para não empilhar.
func separation() -> Vector2:
	var push := Vector2.ZERO
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var other := node as Enemy
		if other == null or other == self:
			continue
		var away := global_position - other.global_position
		var distance := away.length()
		if distance < separation_radius and distance > 0.01:
			push += away / distance * (1.0 - distance / separation_radius)
	return push


## Há vaga para atacar agora? Limita quantos atacam juntos.
func can_start_attack() -> bool:
	return get_tree().get_nodes_in_group(&"enemy_attacking").size() < max_simultaneous_attackers


func velocity_toward(screen_dir: Vector2, speed: float) -> Vector2:
	return IsoMath.screen_dir_to_velocity(screen_dir, speed)


func apply_friction(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	move_and_slide()


func set_facing(screen_dir: Vector2) -> void:
	if screen_dir.is_zero_approx():
		return
	facing = screen_dir.normalized()
	hitbox.aim(facing)


func play_animation(animation: StringName) -> void:
	animation_requested.emit(animation)


# --- Reações a componentes --------------------------------------------------

func _on_hit_received(source_hitbox: Hitbox) -> void:
	last_hit_knockback = source_hitbox.knockback
	last_hit_heavy = source_hitbox.heavy
	var source := source_hitbox.get_attacker() as Node2D
	last_hit_direction = source.global_position.direction_to(global_position) if source else Vector2.ZERO
	if source_hitbox.affliction != &"":
		Affliction.apply(self, health, source_hitbox.affliction)


func _on_damaged(amount: int, source: Node) -> void:
	if source is Affliction:
		# Sangramento e queimadura corroem sem interromper nem empurrar.
		Vfx.damage_number(global_position, amount, (source as Affliction).color())
		return
	var chest := global_position + Vector2(0, -12)
	var heavy := last_hit_heavy
	Vfx.sparks(chest, last_hit_direction, 8 if heavy else 4)
	Vfx.blood(chest, last_hit_direction, 12 if heavy else 6, blood_color)
	Vfx.damage_number(global_position, amount, Color(0.93, 0.88, 0.74), heavy)
	if health.is_dead:
		return
	var holds_poise := poise_while_attacking and not heavy \
		and state_machine.get_current_state_name() == &"Attack"
	if not holds_poise:
		state_machine.transition_to(&"Stagger")


func _on_died() -> void:
	state_machine.transition_to(&"Dead")
	died.emit(self)
