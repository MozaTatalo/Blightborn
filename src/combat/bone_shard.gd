class_name BoneShard
extends Node2D
## Lasca de osso do Vigia: voa em linha reta, rápida, até o peito de onde o
## alvo estava quando a mira travou. Diferente do cuspe da Carcaça
## ([AcidSpit]), não faz arco: pega de longe, de cima para baixo e de baixo
## para cima, mas passa por cima de quem pula ou abaixa na hora e não
## persegue. Acerta o primeiro que tocar ou crava no chão/parede e fica ali
## um instante antes de sumir.
##
## No online a velocidade de saída viaja no retrato do inimigo
## ([member Enemy.spit_aim]), como a do cuspe, e o cliente desenha a mesma
## lasca ([method spawn] com [code]cosmetic[/code]).

## Velocidade (px/s). Rápida o bastante para punir quem fica parado, lenta o
## bastante para dar para pular ou esquivar vendo ela vir.
const SPEED := 300.0
## Altura (px) do corpo do alvo em que mira, a partir dos pés.
const AIM_HEIGHT := 26.0
## De onde sai, relativo aos pés do Vigia (olhando para a direita): a ponta
## do braço de osso.
const MUZZLE := Vector2(26.0, -26.0)
const RADIUS := 4.0
## Alcance máximo (s de voo) antes de cair e sumir.
const LIFE := 1.6
## Cravada no chão ou na parede: fica este tempo (s) e some. O servidor
## julga o acerto com atraso e precisa do golpe de pé.
const STUCK_TIME := 1.5
const HERO_HURTBOX := 8
const ENEMY_HURTBOX := 16
const BONE := Color(0.86, 0.82, 0.68)
const BONE_DARK := Color(0.42, 0.38, 0.3)
const MARROW := Color(0.55, 0.62, 0.32)
## Comprimento (px) do desenho da lasca.
const LENGTH := 11.0

var velocity: Vector2 = Vector2.ZERO
var _hitbox: Hitbox
var _owner_enemy: Enemy
var _age: float = 0.0
var _stuck: bool = false
var _stuck_age: float = 0.0
## Ângulo em que voava ao cravar (o desenho fica fincado nele).
var _angle: float = 0.0
var _trail: float = 0.0
## Estilhaçou em alguém: não desenha mais (o nó ainda vive para o servidor).
var _shattered: bool = false
## A lasca em voo, feita no PixelLab VFX (shard_flight); sem a folha, a lasca
## é desenhada à mão no [method _draw].
var _flight: SheetFx


## De onde a lasca sai quando [param from] atira para o lado [param side].
static func muzzle_of(from: Enemy, side: float) -> Vector2:
	var visual := from.get_node_or_null(^"Visual") as Node2D
	var size := visual.scale if visual != null else Vector2.ONE
	return from.global_position + Vector2(MUZZLE.x * side * size.x, MUZZLE.y * size.y)


## Velocidade de saída para a lasca de [param from] ir até o peito de quem
## está com os pés em [param point].
static func aim_at(from: Enemy, point: Vector2) -> Vector2:
	var side := -1.0 if point.x < from.global_position.x else 1.0
	var offset := point + Vector2(0.0, -AIM_HEIGHT) - muzzle_of(from, side)
	if offset.length() < 1.0:
		offset = Vector2(side, 0.0)
	return offset.normalized() * SPEED


## Atira a lasca de [param from] com a velocidade [param aim].
## [param cosmetic]: só o desenho (boneco de um inimigo que vive no servidor).
static func spawn(from: Enemy, aim: Vector2, damage: int, knockback: float, cosmetic: bool = false) -> BoneShard:
	var layer := Scope.first(from, &"vfx_layer")
	var parent: Node = layer if layer != null else from.get_parent()
	var side := -1.0 if aim.x < 0.0 else 1.0
	var shard := BoneShard.new()
	shard._owner_enemy = from
	shard.velocity = aim
	shard._angle = aim.angle()
	var hitbox := Hitbox.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	hitbox.add_child(shape)
	hitbox.attacker = from
	hitbox.collision_layer = 0
	hitbox.collision_mask = HERO_HURTBOX | ENEMY_HURTBOX
	shard._hitbox = hitbox
	shard.add_child(hitbox)
	parent.add_child(shard)
	shard.global_position = muzzle_of(from, side)
	hitbox.position = Vector2.ZERO
	if not cosmetic:
		hitbox.activate(damage, knockback)
	# A lasca para em quem tocar, valendo ou não o dano.
	var sensor := Area2D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = hitbox.collision_mask
	sensor.monitorable = false
	var sensor_shape := CollisionShape2D.new()
	sensor_shape.shape = circle
	sensor.add_child(sensor_shape)
	shard.add_child(sensor)
	sensor.area_entered.connect(shard._on_touched)
	from.tree_exiting.connect(shard.queue_free)
	return shard


func _ready() -> void:
	z_index = 5
	if SheetFx.has_sheet(&"shard_flight"):
		_flight = SheetFx.new()
		_flight.sheet_id = &"shard_flight"
		_flight.loop = true
		_flight.angle = _angle
		add_child(_flight)


func _physics_process(delta: float) -> void:
	_age += delta
	if _stuck:
		_stuck_age += delta
		if _stuck_age >= STUCK_TIME:
			queue_free()
		queue_redraw()
		return
	var step := velocity * delta
	# Só o sólido para a lasca: andaime ela atravessa.
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + step, 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit:
		global_position = hit["position"]
		_stop(true)
		return
	global_position += step
	_trail -= delta
	if _trail <= 0.0:
		_trail = 0.05 if _flight == null else 0.12
		Vfx.blood(global_position, -velocity.normalized(), 1, MARROW)
	if _age >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if _shattered or (_flight != null and not _stuck):
		return
	var fade := 1.0
	if _stuck:
		fade = clampf(1.0 - (_stuck_age - STUCK_TIME * 0.6) / (STUCK_TIME * 0.4), 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, _angle)
	# Cravada, só a metade de trás aparece para fora.
	var tail := -LENGTH if not _stuck else -LENGTH * 0.6
	var tip := 2.0 if not _stuck else 0.0
	var bone := Color(BONE, fade)
	var dark := Color(BONE_DARK, fade)
	draw_line(Vector2(tail, 0.0), Vector2(tip, 0.0), dark, 3.0)
	draw_line(Vector2(tail + 1.0, -0.5), Vector2(tip - 1.0, -0.5), bone, 1.0)
	draw_rect(Rect2(Vector2(tip - 1.0, -1.0), Vector2(2.0, 2.0)), bone)
	draw_set_transform(Vector2.ZERO)


func _on_touched(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if _stuck or hurtbox == null or hurtbox.owner == _owner_enemy:
		return
	var struck := hurtbox.owner as Enemy
	if struck != null and is_instance_valid(_owner_enemy) and struck.faction == _owner_enemy.faction:
		return
	# Quem esquivou (invulnerável) não segura a lasca: ela passa.
	if hurtbox.invulnerable:
		return
	_stop(false)


## Para: no chão ou na parede crava; em alguém, estilhaça.
func _stop(in_wall: bool) -> void:
	_stuck = true
	_stuck_age = 0.0
	velocity = Vector2.ZERO
	_shattered = not in_wall
	if _flight != null:
		_flight.queue_free()
		_flight = null
	if _shattered:
		Vfx.sheet(&"shard_shatter", global_position, -1.0 if _angle > PI * 0.5 or _angle < -PI * 0.5 else 1.0)
	get_tree().create_timer(0.05, false, true).timeout.connect(_hitbox.deactivate)
	Vfx.blood(global_position, Vector2.UP, 5 if in_wall else 3, BONE)
	Sfx.play(&"shard_break", -10.0 if _shattered else -14.0)
	queue_redraw()
