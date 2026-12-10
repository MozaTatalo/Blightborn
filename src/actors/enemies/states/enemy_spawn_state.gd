extends EnemyState
## Surgindo. Invulnerável e inofensivo até terminar: dá tempo de o jogador
## ver de onde vem a ameaça.
##
## Com [member Enemy.lurk_range], antes disso fica à espera (animação
## "lurk") até um herói chegar perto; só então a entrada começa.

var _time_left: float = 0.0
var _lurking: bool = false


func enter(_msg: Dictionary = {}) -> void:
	enemy.hurtbox.set_invulnerable(&"spawn", true)
	_lurking = enemy.lurk_range > 0.0
	if _lurking:
		enemy.play_animation(&"lurk")
	else:
		_begin()


func exit() -> void:
	enemy.hurtbox.set_invulnerable(&"spawn", false)


func physics_update(delta: float) -> void:
	if _lurking:
		if not _hero_near():
			return
		_lurking = false
		_begin()
	_time_left -= delta
	if _time_left <= 0.0:
		transition_to(&"Chase")


func _begin() -> void:
	_time_left = enemy.spawn_time
	enemy.play_animation(&"spawn")
	EnemySounds.play(enemy, &"spawn")
	Vfx.dust(enemy.global_position, 8)


func _hero_near() -> bool:
	for node: Node in Scope.nodes(enemy, &"hero"):
		var hero := node as Node2D
		if hero != null and absf(hero.global_position.x - enemy.global_position.x) <= enemy.lurk_range:
			return true
	return false
