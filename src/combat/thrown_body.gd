class_name ThrownBody
extends Node2D
## O morto que o Coveiro traz pelo pescoço e arremessa no fim da entrada. É
## uma Carcaça de verdade ([member RoomSpawn.thrown]): entra na sala já
## voando ([member Enemy.thrown_in]), cai, fica no chão e se levanta para a
## luta com as animações de tombo dela.
##
## Este nó vai de carona nela enquanto voa: é a pancada (derruba quem
## pegar, com o dano de quem arremessou) e a deixa intocável até levantar.
## Nada novo viaja pela rede: no cliente a Carcaça é um boneco como outro.

## De onde ela sai (a mão dele no quadro do arremesso, relativo aos pés e
## olhando para a direita) e a velocidade com que sai.
const FROM := Vector2(95.0, -95.0)
const FLING := Vector2(330.0, -120.0)
const RADIUS := 18.0
const DAMAGE := 0.8
const HERO_HURTBOX := 8
const SHIELD := &"thrown"
## Depois de cair segue intocável este tempo (está largada no chão).
const DOWN_GUARD := 0.5

var _body: Enemy
var _hitbox: Hitbox
var _air: float = 0.0
var _down: float = -1.0


## Onde e com que velocidade o que [param thrower] arremessa sai.
static func release_point(thrower: Enemy) -> Vector2:
	var side := -1.0 if thrower.facing.x < 0.0 else 1.0
	return thrower.global_position + Vector2(FROM.x * side, FROM.y)


static func release_velocity(thrower: Enemy) -> Vector2:
	var side := -1.0 if thrower.facing.x < 0.0 else 1.0
	return Vector2(FLING.x * side, FLING.y)


## Põe a pancada em [param body], que acabou de ser arremessado.
static func ride(body: Enemy) -> ThrownBody:
	var rider := ThrownBody.new()
	rider._body = body
	rider.position = Vector2(0.0, -24.0)
	body.add_child(rider)
	body.hurtbox.set_invulnerable(SHIELD, true)
	var thrower := body.thrown_by
	if body.puppet or not is_instance_valid(thrower):
		return rider
	var hitbox := Hitbox.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	hitbox.add_child(shape)
	hitbox.attacker = thrower
	hitbox.collision_layer = 0
	hitbox.collision_mask = HERO_HURTBOX
	hitbox.knockdown = true
	rider._hitbox = hitbox
	rider.add_child(hitbox)
	hitbox.activate(roundi(thrower.attack_damage * DAMAGE), thrower.attack_knockback)
	return rider


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_body):
		queue_free()
		return
	if _down < 0.0:
		_air += delta
		if _air > 0.1 and _body.is_on_floor():
			_land()
		return
	_down += delta
	if _down >= DOWN_GUARD:
		_body.hurtbox.set_invulnerable(SHIELD, false)
		queue_free()


func _land() -> void:
	_down = 0.0
	if _hitbox != null:
		get_tree().create_timer(0.05, false, true).timeout.connect(_hitbox.deactivate)
	Vfx.dust(_body.global_position, 10)
	if SheetFx.has_sheet(&"gd_clod_burst"):
		Vfx.sheet(&"gd_clod_burst", _body.global_position, 1.0)
	GameFeel.shake(0.4)
	Sfx.play(&"body_thud", -4.0)
