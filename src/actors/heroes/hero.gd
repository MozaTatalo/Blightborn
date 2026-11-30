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
## Um golpe do combo começou (o visual usa para animar a arma).
signal attack_started(attack: AttackData)
## Esquivou de um golpe no tempo certo.
signal perfect_dodge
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

@export var dodge_stamina_cost: float = 22.0
## Fôlego devolvido ao esquivar de um golpe no tempo certo.
@export var perfect_dodge_refund: float = 30.0

@export_group("Dano recebido")
## Duração do stagger ao levar dano.
@export var hurt_stun: float = 0.25
@export var hurt_knockback: float = 110.0
## Invulnerabilidade (s) depois de levar dano, para não ser preso num canto.
@export var hurt_mercy: float = 0.7

@export_group("Combate")
## Golpes do combo básico, em ordem.
@export var combo: Array[AttackData] = []

@onready var state_machine: StateMachine = $StateMachine
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hitbox: Hitbox = $Hitbox
@onready var input_buffer: InputBuffer = $InputBuffer
@onready var stamina: StaminaComponent = $StaminaComponent

## Ficha do herói (números de base, combo, talentos). Sem ficha definida,
## usa o herói escolhido no [code]Profile[/code].
var data: HeroData
## Bônus de talentos e provisões (ver [HeroStats]).
var stats: HeroStats

## Direção (em tela, normalizada) para onde o herói está virado.
var facing: Vector2 = Vector2(0.0, 1.0)

## Golpe em execução (definido pelo estado Attack).
var current_attack: AttackData
## Já premiou a esquiva perfeita nesta esquiva (o estado Dodge zera).
var perfect_dodge_awarded: bool = false

var _dodge_cooldown_left: float = 0.0
var _mercy_left: float = 0.0


func _enter_tree() -> void:
	# Antes dos filhos ficarem prontos: eles leem estes números no _ready.
	if data == null:
		data = HeroRoster.find(Profile.selected_hero)
	stats = HeroStats.compute(data)
	_apply_data()


func _ready() -> void:
	add_to_group(&"hero")
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	hitbox.hit_landed.connect(_on_hit_landed)
	hurtbox.hit_evaded.connect(_on_hit_evaded)
	stamina.denied.connect(func() -> void: Sfx.play(&"deny", -6.0))
	hitbox.aim(facing)


func _physics_process(delta: float) -> void:
	_dodge_cooldown_left = maxf(_dodge_cooldown_left - delta, 0.0)
	if _mercy_left > 0.0:
		_mercy_left -= delta
		if _mercy_left <= 0.0:
			hurtbox.set_invulnerable(&"mercy", false)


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


## Está na janela de invulnerabilidade pós-dano.
func is_in_mercy() -> bool:
	return _mercy_left > 0.0


func start_dodge_cooldown() -> void:
	_dodge_cooldown_left = dodge_cooldown


## Dano do golpe com os bônus do herói.
func attack_damage(attack: AttackData) -> int:
	var mult := 1.0 + stats.value(&"damage_mult")
	if attack.heavy:
		mult += stats.value(&"heavy_mult")
	return roundi(attack.damage * mult)


func attack_knockback(attack: AttackData) -> float:
	return attack.knockback * (1.0 + stats.value(&"knockback_mult"))


## Um inimigo morreu (avisado por quem controla a luta).
func notify_kill() -> void:
	var heal := roundi(stats.value(&"heal_on_kill"))
	if heal > 0 and not health.is_dead:
		health.heal(heal)


## Passa a ficha e os bônus para os nós da cena.
func _apply_data() -> void:
	combo = data.combo
	move_speed = data.move_speed
	dodge_stamina_cost = data.dodge_stamina_cost * (1.0 - stats.value(&"dodge_discount"))
	perfect_dodge_refund += stats.value(&"perfect_refund")
	hurt_mercy += stats.value(&"mercy")
	(get_node(^"Visual") as SheetVisual).sheet_path = data.sheet_path
	(get_node(^"HealthComponent") as HealthComponent).max_health = data.max_health + roundi(stats.value(&"max_health"))
	var stamina_node := get_node(^"StaminaComponent") as StaminaComponent
	stamina_node.max_stamina = data.max_stamina + stats.value(&"max_stamina")
	stamina_node.regen_per_second = data.stamina_regen
	(get_node(^"Hitbox") as Hitbox).reach = data.reach
	var hit_shape := get_node(^"Hitbox/Shape") as CollisionShape2D
	var circle := CircleShape2D.new()
	circle.radius = data.hit_radius
	hit_shape.shape = circle


# --- Reações a componentes --------------------------------------------------

func _on_hit_landed(_hurtbox: Hurtbox) -> void:
	if current_attack == null:
		return
	GameFeel.hitstop(current_attack.hitstop)
	GameFeel.shake(current_attack.shake)
	Sfx.play(&"hit_heavy" if current_attack.heavy else &"hit")


func _on_hit_evaded(_hitbox: Hitbox) -> void:
	if perfect_dodge_awarded or state_machine.get_current_state_name() != &"Dodge":
		return
	perfect_dodge_awarded = true
	stamina.restore(perfect_dodge_refund)
	GameFeel.hitstop(0.07)
	Sfx.play(&"evade", -4.0)
	Vfx.ring(global_position, Color(0.75, 0.9, 1.0), 26.0)
	perfect_dodge.emit()


func _on_damaged(amount: int, source: Node) -> void:
	var knock_dir := Vector2.ZERO
	if source is Node2D:
		knock_dir = ((source as Node2D).global_position.direction_to(global_position))
	GameFeel.hitstop(0.1)
	GameFeel.shake(0.55)
	Sfx.play(&"hurt")
	Vfx.blood(global_position + Vector2(0, -12), knock_dir, 10)
	Vfx.damage_number(global_position, amount, Color(0.95, 0.25, 0.2), true)
	if health.is_dead:
		return  # _on_died cuida do resto.
	_mercy_left = hurt_mercy
	hurtbox.set_invulnerable(&"mercy", true)
	state_machine.transition_to(&"Hurt", {"knockback_dir": knock_dir})


func _on_died() -> void:
	GameFeel.hitstop(0.35)
	GameFeel.shake(1.0)
	Sfx.play(&"hero_death")
	Vfx.stain(global_position, 9.0)
	state_machine.transition_to(&"Dead")
	died.emit()
