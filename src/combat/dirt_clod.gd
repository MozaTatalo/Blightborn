class_name DirtClod
extends Node2D
## Torrão de terra do Coveiro: sobe e cai em arco, acerta o primeiro que
## tocar (uma vez) ou se desfaz no chão. Não mira em ninguém: os arcos são
## sempre os mesmos ([method burst] ao sair da cova, [method volley] ao
## jogar terra com a pá), então dá para ler onde caem e ficar entre eles.
##
## Por serem sempre iguais, nada viaja pela rede: o cliente vê a animação do
## golpe ([method Enemy.echo_cast]) e solta os mesmos torrões só de desenho.

const GRAVITY := 620.0
## Do tamanho da cabeça do Coveiro (pedido do Italo, 2026-12-11).
const RADIUS := 12.0
const LIFE := 4.0
## Depois de se desfazer, o nó ainda vive este tempo (s): o servidor julga
## o acerto com atraso e precisa do golpe de pé.
const LINGER := 1.0
const HERO_HURTBOX := 8
const ENEMY_HURTBOX := 16
const SHEET := &"gd_clod"
const BURST_SHEET := &"gd_clod_burst"
const EARTH := Color(0.37, 0.26, 0.17)
const EARTH_DARK := Color(0.18, 0.125, 0.085)

## Ao sair da cova: de onde saem (altura acima dos pés) e, para cada lado,
## a que distância (px) cada torrão cai e quanto tempo (s) leva.
const BURST_HEIGHT := 24.0
const BURST_ARCS: Array[Vector2] = [Vector2(90.0, 0.84), Vector2(178.0, 0.98), Vector2(266.0, 1.12)]
## Jogados com a pá: de onde saem (relativo aos pés, olhando para a direita)
## e os arcos (distância, tempo), do mais perto ao mais longe.
const VOLLEY_FROM := Vector2(44.0, -40.0)
const VOLLEY_ARCS: Array[Vector2] = [Vector2(112.0, 0.66), Vector2(208.0, 0.86), Vector2(304.0, 1.06)]

var velocity: Vector2 = Vector2.ZERO
var _hitbox: Hitbox
var _owner_enemy: Enemy
var _age: float = 0.0
var _popped: bool = false
var _pop_age: float = 0.0
var _fx: SheetFx
var _spin: float = 0.0


## Velocidade de saída para cair [param reach] px adiante e [param drop] px
## abaixo em [param time] s.
static func arc(reach: float, drop: float, time: float) -> Vector2:
	return Vector2(reach / time, (drop - 0.5 * GRAVITY * time * time) / time)


## Saindo da cova: torrões para os dois lados ([member EnemyMove.clods] por lado).
static func burst(from: Enemy, move: EnemyMove, cosmetic: bool = false) -> Array[DirtClod]:
	var out: Array[DirtClod] = []
	var damage := roundi(from.attack_damage * move.clod_damage)
	for way: float in [-1.0, 1.0]:
		for index: int in mini(move.clods, BURST_ARCS.size()):
			var out_speed := arc(BURST_ARCS[index].x, BURST_HEIGHT, BURST_ARCS[index].y)
			out.append(spawn(from, from.global_position + Vector2(way * 10.0, -BURST_HEIGHT),
				Vector2(out_speed.x * way, out_speed.y), damage, from.attack_knockback * 0.5, cosmetic))
	return out


## Jogados com a pá para onde ele olha.
static func volley(from: Enemy, move: EnemyMove, cosmetic: bool = false) -> Array[DirtClod]:
	var out: Array[DirtClod] = []
	var way := -1.0 if from.facing.x < 0.0 else 1.0
	var damage := roundi(from.attack_damage * move.clod_damage)
	for index: int in mini(move.clods, VOLLEY_ARCS.size()):
		var out_speed := arc(VOLLEY_ARCS[index].x - VOLLEY_FROM.x, -VOLLEY_FROM.y, VOLLEY_ARCS[index].y)
		out.append(spawn(from, from.global_position + Vector2(VOLLEY_FROM.x * way, VOLLEY_FROM.y),
			Vector2(out_speed.x * way, out_speed.y), damage, from.attack_knockback * 0.5, cosmetic))
	return out


static func spawn(from: Enemy, at: Vector2, out_speed: Vector2, damage: int, knockback: float,
		cosmetic: bool = false) -> DirtClod:
	var layer := Scope.first(from, &"vfx_layer")
	var parent: Node = layer if layer != null else from.get_parent()
	var clod := DirtClod.new()
	clod._owner_enemy = from
	clod.velocity = out_speed
	var hitbox := Hitbox.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	hitbox.add_child(shape)
	hitbox.attacker = from
	hitbox.collision_layer = 0
	hitbox.collision_mask = HERO_HURTBOX | ENEMY_HURTBOX
	clod._hitbox = hitbox
	clod.add_child(hitbox)
	parent.add_child(clod)
	clod.global_position = at
	if not cosmetic:
		hitbox.activate(damage, knockback)
	# O torrão se desfaz em quem tocar, valendo ou não o dano.
	var sensor := Area2D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = hitbox.collision_mask
	sensor.monitorable = false
	var sensor_shape := CollisionShape2D.new()
	sensor_shape.shape = circle
	sensor.add_child(sensor_shape)
	clod.add_child(sensor)
	sensor.area_entered.connect(clod._on_touched)
	from.tree_exiting.connect(clod.queue_free)
	return clod


func _ready() -> void:
	z_index = 5
	if SheetFx.has_sheet(SHEET):
		_fx = SheetFx.new()
		_fx.sheet_id = SHEET
		_fx.loop = true
		_fx.side = -1.0 if velocity.x < 0.0 else 1.0
		add_child(_fx)


func _physics_process(delta: float) -> void:
	_age += delta
	if _popped:
		_pop_age += delta
		if _pop_age >= LINGER:
			queue_free()
		return
	velocity.y += GRAVITY * delta
	var step := velocity * delta
	# Subindo passa por tudo (sai de dentro do chão); caindo, o sólido segura.
	if velocity.y > 0.0:
		var query := PhysicsRayQueryParameters2D.create(global_position, global_position + step, 1)
		var hit := get_world_2d().direct_space_state.intersect_ray(query)
		if hit:
			global_position = hit["position"]
			_pop(true)
			return
	global_position += step
	_spin += delta * 9.0
	if _age >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if _popped or _fx != null:
		return
	draw_set_transform(Vector2.ZERO, _spin)
	draw_rect(Rect2(-12.0, -10.0, 24.0, 20.0), EARTH_DARK)
	draw_rect(Rect2(-10.0, -8.0, 19.0, 15.0), EARTH)
	draw_set_transform(Vector2.ZERO)


func _on_touched(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if _popped or hurtbox == null or hurtbox.owner == _owner_enemy:
		return
	var struck := hurtbox.owner as Enemy
	if struck != null and is_instance_valid(_owner_enemy) and struck.faction == _owner_enemy.faction:
		return
	# Quem esquivou (invulnerável) não segura o torrão: ele passa.
	if hurtbox.invulnerable:
		return
	_pop(false)


func _pop(on_ground: bool) -> void:
	_popped = true
	velocity = Vector2.ZERO
	if _fx != null:
		_fx.queue_free()
		_fx = null
	get_tree().create_timer(0.05, false, true).timeout.connect(_hitbox.deactivate)
	if on_ground and SheetFx.has_sheet(BURST_SHEET):
		Vfx.sheet(BURST_SHEET, global_position, 1.0 if _age * 10.0 - floorf(_age * 10.0) < 0.5 else -1.0)
	else:
		Vfx.blood(global_position, Vector2.UP, 3, EARTH)
		Vfx.dust(global_position, 2)
	queue_redraw()
