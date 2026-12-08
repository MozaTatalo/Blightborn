class_name AcidSpit
extends Node2D
## Cuspe ácido de um inimigo: uma gota que sobe e cai em arco. Acerta o
## primeiro que tocar (uma vez) ou estoura no chão.
##
## O arco é calculado até onde o alvo estava quando a mira travou
## ([method aim_at]): longe, perto, mais alto ou mais baixo. Não persegue: quem
## sai do lugar depois da mira travar escapa. No online a velocidade de saída
## viaja no retrato do inimigo ([member Enemy.spit_aim]) e o cliente desenha a
## mesma gota.

## Animação do inimigo ao cuspir.
const ANIMATION := &"spit_mid"
## Tempo de voo (s): base, mais um tanto por px de distância, e limites.
const FLIGHT_BASE := 0.4
const FLIGHT_PER_PX := 0.003
const FLIGHT_LIMITS := Vector2(0.45, 1.1)
## Teto da velocidade de saída (px/s) para os lados e para cima.
const MAX_SPEED := Vector2(440.0, 500.0)
## Altura (px) do corpo do alvo em que a gota mira, a partir dos pés.
const AIM_HEIGHT := 26.0
const GRAVITY := 520.0
## De onde sai, relativo aos pés de quem cospe (olhando para a direita).
const MOUTH := Vector2(14.0, -44.0)
const RADIUS := 5.0
const LIFE := 6.0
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
## Tamanho da gota (1 = a da Carcaça).
var _size: float = 1.0


## De onde a gota sai quando [param from] cospe para o lado [param side].
static func mouth_of(from: Enemy, side: float) -> Vector2:
	var visual := from.get_node_or_null(^"Visual") as Node2D
	var size := visual.scale if visual != null else Vector2.ONE
	return from.global_position + Vector2(MOUTH.x * side * size.x, MOUTH.y * size.y)


## Velocidade de saída para a gota de [param from] cair em [param point]
## (os pés do alvo). Longe demais ou alto demais, sai no teto e cai antes.
## [param loft]: tempo de voo a mais (s), para a gota subir alto e cair de cima.
static func aim_at(from: Enemy, point: Vector2, loft: float = 0.0) -> Vector2:
	var side := -1.0 if point.x < from.global_position.x else 1.0
	var offset := point + Vector2(0.0, -AIM_HEIGHT) - mouth_of(from, side)
	var time := clampf(FLIGHT_BASE + offset.length() * FLIGHT_PER_PX, FLIGHT_LIMITS.x, FLIGHT_LIMITS.y) + loft
	var out := Vector2(offset.x / time, offset.y / time - 0.5 * GRAVITY * time)
	return Vector2(clampf(out.x, -MAX_SPEED.x, MAX_SPEED.x), maxf(out.y, -MAX_SPEED.y))


## Cospe a gota de [param from] com a velocidade [param aim]. [param cosmetic]:
## só o desenho, sem acertar ninguém (boneco de um inimigo que vive no servidor).
## O tamanho é o do cuspe de quem cospe ([method Enemy.spit_scale]).
static func spawn(from: Enemy, aim: Vector2, damage: int, knockback: float, cosmetic: bool = false) -> AcidSpit:
	var layer := Scope.first(from, &"vfx_layer")
	var parent: Node = layer if layer != null else from.get_parent()
	var side := -1.0 if aim.x < 0.0 else 1.0
	var spit := AcidSpit.new()
	spit._owner_enemy = from
	spit.velocity = aim
	spit._size = from.spit_scale()
	var hitbox := Hitbox.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS * spit._size
	shape.shape = circle
	hitbox.add_child(shape)
	hitbox.attacker = from
	hitbox.collision_layer = 0
	hitbox.collision_mask = HERO_HURTBOX | ENEMY_HURTBOX
	spit._hitbox = hitbox
	spit.add_child(hitbox)
	parent.add_child(spit)
	spit.global_position = mouth_of(from, side)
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
			var shown := cell * _size
			draw_texture_rect_region(SPLASH, Rect2(Vector2(-shown.x * 0.5, -shown.y + 2.0).round(), shown),
				Rect2(frame * cell.x, 0.0, cell.x, cell.y))
		return
	var size := Vector2(DROP.get_width() / float(DROP_FRAMES), DROP.get_height())
	var index := int(_age * 12.0) % DROP_FRAMES
	# A gota aponta para onde voa.
	draw_set_transform(Vector2.ZERO, velocity.angle())
	draw_texture_rect_region(DROP, Rect2(-size * 0.5 * _size, size * _size), Rect2(index * size.x, 0.0, size.x, size.y))
	draw_set_transform(Vector2.ZERO)


func _on_touched(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if _popped or hurtbox == null or hurtbox.owner == _owner_enemy:
		return
	var struck := hurtbox.owner as Enemy
	if struck != null and is_instance_valid(_owner_enemy) and struck.faction == _owner_enemy.faction:
		return
	# Quem esquivou (invulnerável) não segura a gota: ela passa e segue até o chão.
	if hurtbox.invulnerable:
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
	Sfx.play(&"spit_hit", -12.0)
	if on_ground:
		Vfx.stain(global_position, randf_range(5.0, 7.0), ACID_DARK)
	queue_redraw()
