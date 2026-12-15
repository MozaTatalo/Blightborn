extends SheetVisual
## Visual de inimigo com folha de sprites (um lado; o outro é espelhado).
##
## O mais importante continua sendo a leitura do ataque: na antecipação os
## braços sobem quadro a quadro conforme o aviso avança e o corpo brilha de
## leve em vermelho. Não há marca no chão.

const DANGER := Color(0.85, 0.12, 0.08)
const DANGER_TINT := Color(1.0, 0.55, 0.5)
## Aviso do cuspe: o corpo esverdeia em vez de avermelhar.
const ACID_TINT := Color(0.62, 1.0, 0.45)
## Aviso do tiro de osso (Vigia): o corpo clareia, cor de osso.
const BONE_TINT := Color(1.0, 0.95, 0.7)
## Animações que a folha pode não ter: toca esta outra no lugar.
## O cuspe ainda não tem desenho próprio: recua (o atordoado, ao contrário)
## e solta o corpo para a frente (o começo da recuperação).
const STAND_INS: Dictionary[StringName, StringName] = {
	&"spit_windup": &"stagger", &"spit_near": &"recover", &"spit_mid": &"recover", &"spit_far": &"recover",
}
## Quanto tempo o corpo fica no chão antes de começar a sumir, e a duração do sumiço.
const CORPSE_HOLD := 1.4
const CORPSE_FADE := 0.8
## Cor doente da praga: pústulas, esporos e o rastro da garra.
const BLIGHT_GLOW := Color(0.8, 0.95, 0.35)
const CLAW_TRAIL := Color(0.85, 0.9, 0.5)

@export var enemy: Enemy
## Efeitos (folhas do PixelLab VFX, ver docs/04_Sistemas/Padrao de Efeitos.md)
## que nascem quando uma animação começa: animação -> [id, deslocamento]
## (deslocamento a partir dos pés, olhando para a direita).
@export var animation_fx: Dictionary = {}
## Efeito repetido enquanto a animação [member trail_animation] está parada no
## último quadro (o monte de terra que corre embaixo do chão).
## O que ele chega arrastando pela corda (animação "drag") e arremessa na
## entrada: o morto do Coveiro. Vazio = nada.
@export var drag_texture: Texture2D
@export var trail_fx: StringName = &""
@export var trail_animation: StringName = &""
## Entrada pelo alto (o Carrasco pendurado na forca): o corpo fica
## [member spawn_lift] px acima do chão na espera ("lurk") e no começo do
## nascer, e cai entre as frações [member spawn_fall].x e .y do nascer.
@export var spawn_lift: float = 0.0
@export var spawn_fall: Vector2 = Vector2(0.3, 0.4)
const TRAIL_EVERY := 0.28
var _trail_wait: float = 0.0
var _lift: float = 0.0
var _dragged: DraggedBody
var _dragged_gone: bool = false

var _animation: StringName = &"spawn"
## Animação pedida pelo inimigo (a tocada pode ser uma substituta).
var _asked: StringName = &"spawn"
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
	_update_lift()
	var warning := DANGER_TINT
	# Quem laça (o Carrasco) ou joga terra com a pá (o Coveiro) avisa em
	# vermelho: só cuspe e tiro têm cor própria.
	if _asked == &"spit_windup" and enemy.pull_speed <= 0.0 and enemy.spits():
		warning = BONE_TINT if enemy.shoots_shards() else ACID_TINT
	var tint := Color.WHITE.lerp(warning, enemy.windup_progress)
	tint.a = _alpha()
	body.modulate = tint
	_update_effects()
	_update_trail(delta)
	_update_dragged()


## Altura do corpo acima do chão na entrada pelo alto; no pouso, poeira.
func _update_lift() -> void:
	if spawn_lift <= 0.0:
		return
	var lift := 0.0
	if _animation == &"lurk":
		lift = spawn_lift
	elif _animation == &"spawn":
		var fall := inverse_lerp(spawn_fall.x, spawn_fall.y, _animation_time / enemy.spawn_time)
		lift = spawn_lift * (1.0 - clampf(fall, 0.0, 1.0) ** 2)
	if _lift > 0.0 and lift <= 0.0 and _animation == &"spawn":
		Vfx.dust(global_position, 14)
		squash = Vector2(1.12, 0.88)
	_lift = lift
	body.position.y = FOOT_SINK - lift
	_grounded = _grounded and lift <= 0.0


func _update_trail(delta: float) -> void:
	if trail_fx == &"" or _animation != trail_animation:
		return
	if _current_frame() < sheet.frame_count(_animation) - 1:
		return
	_trail_wait -= delta
	if _trail_wait <= 0.0:
		_trail_wait = TRAIL_EVERY
		Vfx.sheet(trail_fx, global_position, -1.0 if facing_left else 1.0)


## O que ele arrasta e arremessa na entrada (o morto do Coveiro): segue
## atrás dele na animação "drag", sobe por cima da cabeça no começo da
## entrada e, no instante do arremesso, vira o [ThrownBody].
func _update_dragged() -> void:
	var hauling := _animation == &"drag" or (_animation == &"entrance" and not _dragged_gone)
	if not hauling or drag_texture == null:
		if _dragged != null:
			_dragged.queue_free()
			_dragged = null
		return
	if _dragged == null:
		_dragged = DraggedBody.new()
		_dragged.texture = drag_texture
		add_child(_dragged)
		move_child(_dragged, 0)
	var side := -1.0 if enemy.facing.x < 0.0 else 1.0
	var lift := 0.0
	if _animation == &"entrance":
		lift = clampf(_animation_time / maxf(enemy.entrance_time * enemy.entrance_throw, 0.01), 0.0, 1.0)
		if lift >= 1.0:
			_dragged_gone = true
			_dragged.queue_free()
			_dragged = null
			# No boneco do cliente o corpo que voa é só desenho; o de verdade
			# quem solta é o estado Spawn (servidor ou sala local).
			if enemy.puppet:
				ThrownBody.cast(enemy, true)
			return
	_dragged.place(side, lift)


func _play_animation_fx(animation: StringName) -> void:
	if not animation_fx.has(animation):
		return
	var entry: Array = animation_fx[animation]
	var side := -1.0 if enemy.facing.x < 0.0 else 1.0
	var offset: Vector2 = entry[1] if entry.size() > 1 else Vector2.ZERO
	Vfx.sheet(entry[0], global_position + Vector2(offset.x * side, offset.y), side)


## Barra de vida acima da cabeça (só depois de levar dano).
func _draw_overlay(canvas: CanvasItem) -> void:
	if _animation == &"dead" or _animation == &"spawn" or _animation == &"lurk" or _animation == &"entrance" or _animation == &"drag":
		return
	var ratio := float(enemy.health.current_health) / float(enemy.health.max_health)
	if ratio >= 1.0:
		return
	var top := -sheet.pivot.y * sheet.scale * 0.72
	canvas.draw_rect(Rect2(-10, top, 20, 3), Color(0, 0, 0, 0.8))
	canvas.draw_rect(Rect2(-9, top + 1, 18.0 * ratio, 1), Color(0.7, 0.12, 0.1))


## Pústula acesa, garra que avermelha na antecipação e o rastro do golpe.
func _update_effects() -> void:
	if _glow == null or not sheet.has_marker(&"glow"):
		return
	var frame := _current_frame()
	_glow.enabled = _animation != &"dead" and _animation != &"spawn"
	_glow.glow_at = marker_at(&"glow", _animation, frame)
	_glow.lit = sheet.marker_lit(&"glow", _animation, frame)
	var tip := marker_at(&"weapon_tip", _animation, frame)
	_glow.weapon_at = tip
	_glow.charge = 0.7 * enemy.windup_progress
	var role := _role(_animation)
	if role == &"strike" or (role == &"recover" and _animation_time < 0.08):
		_trail.add_sample(global_position + marker_at(&"weapon_base", _animation, frame), global_position + tip)


## Papel de uma animação própria de golpe (slam_windup -> windup), que
## decide como o quadro avança. As outras são o próprio nome.
static func _role(animation: StringName) -> StringName:
	for phase: StringName in [&"windup", &"strike", &"recover"]:
		if animation != &"spit_windup" and String(animation).ends_with("_" + phase):
			return phase
	return animation


func _current_frame() -> int:
	match _role(_animation):
		&"spawn":
			return sheet.frame_at_progress(_animation, _animation_time / enemy.spawn_time)
		&"entrance":
			return sheet.frame_at_progress(_animation, _animation_time / enemy.entrance_time)
		&"drag":
			return sheet.frame_at(_animation, _animation_time)
		&"windup":
			return sheet.frame_at_progress(_animation, enemy.windup_progress)
		&"getup":
			return sheet.frame_at_progress(_animation, _animation_time / enemy.getup_time)
		&"spit_windup":
			return sheet.frame_at_progress(_animation, enemy.windup_progress)
		&"recover":
			return sheet.frame_at_progress(_animation, _animation_time / enemy.attack_recovery)
		&"stagger":
			if _asked == &"spit_windup":
				# Substituta do cuspe: do corpo em pé até o recuo, conforme o aviso.
				return sheet.frame_at_progress(_animation, 1.0 - enemy.windup_progress)
			return sheet.frame_at_progress(_animation, _animation_time / enemy.stagger_time)
	return sheet.frame_at(_animation, _animation_time)


func _alpha() -> float:
	if _animation != &"dead":
		return 1.0
	return clampf(1.0 - (_animation_time - CORPSE_HOLD) / CORPSE_FADE, 0.0, 1.0)


func _on_animation_requested(animation: StringName) -> void:
	_asked = animation
	# Espera sem desenho próprio = escondido (o Coveiro atrás da torre).
	visible = not (animation == &"lurk" and not sheet.has_animation(&"lurk"))
	if not sheet.has_animation(animation):
		animation = STAND_INS.get(animation, animation)
	if not sheet.has_animation(animation):
		animation = _role(animation)  # golpe próprio sem desenho: o comum
	if not sheet.has_animation(animation):
		return
	# O rastro começa de onde a garra estava no alto da antecipação.
	if _role(animation) == &"strike" and _trail != null and sheet.has_marker(&"weapon_tip"):
		var last := sheet.frame_count(&"windup") - 1
		_trail.clear()
		_trail.add_sample(global_position + marker_at(&"weapon_base", &"windup", last),
				global_position + marker_at(&"weapon_tip", &"windup", last))
	_animation = animation
	_animation_time = 0.0
	_dragged_gone = _dragged_gone and animation == &"entrance"
	_play_animation_fx(animation)
	match animation:
		&"stagger":
			if _asked == &"stagger":
				squash = Vector2(0.8, 1.2)
		&"strike":
			squash = Vector2(1.2, 0.85)
