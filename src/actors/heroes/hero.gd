class_name Hero
extends CharacterBody2D
## Herói jogável.
##
## Jogo de plataforma em visão lateral: anda para os lados, pula e cai com
## gravidade ([method step] é o único lugar que move o corpo).
##
## O Hero é um orquestrador fino: guarda parâmetros e expõe ajudantes. O
## comportamento (andar, atacar, esquivar...) vive nos estados filhos da
## [StateMachine] e o dano vive nos componentes. Heróis específicos (com
## talentos e combos próprios) devem herdar esta cena ou trocar os dados.

## Pedido de animação. Quem desenha o herói (placeholder hoje, sprites amanhã)
## escuta este sinal; o herói não conhece a parte visual. O lado para onde
## ele olha está em [member facing].
signal animation_requested(animation: StringName)
## Um golpe do combo começou (o visual usa para animar a arma).
signal attack_started(attack: AttackData)
## Uma habilidade começou (a HUD mostra o nome; a suprema ganha entrada).
signal skill_started(skill: SkillData)
## Esquivou de um golpe no tempo certo.
signal perfect_dodge
## O herói subiu para [param level] (a HUD anuncia).
signal leveled_up(level: int)
signal died

## Ações de entrada das quatro habilidades, na ordem dos degraus.
const SKILL_ACTIONS: Array[StringName] = [&"skill_1", &"skill_2", &"skill_3", &"skill_4"]

@export_group("Movimento")
## Velocidade andando (px/s).
@export var move_speed: float = 105.0
@export var acceleration: float = 900.0
@export var friction: float = 1100.0
## Quanto a corrida (dois toques na direção) multiplica [member move_speed].
@export_range(1.0, 3.0, 0.05) var sprint_multiplier: float = 1.65

@export_group("Pulo")
## Velocidade inicial do pulo (px/s). Com a gravidade padrão sobe ~70 px.
@export var jump_speed: float = 372.0
@export var gravity: float = 980.0
@export var max_fall_speed: float = 540.0
## Soltar o botão cedo corta a subida para esta fração (pulo curto).
@export_range(0.0, 1.0, 0.05) var jump_cut: float = 0.45
## Tempo (s) depois de sair da beirada em que ainda dá para pular.
@export var coyote_time: float = 0.1
## Fração da aceleração enquanto está no ar.
@export_range(0.0, 1.0, 0.05) var air_control: float = 0.8
## Tempo (s) atravessando a plataforma ao descer por ela.
@export var drop_time: float = 0.25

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
@onready var double_tap: DoubleTap = $DoubleTap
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

## Lado para onde o herói está virado: (1, 0) direita ou (-1, 0) esquerda.
## Golpes e habilidades saem sempre para esse lado.
var facing: Vector2 = Vector2.RIGHT

## Golpe em execução (definido pelo estado Attack).
var current_attack: AttackData
## A animação em uso marca os passos nos quadros (ver [method ActorSheet.steps]):
## quem toca o som do passo é o visual, não o relógio do estado de andar.
## Segundos em que o visual ainda deixa vultos para trás (avanço de habilidade).
var afterimage_time: float = 0.0
## Treino: habilidades não entram em recarga.
var free_skills: bool = false
var animated_steps: bool = false
## Já premiou a esquiva perfeita nesta esquiva (o estado Dodge zera).
var perfect_dodge_awarded: bool = false
## Dano não interrompe (habilidades do degrau III em diante ligam).
var unstoppable: bool = false

var _dodge_cooldown_left: float = 0.0
## Lado da corrida em curso (-1, +1) ou 0 se está só andando.
var _sprint_side: int = 0
## Recarga (s) que falta para cada habilidade, na ordem das casas.
var _skill_cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _mercy_left: float = 0.0
## Números da cena antes dos bônus (esquiva perfeita, piedade, esquiva, mana),
## para poder reaplicar a árvore sem somar duas vezes.
var _tuning: Array[float] = []
var _coyote_left: float = 0.0
## Pulos no ar que ainda restam (nó Pulo Duplo); volta ao tocar o chão.
var _air_jumps_left: int = 0
var _drop_left: float = 0.0


func _enter_tree() -> void:
	# Antes dos filhos ficarem prontos: eles leem estes números no _ready.
	if data == null:
		data = HeroRoster.find(Profile.selected_hero)
	if hero_class == null:
		hero_class = data.find_class(Profile.selected_class(data.id))
	_tuning = [perfect_dodge_refund, hurt_mercy, dodge_speed, perfect_dodge_mana]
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
	double_tap.tapped.connect(func(side: int) -> void: _sprint_side = side)
	HeroProgress.leveled_up.connect(_on_leveled_up)
	HeroProgress.tree_changed.connect(_on_tree_changed)
	if RunRecord.in_run:
		mana.gain(stats.value(&"start_mana") * SkillData.TIER_COST[0])


func _physics_process(delta: float) -> void:
	# A corrida dura enquanto a direção dos dois toques continuar apertada.
	if _sprint_side != 0 and signf(get_move_input().x) != float(_sprint_side):
		_sprint_side = 0
	_dodge_cooldown_left = maxf(_dodge_cooldown_left - delta, 0.0)
	for index: int in _skill_cooldowns.size():
		_skill_cooldowns[index] = maxf(_skill_cooldowns[index] - delta, 0.0)
	if _drop_left > 0.0:
		_drop_left -= delta
		if _drop_left <= 0.0:
			collision_mask |= SideView.PLATFORM_LAYER
	if _mercy_left > 0.0:
		_mercy_left -= delta
		if _mercy_left <= 0.0:
			hurtbox.set_invulnerable(&"mercy", false)


# --- Ajudantes usados pelos estados -----------------------------------------

## Direção de movimento pedida pelo jogador: só esquerda/direita.
func get_move_input() -> Vector2:
	return Vector2(Input.get_axis(&"move_left", &"move_right"), 0.0)


## Lado para onde mirar o golpe: o do movimento pedido. Pode ser zero
## (mantém o [member facing] atual).
func get_attack_aim() -> Vector2:
	return get_move_input()


## [code]true[/code] enquanto o herói corre (dois toques na direção, segurando).
func is_sprinting() -> bool:
	return _sprint_side != 0


## Velocidade para andar para o lado de [param screen_dir] a [param speed],
## mantendo a queda ou a subida em que o herói já está.
func velocity_toward(screen_dir: Vector2, speed: float) -> Vector2:
	return Vector2(SideView.run_speed(screen_dir, speed), velocity.y)


## Aplica a gravidade e move o corpo. Todo estado chama isto uma vez por
## quadro de física. [param with_gravity] falso = voo reto (esquiva).
func step(delta: float, with_gravity: bool = true) -> void:
	if with_gravity:
		velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	move_and_slide()
	_coyote_left = coyote_time if is_on_floor() else maxf(_coyote_left - delta, 0.0)
	if is_on_floor():
		_air_jumps_left = roundi(stats.value(&"double_jump"))


## Desacelera para os lados até parar e move.
func apply_friction(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, friction * delta)
	step(delta)


## Acelera para os lados até a velocidade pedida pelo direcional e move.
## No ar o controle é mais frouxo.
func run(delta: float) -> void:
	var target := SideView.run_speed(get_move_input(), move_speed * (sprint_multiplier if is_sprinting() else 1.0))
	var rate := acceleration * (1.0 if is_on_floor() else air_control)
	velocity.x = move_toward(velocity.x, target, rate * delta)
	step(delta)


## Dá para pular agora? No chão, logo depois de sair de uma beirada ou, com
## o Pulo Duplo, uma vez no ar.
func can_jump() -> bool:
	return is_on_floor() or _coyote_left > 0.0 or _air_jumps_left > 0


func jump() -> void:
	var from_air := not is_on_floor() and _coyote_left <= 0.0
	if from_air:
		_air_jumps_left -= 1
		Vfx.ring(global_position, Color(0.8, 0.85, 0.9, 0.7), 12.0)
	velocity.y = -jump_speed
	_coyote_left = 0.0
	Sfx.play(&"dodge", -10.0, 1.5 if from_air else 1.3)
	Vfx.dust(global_position, 3)


## Soltou o botão no meio da subida: pulo curto.
func cut_jump() -> void:
	velocity.y = maxf(velocity.y, -jump_speed * jump_cut)


## Desce pela plataforma em que está pisando (não faz nada no chão firme).
func drop_through() -> void:
	collision_mask &= ~SideView.PLATFORM_LAYER
	_drop_left = drop_time


## Vira para o lado de [param screen_dir]. Direção só de profundidade (ou
## zero) não muda o lado.
func set_facing(screen_dir: Vector2) -> void:
	facing = SideView.side_of(screen_dir, facing)
	hitbox.aim(facing)


func play_animation(animation: StringName) -> void:
	animation_requested.emit(animation)


func can_dodge() -> bool:
	return _dodge_cooldown_left <= 0.0


## Está na janela de invulnerabilidade pós-dano.
func is_in_mercy() -> bool:
	return _mercy_left > 0.0


func start_dodge_cooldown() -> void:
	_dodge_cooldown_left = dodge_cooldown * (1.0 - stats.value(&"dodge_haste"))


## Dano do golpe com os bônus do herói. [param bonus_stat] é a chave do
## bônus do jeito como o golpe saiu (correndo, no ar), se houver.
func attack_damage(attack: AttackData, bonus_stat: StringName = &"") -> int:
	var mult := 1.0 + stats.value(&"damage_mult") + stats.value(bonus_stat)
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


## Habilidade no espaço [param index] (0 a 3), já no nível que o jogador
## comprou, ou [code]null[/code].
func skill_at(index: int) -> SkillData:
	if index >= hero_class.skills.size():
		return null
	var skill := hero_class.skills[index]
	return skill.at_level(Profile.skill_level(data.id, hero_class.id, skill))


## Segundos que faltam para a habilidade da casa [param index] recarregar.
func skill_cooldown_left(index: int) -> float:
	return _skill_cooldowns[index] if index < _skill_cooldowns.size() else 0.0


## A habilidade da casa [param index] pode sair agora: recarregada e com mana.
func skill_ready(index: int) -> bool:
	var skill := skill_at(index)
	return skill != null and skill_cooldown_left(index) <= 0.0 and mana.can_afford(skill.mana_cost())


## Começa a contar a recarga da habilidade da casa [param index].
func start_skill_cooldown(index: int) -> void:
	var skill := skill_at(index)
	if skill != null and index < _skill_cooldowns.size() and not free_skills:
		_skill_cooldowns[index] = skill.cooldown() * (1.0 - stats.value(&"cooldown_discount"))


## Um inimigo morreu (avisado por quem controla a luta).
func notify_kill() -> void:
	var heal := roundi(stats.value(&"heal_on_kill"))
	if heal > 0 and not health.is_dead:
		health.heal(heal)


## Passa a ficha e os bônus para os nós da cena.
func _apply_data() -> void:
	var c := hero_class
	combo = _build_combo(c)
	move_speed = c.move_speed
	dodge_stamina_cost = c.dodge_stamina_cost * (1.0 - stats.value(&"dodge_discount"))
	perfect_dodge_refund = _tuning[0] + stats.value(&"perfect_refund")
	hurt_mercy = _tuning[1] + stats.value(&"mercy")
	dodge_speed = _tuning[2] * (1.0 + stats.value(&"dodge_reach"))
	perfect_dodge_mana = _tuning[3] + stats.value(&"perfect_mana")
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


## O combo da classe com os nós da árvore: o giro final (se liberado) e os
## golpes mais rápidos. Copia os golpes; a ficha da classe não muda.
func _build_combo(source: ClassData) -> Array[AttackData]:
	var attacks: Array[AttackData] = []
	attacks.append_array(source.combo)
	if stats.value(&"combo_finisher") > 0.0:
		attacks.append_array(source.combo_finishers)
	var pace := 1.0 - stats.value(&"attack_speed")
	if is_equal_approx(pace, 1.0):
		return attacks
	for index: int in attacks.size():
		var quick := attacks[index].duplicate() as AttackData
		quick.strikes = attacks[index].strikes
		quick.windup *= pace
		quick.recovery *= pace
		attacks[index] = quick
	return attacks


func _spawn_strike(attack: AttackData, strike: SkillStrike) -> void:
	if health.is_dead:
		return
	var mult := 1.0 + stats.value(&"damage_mult") + (stats.value(&"heavy_mult") if strike.heavy else 0.0)
	if attack not in combo:
		mult += stats.value(&"skill_mult")
	var area := StrikeArea.spawn(self, strike, facing, roundi(strike.damage * mult),
		strike.knockback * (1.0 + stats.value(&"knockback_mult")), hero_class.trail_color)
	# Só o combo básico enche a mana; habilidade não se paga sozinha.
	var feeds_mana := attack in combo
	area.hit_landed.connect(_on_strike_landed.bind(area, feeds_mana))
	if strike.shape == SkillStrike.Shape.BOLT:
		Sfx.play(&"bolt", -5.0)


func _gain_mana(amount: float) -> void:
	mana.gain(amount * (1.0 + stats.value(&"mana_gain")))


# --- Reações a componentes --------------------------------------------------

## A árvore mudou com o herói em cena (na santa): os bônus valem na hora.
func _on_tree_changed(hero_id: StringName) -> void:
	if hero_id != data.id or health.is_dead:
		return
	var missing := health.max_health - health.current_health
	stats = HeroStats.compute(data)
	_apply_data()
	health.current_health = maxi(health.max_health - missing, 1)


func _on_leveled_up(hero_id: StringName, level: int) -> void:
	if hero_id != data.id or health.is_dead:
		return
	Sfx.play(&"bell", -4.0, 1.25)
	Vfx.ring(global_position + Vector2(0, -14), data.glow_color, 40.0)
	Vfx.embers(global_position + Vector2(0, -14), 14)
	leveled_up.emit(level)


func _on_hit_landed(_hurtbox: Hurtbox) -> void:
	if current_attack == null:
		return
	GameFeel.hitstop(current_attack.hitstop)
	GameFeel.shake(current_attack.shake)
	Sfx.play(&"hit_heavy" if current_attack.heavy else &"hit")
	_gain_mana(hitbox.damage * mana_per_damage)


func _on_strike_landed(_hurtbox: Hurtbox, area: StrikeArea, feeds_mana: bool) -> void:
	GameFeel.hitstop(area.strike.hitstop)
	GameFeel.shake(area.strike.shake)
	Sfx.play(&"hit_heavy" if area.strike.heavy else &"hit")
	if feeds_mana:
		_gain_mana(area.damage * mana_per_damage)


func _on_hit_evaded(_hitbox: Hitbox) -> void:
	if perfect_dodge_awarded or state_machine.get_current_state_name() != &"Dodge":
		return
	perfect_dodge_awarded = true
	stamina.restore(perfect_dodge_refund)
	_gain_mana(perfect_dodge_mana)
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
	_gain_mana(amount * mana_per_damage_taken)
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
