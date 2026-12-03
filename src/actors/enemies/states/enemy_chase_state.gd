extends EnemyState
## Persegue o herói pelo chão até ficar ao lado dele. No alcance, espera um
## instante (tempo de reação) e ataca se houver vaga; sem vaga, recua um
## pouco e espera a vez em vez de ficar colado.
##
## Plataformas: se o herói está pisando num lugar mais alto e ele já chegou
## perto, pula; se o herói está mais baixo, desce pela plataforma. Se esbarra
## num degrau, pula também.

## Faixa do tempo de reação (s) ao chegar no alcance.
const REACTION_TIME := Vector2(0.1, 0.45)
## Fração do alcance em que tenta parar (chega um pouco mais perto que o limite).
const ENGAGE_DISTANCE := 0.8
## Quem espera a vez fica a esta fração do alcance.
const WAIT_DISTANCE := 1.7
const WAIT_SPEED_FACTOR := 0.6
## Já chegou no ponto (px): para de andar para não tremer.
const ARRIVE_RADIUS := 3.0
## Distância horizontal (px) do herói em que tenta subir até ele.
const JUMP_REACH := 70.0

var _reaction_left: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_reaction_left = randf_range(REACTION_TIME.x, REACTION_TIME.y)
	enemy.play_animation(&"chase")


func physics_update(delta: float) -> void:
	if not enemy.has_target():
		transition_to(&"Idle")
		return
	var to_target := enemy.to_target()
	enemy.set_facing(to_target)
	var has_slot := enemy.can_start_attack()
	var level := absf(to_target.y) <= enemy.height_tolerance
	if level and absf(to_target.x) <= enemy.attack_range and has_slot and enemy.is_on_floor():
		_reaction_left -= delta
		if _reaction_left <= 0.0:
			transition_to(&"Attack")
			return
	if not level and enemy.target_grounded() and absf(to_target.x) <= JUMP_REACH:
		if to_target.y < 0.0:
			enemy.try_jump()
		elif enemy.is_on_floor():
			enemy.drop_through()
	# Degrau no caminho (salas com terreno): pula para não ficar empurrando a parede.
	if enemy.is_on_wall() and enemy.is_on_floor():
		enemy.try_jump()

	# Onde quer ficar: colado ao lado do herói (com vaga) ou mais longe (esperando).
	var side := signf(to_target.x) if absf(to_target.x) > 1.0 else enemy.strafe_sign
	var distance := enemy.attack_range * (ENGAGE_DISTANCE if has_slot else WAIT_DISTANCE)
	var goal_x := enemy.target_position().x - side * distance
	var offset := goal_x - enemy.global_position.x
	var direction := Vector2(signf(offset) if absf(offset) > ARRIVE_RADIUS else 0.0, 0.0)
	direction.x += enemy.separation().x * 1.5
	var speed := enemy.move_speed * (1.0 if has_slot else WAIT_SPEED_FACTOR)
	var target_speed := SideView.run_speed(direction, speed)
	enemy.velocity.x = move_toward(enemy.velocity.x, target_speed, enemy.acceleration * delta)
	enemy.step(delta)
