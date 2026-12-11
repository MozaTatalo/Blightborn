class_name GroundWave
extends Node2D
## Onda de choque que corre rente ao chão (a pazada do Coveiro): nasce onde
## a pá crava e segue em frente, baixa, acertando uma vez cada um que tocar.
## Pula-se por cima dela. Morre na beira do piso, numa parede ou no fim do
## alcance; nunca desce nem sobe degrau.
##
## No online não viaja nada pela rede: o cliente vê a animação do golpe
## ([method Enemy.echo_cast]) e solta a mesma onda só de desenho
## ([code]cosmetic[/code]); o dano vem do servidor.

## Área de acerto (px): baixa o bastante para um pulo curto passar por cima.
const SIZE := Vector2(26.0, 20.0)
## Quanto de chão tem de haver à frente (px) para ela seguir.
const FLOOR_PROBE := 10.0
const SOLID := 1
const FLOOR_MASK := 1 | 32
const HERO_HURTBOX := 8
const ENEMY_HURTBOX := 16
const SHEET := &"gd_shockwave"
const END_SHEET := &"gd_clod_burst"
## Depois de morrer, o nó ainda vive este tempo (s): o servidor julga o
## acerto com atraso e precisa do golpe de pé.
const LINGER := 0.6
const EARTH := Color(0.37, 0.26, 0.17)

var side: float = 1.0
var speed: float = 260.0
## Distância (px) que ainda falta correr.
var reach: float = 180.0

var _hitbox: Hitbox
var _fx: SheetFx
var _dead: bool = false
var _dead_time: float = 0.0
var _dust: float = 0.0


## Solta as ondas do golpe [param move] de [param from]: uma para a frente e,
## com a vida dele abaixo de [member EnemyMove.wave_back_below], outra para trás.
static func cast(from: Enemy, move: EnemyMove, cosmetic: bool = false) -> Array[GroundWave]:
	var out: Array[GroundWave] = []
	var front := -1.0 if from.facing.x < 0.0 else 1.0
	var sides: Array[float] = [front]
	var ratio := float(from.health.current_health) / float(maxi(from.health.max_health, 1))
	if ratio < move.wave_back_below:
		sides.append(-front)
	for way: float in sides:
		out.append(spawn(from, from.global_position + Vector2(way * move.wave_start, 0.0), way, move.wave_speed,
			move.wave_range, roundi(from.attack_damage * move.wave_damage), from.attack_knockback * 0.6, cosmetic))
	return out


static func spawn(from: Enemy, at: Vector2, way: float, wave_speed: float, wave_reach: float,
		damage: int, knockback: float, cosmetic: bool = false) -> GroundWave:
	var layer := Scope.first(from, &"vfx_layer")
	var parent: Node = layer if layer != null else from.get_parent()
	var wave := GroundWave.new()
	wave.side = way
	wave.speed = wave_speed
	wave.reach = wave_reach
	var hitbox := Hitbox.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = SIZE
	shape.shape = box
	hitbox.add_child(shape)
	hitbox.attacker = from
	hitbox.collision_layer = 0
	hitbox.collision_mask = HERO_HURTBOX | ENEMY_HURTBOX
	wave._hitbox = hitbox
	wave.add_child(hitbox)
	parent.add_child(wave)
	wave.global_position = at
	hitbox.position = Vector2(0.0, -SIZE.y * 0.5)
	if not cosmetic:
		hitbox.activate(damage, knockback)
	from.tree_exiting.connect(wave.queue_free)
	return wave


func _ready() -> void:
	z_index = 5
	if SheetFx.has_sheet(SHEET):
		_fx = SheetFx.new()
		_fx.sheet_id = SHEET
		_fx.loop = true
		_fx.side = side
		add_child(_fx)


func _physics_process(delta: float) -> void:
	if _dead:
		_dead_time += delta
		if _dead_time >= LINGER:
			queue_free()
		return
	var step := minf(speed * delta, reach)
	var space := get_world_2d().direct_space_state
	# Parede à frente (só o sólido; andaime não segura).
	var ahead := global_position + Vector2(side * (step + SIZE.x * 0.5), -6.0)
	var wall := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -6.0), ahead, SOLID)
	if space.intersect_ray(wall):
		_die()
		return
	# Beira: sem piso logo à frente, a onda acaba ali.
	var probe := global_position + Vector2(side * (step + FLOOR_PROBE), -6.0)
	var floor_ray := PhysicsRayQueryParameters2D.create(probe, probe + Vector2(0.0, 14.0), FLOOR_MASK)
	if not space.intersect_ray(floor_ray):
		_die()
		return
	global_position.x += side * step
	reach -= step
	_dust -= delta
	if _dust <= 0.0:
		_dust = 0.09
		if _fx == null:
			Vfx.blood(global_position + Vector2(0.0, -4.0), Vector2(-side, -1.2).normalized(), 3, EARTH)
		else:
			Vfx.blood(global_position + Vector2(-side * 10.0, -3.0), Vector2(-side, -1.5).normalized(), 1, EARTH)
	if reach <= 0.0:
		_die()


## Acabou (beira, parede ou alcance): desfaz num último jorro de terra.
func _die() -> void:
	_dead = true
	_hitbox.deactivate()
	if _fx != null:
		_fx.queue_free()
		_fx = null
	if SheetFx.has_sheet(END_SHEET):
		Vfx.sheet(END_SHEET, global_position, side)
	else:
		Vfx.dust(global_position, 4)
