extends EnemyState
## Surgindo. Invulnerável e inofensivo até terminar: dá tempo de o jogador
## ver de onde vem a ameaça.
##
## Com [member Enemy.lurk_range], antes disso fica à espera (animação
## "lurk") até um herói chegar perto; só então a entrada começa. A entrada
## pode ser o nascer comum ("spawn"), uma animação própria
## ([member Enemy.entrance_animation]) e, antes dela, uma chegada a pé
## ([member Enemy.entrance_from]) com arremesso no fim
## ([member Enemy.entrance_throw]: avisa a sala, que solta o arremessado).
## Quem é arremessado ([member Enemy.thrown_in]) não nasce: passa direto
## ao tombo, já voando.

enum Phase { LURK, WALK, ENTER, THROWN, HANG }

var _phase: Phase = Phase.ENTER
var _time_left: float = 0.0
## O lugar dele na sala (onde a entrada termina).
var _spot: Vector2 = Vector2.ZERO
var _thrown: bool = true


func enter(_msg: Dictionary = {}) -> void:
	enemy.hurtbox.set_invulnerable(&"spawn", true)
	_spot = enemy.global_position
	_thrown = true
	if enemy.thrown_in != Vector2.ZERO:
		# Arremessado para dentro da sala: não nasce, já chega voando.
		_phase = Phase.THROWN
		enemy.set_facing(Vector2(enemy.thrown_in.x, 0.0))
		enemy.play_animation(&"knockdown_air")
		ThrownBody.ride(enemy)
		return
	if enemy.hanged:
		# Condenado: pendurado e à mercê de quem quiser cortar a corda.
		_phase = Phase.HANG
		enemy.hurtbox.set_invulnerable(&"spawn", false)
		enemy.play_animation(Enemy.HANG_ANIMATION)
		return
	if enemy.lurk_range > 0.0:
		_phase = Phase.LURK
		if _walks_in():
			enemy.global_position = _spot + enemy.entrance_from
			enemy.set_facing(-enemy.entrance_from)
		enemy.play_animation(&"lurk")
	else:
		_begin()


func exit() -> void:
	enemy.hurtbox.set_invulnerable(&"spawn", false)


func physics_update(delta: float) -> void:
	match _phase:
		Phase.HANG:
			# Espera a Sentença ([method Enemy.cut_down]); o de emboscada
			# despenca sozinho em cima de quem passa por baixo.
			if enemy.drop_range > 0.0 and _hero_under():
				enemy.cut_down()
		Phase.THROWN:
			var fling := enemy.thrown_in
			enemy.thrown_in = Vector2.ZERO
			# De frente para onde vai (o tombo vira de costas para a pancada).
			enemy.last_hit_direction = Vector2(-signf(fling.x), 0.0)
			transition_to(&"Knockdown", {"fling": fling})
		Phase.LURK:
			if not _hero_near():
				return
			if _walks_in():
				_phase = Phase.WALK
				enemy.play_animation(&"drag")
			else:
				_begin()
		Phase.WALK:
			var gap := _spot.x - enemy.global_position.x
			enemy.set_facing(Vector2(gap, 0.0))
			enemy.global_position.x += signf(gap) * minf(absf(gap), enemy.entrance_speed * delta)
			if absf(_spot.x - enemy.global_position.x) < 0.5:
				enemy.global_position.x = _spot.x
				_begin()
		Phase.ENTER:
			_time_left -= delta
			if not _thrown and _time_left <= enemy.entrance_time * (1.0 - enemy.entrance_throw):
				_thrown = true
				enemy.cast_point = ThrownBody.release_point(enemy)
				enemy.special_cast.emit(&"thrown_body")
			if _time_left <= 0.0:
				transition_to(&"Chase")


func _begin() -> void:
	_phase = Phase.ENTER
	if enemy.lurk_range > 0.0 and enemy.entrance_animation != &"":
		# Entrada própria, virado para quem chegou.
		var hero := _nearest_hero()
		if hero != null:
			enemy.set_facing(hero.global_position - enemy.global_position)
		_time_left = enemy.entrance_time
		_thrown = enemy.entrance_throw <= 0.0
		enemy.play_animation(enemy.entrance_animation)
		return
	_time_left = enemy.spawn_time
	enemy.play_animation(&"spawn")
	EnemySounds.play(enemy, &"spawn")
	Vfx.dust(enemy.global_position, 8)


func _walks_in() -> bool:
	return enemy.entrance_from != Vector2.ZERO


## Um herói chegou perto do lugar dele (não de onde ele espera escondido).
func _hero_near() -> bool:
	var hero := _nearest_hero()
	return hero != null and absf(hero.global_position.x - _spot.x) <= enemy.lurk_range


## Herói a [member Enemy.drop_range] na horizontal e no mesmo andar (ou
## logo abaixo) do pendurado.
func _hero_under() -> bool:
	for node: Node in Scope.nodes(enemy, &"hero"):
		var hero := node as Node2D
		if hero == null:
			continue
		var below := hero.global_position.y - _spot.y
		if absf(hero.global_position.x - _spot.x) <= enemy.drop_range and below > -40.0 and below < 160.0:
			return true
	return false


func _nearest_hero() -> Node2D:
	var best: Node2D
	for node: Node in Scope.nodes(enemy, &"hero"):
		var hero := node as Node2D
		if hero != null and (best == null or absf(hero.global_position.x - _spot.x)
				< absf(best.global_position.x - _spot.x)):
			best = hero
	return best
