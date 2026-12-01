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
## Uma habilidade começou (a HUD mostra o nome; a suprema ganha entrada).
signal skill_started(skill: SkillData)
## Esquivou de um golpe no tempo certo.
signal perfect_dodge
signal died

## Ações de entrada das quatro habilidades, na ordem dos degraus.
const SKILL_ACTIONS: Array[StringName] = [&"skill_1", &"skill_2", &"skill_3", &"skill_4"]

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

@export_group("Mana")
## Mana ganha por ponto de dano causado com o combo básico.
@export var mana_per_damage: float = 0.45
## Mana ganha por ponto de dano recebido.
@export var mana_per_damage_taken: float = 0.3
@export var perfect_dodge_mana: float = 10.0

@onready var state_machine: StateMachine = $StateMachine
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hitbox: Hitbox = $Hitbox
@onready var input_buffer: InputBuffer = $InputBuffer
@onready var stamina: StaminaComponent = $StaminaComponent
@onready var mana: ManaComponent = $ManaComponent

## Ficha do herói (quem é, classes, talentos). Sem ficha definida, usa o
## herói escolhido no [code]Profile[/code].
var data: HeroData
## Classe em uso (arma, números de combate, combo, habilidades). Sem classe
## definida, usa a escolhida no [code]Profile[/code] para este herói.
var hero_class: ClassData
## Bônus de talentos e provisões (ver [HeroStats]).
var stats: HeroStats

## Direção (em tela, normalizada) para onde o herói está virado.
var facing: Vector2 = Vector2(0.0, 1.0)

## Golpe em execução (definido pelo estado Attack).
var current_attack: AttackData
## Já premiou a esquiva perfeita nesta esquiva (o estado Dodge zera).
var perfect_dodge_awarded: bool = false
## Dano não interrompe (habilidades do degrau III em diante ligam).
var unstoppable: bool = false

var _dodge_cooldown_left: float = 0.0
var _mercy_left: float = 0.0


func _enter_tree() -> void:
	# Antes dos filhos ficarem prontos: eles leem estes números no _ready.
	if data == null:
		data = HeroRoster.find(Profile.selected_hero)
	if hero_class == null:
		hero_class = data.find_class(Profile.selected_class(data.id))
	stats = HeroStats.compute(data)
	_apply_data()


func _ready() -> void:
	add_to_group(&"hero")
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	hitbox.hit_landed.connect(_on_hit_landed)
	hurtbox.hit_evaded.connect(_on_hit_evaded)
	stamina.denied.connect(func() -> void: Sfx.play(&"deny", -6.0))
	mana.denied.connect(func() -> void: Sfx.play(&"deny", -6.0))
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


## Solta os acertos próprios de [param attack] (projéteis, áreas), cada um
## no seu tempo. Vale para o combo de classes à distância e para as batidas
## das habilidades.
func release_strikes(attack: AttackData) -> void:
	for strike: SkillStrike in attack.strikes:
		if strike.delay <= 0.0:
			_spawn_strike(attack, strike)
		else:
			get_tree().create_timer(strike.delay, false, true).timeout.connect(_spawn_strike.bind(attack, strike))


## Habilidade no espaço [param index] (0 a 3), ou [code]null[/code].
func skill_at(index: int) -> SkillData:
	return hero_class.skills[index] if index < hero_class.skills.size() else null


## Um inimigo morreu (avisado por quem controla a luta).
func notify_kill() -> void:
	var heal := roundi(stats.value(&"heal_on_kill"))
	if heal > 0 and not health.is_dead:
		health.heal(heal)


## Passa a ficha e os bônus para os nós da cena.
func _apply_data() -> void:
	var c := hero_class
	combo = c.combo
	move_speed = c.move_speed
	dodge_stamina_cost = c.dodge_stamina_cost * (1.0 - stats.value(&"dodge_discount"))
	perfect_dodge_refund += stats.value(&"perfect_refund")
	hurt_mercy += stats.value(&"mercy")
	(get_node(^"Visual") as SheetVisual).sheet_path = c.sheet_path
	(get_node(^"HealthComponent") as HealthComponent).max_health = c.max_health + roundi(stats.value(&"max_health"))
	var stamina_node := get_node(^"StaminaComponent") as StaminaComponent
	stamina_node.max_stamina = c.max_stamina + stats.value(&"max_stamina")
	stamina_node.regen_per_second = c.stamina_regen
	(get_node(^"Hitbox") as Hitbox).reach = c.reach
	var hit_shape := get_node(^"Hitbox/Shape") as CollisionShape2D
	var circle := CircleShape2D.new()
	circle.radius = c.hit_radius
	hit_shape.shape = circle


func _spawn_strike(attack: AttackData, strike: SkillStrike) -> void:
	if health.is_dead:
		return
	var mult := 1.0 + stats.value(&"damage_mult") + (stats.value(&"heavy_mult") if strike.heavy else 0.0)
	var area := StrikeArea.spawn(self, strike, facing, roundi(strike.damage * mult),
		strike.knockback * (1.0 + stats.value(&"knockback_mult")), hero_class.trail_color)
	# Só o combo básico enche a mana; habilidade não se paga sozinha.
	var feeds_mana := attack in combo
	area.hit_landed.connect(_on_strike_landed.bind(area, feeds_mana))
	if strike.shape == SkillStrike.Shape.BOLT:
		Sfx.play(&"bolt", -5.0)


# --- Reações a componentes --------------------------------------------------

func _on_hit_landed(_hurtbox: Hurtbox) -> void:
	if current_attack == null:
		return
	GameFeel.hitstop(current_attack.hitstop)
	GameFeel.shake(current_attack.shake)
	Sfx.play(&"hit_heavy" if current_attack.heavy else &"hit")
	mana.gain(hitbox.damage * mana_per_damage)


func _on_strike_landed(_hurtbox: Hurtbox, area: StrikeArea, feeds_mana: bool) -> void:
	GameFeel.hitstop(area.strike.hitstop)
	GameFeel.shake(area.strike.shake)
	Sfx.play(&"hit_heavy" if area.strike.heavy else &"hit")
	if feeds_mana:
		mana.gain(area.damage * mana_per_damage)


func _on_hit_evaded(_hitbox: Hitbox) -> void:
	if perfect_dodge_awarded or state_machine.get_current_state_name() != &"Dodge":
		return
	perfect_dodge_awarded = true
	stamina.restore(perfect_dodge_refund)
	mana.gain(perfect_dodge_mana)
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
	mana.gain(amount * mana_per_damage_taken)
	_mercy_left = hurt_mercy
	hurtbox.set_invulnerable(&"mercy", true)
	if unstoppable:
		return
	state_machine.transition_to(&"Hurt", {"knockback_dir": knock_dir})


func _on_died() -> void:
	GameFeel.hitstop(0.35)
	GameFeel.shake(1.0)
	Sfx.play(&"hero_death")
	Vfx.stain(global_position, 9.0)
	state_machine.transition_to(&"Dead")
	died.emit()
