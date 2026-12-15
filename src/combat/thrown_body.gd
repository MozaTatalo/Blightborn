class_name ThrownBody
extends Node2D
## O morto que o Coveiro chega arrastando e arremessa no fim da entrada:
## sobe girando, cai em arco e derruba quem pegar. Onde cai fica um instante
## no chão e some: é dali que levanta o primeiro morto da luta
## ([member RoomSpawn.thrown]; o servidor ouve [signal Enemy.special_cast]
## com &"thrown_body" e lê [member Enemy.cast_point]).
##
## O arco é sempre o mesmo, então nada viaja pela rede: o cliente solta o
## mesmo corpo só de desenho quando a animação chega ao quadro do arremesso.

const TEXTURE: Texture2D = preload("res://assets/vfx/gravedigger_corpse.png")
const GRAVITY := 620.0
## De onde sai (acima da cabeça dele, olhando para a direita), a que
## distância cai e quanto tempo voa.
const FROM := Vector2(24.0, -128.0)
const REACH := 210.0
const FLIGHT := 0.8
const RADIUS := 16.0
const DAMAGE := 0.8
## No chão: tempo parado e tempo sumindo (o morto já está levantando ali).
const REST := 0.5
const FADE := 0.6
const HERO_HURTBOX := 8

var velocity: Vector2 = Vector2.ZERO
var _hitbox: Hitbox
var _owner_enemy: Enemy
var _side: float = 1.0
var _landed: bool = false
var _rest: float = 0.0
var _spin: float = 0.0
var _cosmetic: bool = false


static func cast(from: Enemy, cosmetic: bool = false) -> ThrownBody:
	var layer := Scope.first(from, &"vfx_layer")
	var parent: Node = layer if layer != null else from.get_parent()
	var body := ThrownBody.new()
	body._owner_enemy = from
	body._cosmetic = cosmetic
	body._side = -1.0 if from.facing.x < 0.0 else 1.0
	var out := DirtClod.arc(REACH - FROM.x, -FROM.y, FLIGHT)
	body.velocity = Vector2(out.x * body._side, out.y)
	var hitbox := Hitbox.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	hitbox.add_child(shape)
	hitbox.attacker = from
	hitbox.collision_layer = 0
	hitbox.collision_mask = HERO_HURTBOX
	hitbox.knockdown = true
	body._hitbox = hitbox
	body.add_child(hitbox)
	parent.add_child(body)
	body.global_position = from.global_position + Vector2(FROM.x * body._side, FROM.y)
	if not cosmetic:
		hitbox.activate(roundi(from.attack_damage * DAMAGE), from.attack_knockback)
	from.tree_exiting.connect(body.queue_free)
	return body


func _ready() -> void:
	z_index = 5
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


func _physics_process(delta: float) -> void:
	if _landed:
		_rest += delta
		if _rest >= REST + FADE:
			queue_free()
		queue_redraw()
		return
	velocity.y += GRAVITY * delta
	var step := velocity * delta
	if velocity.y > 0.0:
		var query := PhysicsRayQueryParameters2D.create(global_position, global_position + step, 1)
		var hit := get_world_2d().direct_space_state.intersect_ray(query)
		if hit:
			global_position = hit["position"]
			_land()
			return
	global_position += step
	_spin += delta * 7.0 * _side
	queue_redraw()


func _draw() -> void:
	var size := TEXTURE.get_size()
	var alpha := clampf(1.0 - (_rest - REST) / FADE, 0.0, 1.0) if _landed else 1.0
	if _landed:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(_side, 1.0))
		draw_texture(TEXTURE, Vector2(-size.x * 0.5, -size.y + 2.0), Color(0.9, 0.9, 0.94, alpha))
	else:
		draw_set_transform(Vector2.ZERO, _spin, Vector2(_side, 1.0))
		draw_texture(TEXTURE, -size * 0.5, Color(0.9, 0.9, 0.94))
	draw_set_transform(Vector2.ZERO)


func _land() -> void:
	_landed = true
	velocity = Vector2.ZERO
	get_tree().create_timer(0.05, false, true).timeout.connect(_hitbox.deactivate)
	Vfx.dust(global_position, 8)
	if SheetFx.has_sheet(&"gd_clod_burst"):
		Vfx.sheet(&"gd_clod_burst", global_position, _side)
	GameFeel.shake(0.4)
	Sfx.play(&"body_thud", -4.0)
	if not _cosmetic and is_instance_valid(_owner_enemy):
		_owner_enemy.cast_point = global_position
		_owner_enemy.special_cast.emit(&"thrown_body")
	queue_redraw()
