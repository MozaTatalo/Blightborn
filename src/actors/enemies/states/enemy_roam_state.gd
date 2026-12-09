extends EnemyState
## Sem alvo, ronda o canto onde mora: anda devagar de um lado para o outro,
## para um pouco, vira. Não cai de beirada nem sai do seu trecho.
##
## Entra no lugar do Idle nos inimigos que vivem nas salas do mundo (ver
## husk_roamer.tscn): lá o herói pode estar longe, e inimigo parado feito
## estátua denuncia o truque.

## Fração da velocidade normal usada na ronda.
const SPEED_FACTOR := 0.45
const PAUSE_TIME := Vector2(0.8, 2.6)
const WALK_TIME := Vector2(1.2, 3.2)
## Quanto à frente (px) confere se ainda há chão.
const LEDGE_PROBE := 12.0

var _side: float = 1.0
var _walking: bool = false
var _time_left: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_side = 1.0 if randf() < 0.5 else -1.0
	_pause()


func physics_update(delta: float) -> void:
	if enemy.has_target():
		transition_to(&"Chase")
		return
	_time_left -= delta
	if not _walking or enemy.roam_radius <= 0.0:
		enemy.apply_friction(delta)
		if _time_left <= 0.0 and enemy.roam_radius > 0.0:
			_walk()
		elif enemy.roam_radius > 0.0 and absf(enemy.separation().x) > 0.35:
			# Parado em cima de outro (dois bichos num corpo só): sai de lado.
			_walk()
			_side = signf(enemy.separation().x)
		return
	var offset := enemy.global_position.x - enemy.home.x
	# Saiu do trecho (foi arrastado numa perseguição): volta para casa.
	if absf(offset) > enemy.roam_radius:
		_side = -signf(offset)
	elif enemy.is_on_wall() or not _floor_ahead():
		_side = -_side
		_pause()
		return
	enemy.set_facing(Vector2(_side, 0.0))
	var speed := enemy.move_speed * SPEED_FACTOR
	enemy.velocity.x = move_toward(enemy.velocity.x, _side * speed, enemy.acceleration * delta)
	enemy.step(delta)
	if _time_left <= 0.0:
		_pause()


func _pause() -> void:
	_walking = false
	_time_left = randf_range(PAUSE_TIME.x, PAUSE_TIME.y)
	enemy.play_animation(&"idle")


func _walk() -> void:
	_walking = true
	_time_left = randf_range(WALK_TIME.x, WALK_TIME.y)
	if randf() < 0.5:
		_side = -_side
	enemy.play_animation(&"chase")


## Há onde pisar um passo à frente? (No ar, deixa cair.)
func _floor_ahead() -> bool:
	if not enemy.is_on_floor():
		return true
	var from := enemy.global_position + Vector2(_side * LEDGE_PROBE, -4.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 22.0), enemy.collision_mask)
	return not enemy.get_world_2d().direct_space_state.intersect_ray(query).is_empty()
