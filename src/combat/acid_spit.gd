class_name AcidSpit
extends Node2D
## Cuspe ácido de um inimigo: uma gota que sobe e cai em arco. Acerta o
## primeiro que tocar (uma vez) ou estoura no chão.
##
## O arco é um de três fixos ([constant ARCS]), escolhido pela distância do
## alvo quando a mira travou. Fixos de propósito: o jogador aprende a ler, e
## no online o cliente desenha a mesma gota só com o nome da animação
## ([constant ANIMATIONS]), sem pacote próprio.

## Velocidade de saída (px/s, olhando para a direita) de cada arco. Em chão
## plano a gota desce pela altura do corpo de quem está a 51-112, 87-157 e
## 136-218 px de quem cospe (e cai no chão a uns 97, 142 e 203).
const ARCS: Array[Vector2] = [Vector2(105.0, -150.0), Vector2(150.0, -170.0), Vector2(210.0, -185.0)]
## Distância (px) até onde vale cada arco, menos o último.
const ARC_LIMITS: Array[float] = [100.0, 146.0]
## Animação do inimigo que anuncia cada arco.
const ANIMATIONS: Array[StringName] = [&"spit_near", &"spit_mid", &"spit_far"]
const GRAVITY := 520.0
## De onde sai, relativo aos pés de quem cospe (olhando para a direita).
const MOUTH := Vector2(14.0, -44.0)
const RADIUS := 5.0
const LIFE := 2.5
## Depois de estourar, o nó ainda vive este tempo (s): o servidor julga o
## acerto com atraso e precisa do golpe de pé.
const LINGER := 1.5
const HERO_HURTBOX := 8
const ENEMY_HURTBOX := 16
const ACID := Color(0.66, 0.86, 0.22)
const ACID_DARK := Color(0.27, 0.36, 0.1)
const DROP: Texture2D = preload("res://assets/vfx/acid_spit.png")
const DROP_FRAMES := 4
const SPLASH: Texture2D = preload("res://assets/vfx/acid_splash.png")
const SPLASH_FRAMES := 6
const SPLASH_TIME := 0.3

var velocity: Vector2 = Vector2.ZERO
var _hitbox: Hitbox
var _owner_enemy: Enemy
var _age: float = 0.0
var _popped: bool = false
var _pop_age: float = 0.0
var _trail: float = 0.0
## Estourou no chão (mostra a poça) e não em alguém.
var _on_ground: bool = false


## Arco (índice de [constant ARCS]) para um alvo a [param distance] px.
static func arc_for(distance: float) -> int:
	for index: int in ARC_LIMITS.size():
		if distance <= ARC_LIMITS[index]:
			return index
	return ARC_LIMITS.size()


## Cospe a gota de [param from] no arco [param arc]. [param cosmetic]: só o
## desenho, sem acertar ninguém (boneco de um inimigo que vive no servidor).
static func spawn(from: Enemy, arc: int, damage: int, knockback: float, cosmetic: bool = false) -> AcidSpit:
	var layer := Scope.first(from, &"vfx_layer")
	var parent: Node = layer if layer != null else from.get_parent()
	var side := -1.0 if from.facing.x < 0.0 else 1.0
	var spit := AcidSpit.new()
	spit._owner_enemy = from
	spit.velocity = Vector2(ARCS[arc].x * side, ARCS[arc].y)
	var hitbox := Hitbox.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	hitbox.add_child(shape)
	hitbox.attacker = from
	hitbox.collision_layer = 0
	hitbox.collision_mask = HERO_HURTBOX | ENEMY_HURTBOX
	spit._hitbox = hitbox
	spit.add_child(hitbox)
	parent.add_child(spit)
	spit.global_position = from.global_position + Vector2(MOUTH.x * side, MOUTH.y)
	hitbox.position = Vector2.ZERO
	if not cosmetic:
		hitbox.activate(damage, knockback)
	# A gota estoura em quem tocar, valendo ou não o dano.
	var sensor := Area2D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = hitbox.collision_mask
	sensor.monitorable = false
	var sensor_shape := CollisionShape2D.new()
	sensor_shape.shape = circle
	sensor.add_child(sensor_shape)
	spit.add_child(sensor)
	sensor.area_entered.connect(spit._on_touched)
	# Quem cuspiu sumiu: a gota some junto (o golpe é dele).
	from.tree_exiting.connect(spit.queue_free)
	return spit


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	z_index = 5


func _physics_process(delta: float) -> void:
	_age += delta
	if _popped:
		_pop_age += delta
		if _pop_age >= LINGER:
			queue_free()
		queue_redraw()
		return
	velocity.y += GRAVITY * delta
	var step := velocity * delta
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + step, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit:
		global_position = hit["position"]
		_pop(true)
		return
	global_position += step
	_trail -= delta
	if _trail <= 0.0:
		_trail = 0.07
		Vfx.blood(global_position, -velocity.normalized(), 1, ACID_DARK)
	if _age >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if _popped:
		if _on_ground and _pop_age < SPLASH_TIME:
			var frame := mini(int(_pop_age / SPLASH_TIME * SPLASH_FRAMES), SPLASH_FRAMES - 1)
			var cell := Vector2(SPLASH.get_width() / float(SPLASH_FRAMES), SPLASH.get_height())
			draw_texture_rect_region(SPLASH, Rect2(Vector2(-cell.x * 0.5, -cell.y + 2.0).round(), cell),
				Rect2(frame * cell.x, 0.0, cell.x, cell.y))
		return
	var size := Vector2(DROP.get_width() / float(DROP_FRAMES), DROP.get_height())
	var index := int(_age * 12.0) % DROP_FRAMES
	# A gota aponta para onde voa.
	draw_set_transform(Vector2.ZERO, velocity.angle())
	draw_texture_rect_region(DROP, Rect2(-size * 0.5, size), Rect2(index * size.x, 0.0, size.x, size.y))
	draw_set_transform(Vector2.ZERO)


func _on_touched(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if _popped or hurtbox == null or hurtbox.owner == _owner_enemy:
		return
	var struck := hurtbox.owner as Enemy
	if struck != null and is_instance_valid(_owner_enemy) and struck.faction == _owner_enemy.faction:
		return
	_pop(false)


## Estoura: no chão deixa a poça; em alguém, só os respingos.
func _pop(on_ground: bool) -> void:
	_popped = true
	_on_ground = on_ground
	_pop_age = 0.0
	velocity = Vector2.ZERO
	# O golpe fica ligado mais um passo para o toque valer, e depois desliga.
	get_tree().create_timer(0.05, false, true).timeout.connect(_hitbox.deactivate)
	Vfx.blood(global_position, Vector2.UP, 8, ACID)
	if on_ground:
		Vfx.stain(global_position, randf_range(5.0, 7.0), ACID_DARK)
	queue_redraw()
