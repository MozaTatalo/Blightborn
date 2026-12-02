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
@export var gravity: float = 980.0
@export var max_fall_speed: float = 540.0
## Velocidade do pulo (px/s) para alcançar o herói numa plataforma.
@export var jump_speed: float = 400.0
## Espera (s) entre um pulo e outro.
@export var jump_cooldown: float = 1.1
## Distância (px em tela) em que se afasta de outros inimigos.
@export var separation_radius: float = 18.0

@export_group("Ataque")
## Distância horizontal (px) do alvo para começar o golpe.
@export var attack_range: float = 26.0
## Diferença de altura (px) em que ainda considera o alvo ao alcance do golpe.
@export var height_tolerance: float = 22.0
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

@export_group("Percepção")
## Distância (px) em que nota o herói. 0 = sempre sabe onde ele está (arena
## de ondas); nas salas do mundo cada um vigia o seu canto.
@export var aggro_range: float = 0.0
## Diferença de altura (px) em que ainda nota o herói.
@export var aggro_height: float = 84.0
## Desiste da perseguição quando o herói passa deste múltiplo das distâncias acima.
@export var leash_factor: float = 2.4
## Quanto ronda para cada lado de onde mora enquanto não nota ninguém (px).
@export var roam_radius: float = 0.0

@export_group("Dano recebido")
@export var stagger_time: float = 0.3
## Nunca é interrompido por golpe leve, nem fora do ataque (chefes).
@export var unflinching: bool = false
## Postura: depois de começar um ataque, golpes leves machucam mas não o
## interrompem; só golpe pesado quebra. Obriga o jogador a ler o aviso e
## esquivar em vez de esmagar o botão.
@export var poise_while_attacking: bool = true
@export var blood_color: Color = Color(0.20, 0.24, 0.08)

@export_group("Recompensa")
## Experiência que o herói ganha ao matar este inimigo.
@export var xp_reward: int = 10

@onready var state_machine: StateMachine = $StateMachine
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hitbox: Hitbox = $Hitbox

## Lado para onde está virado: (1, 0) direita ou (-1, 0) esquerda.
var facing: Vector2 = Vector2.LEFT
## Progresso da antecipação do golpe (0 a 1). O visual usa para telegrafar.
var windup_progress: float = 0.0
## Dados do último golpe recebido, lidos pelos estados Stagger e Dead.
var last_hit_direction: Vector2 = Vector2.ZERO
var last_hit_knockback: float = 0.0
var last_hit_heavy: bool = false
## Lado para o qual circula o alvo enquanto espera a vez (+1 ou -1).
var strafe_sign: float = 1.0
## Já notou o herói e está atrás dele (só importa com [member aggro_range]).
var alerted: bool = false
## Onde mora (posição global ao surgir): para onde volta ao desistir.
var home: Vector2 = Vector2.ZERO

var _target: Hero
var _jump_left: float = 0.0
var _drop_left: float = 0.0


func _ready() -> void:
	add_to_group(&"enemies")
	strafe_sign = 1.0 if randf() < 0.5 else -1.0
	hurtbox.hit_received.connect(_on_hit_received)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	hitbox.aim(facing)
	home = global_position


# --- Ajudantes usados pelos estados -----------------------------------------

## [code]true[/code] se existe um herói vivo para perseguir e, tendo
## [member aggro_range], se ele já foi notado e ainda não despistou.
func has_target() -> bool:
	if not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group(&"hero") as Hero
	if not is_instance_valid(_target) or _target.health.is_dead:
		alerted = false
		return false
	if aggro_range <= 0.0:
		return true
	var offset := to_target()
	var reach := leash_factor if alerted else 1.0
	alerted = absf(offset.x) <= aggro_range * reach and absf(offset.y) <= aggro_height * reach
	return alerted


## Vetor (em tela) até o alvo. Chame só se [method has_target].
func to_target() -> Vector2:
	return _target.global_position - global_position


## Posição (em tela) do alvo. Chame só se [method has_target].
func target_position() -> Vector2:
	return _target.global_position


## O alvo está pisando em algum lugar (não no meio de um pulo).
func target_grounded() -> bool:
	return _target.is_on_floor()


## Pula, se estiver no chão e o último pulo já tiver passado.
func try_jump() -> bool:
	if not is_on_floor() or _jump_left > 0.0:
		return false
	velocity.y = -jump_speed
	_jump_left = jump_cooldown
	return true


## Desce pela plataforma em que está pisando.
func drop_through() -> void:
	collision_mask &= ~SideView.PLATFORM_LAYER
	_drop_left = 0.3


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


## Velocidade para andar para o lado de [param screen_dir], mantendo a queda.
func velocity_toward(screen_dir: Vector2, speed: float) -> Vector2:
	return Vector2(SideView.run_speed(screen_dir, speed), velocity.y)


## Aplica a gravidade e move o corpo. Todo estado chama isto uma vez por
## quadro de física.
func step(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	move_and_slide()
	_jump_left = maxf(_jump_left - delta, 0.0)
	if _drop_left > 0.0:
		_drop_left -= delta
		if _drop_left <= 0.0:
			collision_mask |= SideView.PLATFORM_LAYER


func apply_friction(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, friction * delta)
	step(delta)


## Vira para o lado de [param screen_dir] (só o sinal de x importa).
func set_facing(screen_dir: Vector2) -> void:
	facing = SideView.side_of(screen_dir, facing)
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
	var holds_poise := not heavy and (unflinching or (poise_while_attacking \
		and state_machine.get_current_state_name() == &"Attack"))
	if not holds_poise:
		state_machine.transition_to(&"Stagger")


func _on_died() -> void:
	state_machine.transition_to(&"Dead")
	HeroProgress.grant_xp(xp_reward)
	died.emit(self)
