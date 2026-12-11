extends EnemyState
## Persegue o alvo e decide como brigar. A cada passo pergunta ao repertório
## ([method Enemy.pick_move]) se algum golpe cabe na distância em que está:
## garra de perto, bote a meia distância, cuspe de longe. Achou, espera um
## instante (tempo de reação) e ataca.
##
## Onde fica: com vaga para bater, planta-se na distância do golpe mais longo
## que está pronto (arma o bote de longe; sem bote, chega para a garra). Sem
## vaga, recua para a distância do cuspe em vez de ficar colado. Com o cuspe
## pronto e o alvo ainda longe, para e cospe antes de chegar; com o alvo
## colado, recua um pouco para cuspir ([method Enemy.back_off]).
##
## Altura: se o alvo está mais alto e ele já chegou perto, pula; se esbarra
## num degrau, pula também. Se o alvo está mais baixo, desce: atravessa o
## andaime em que pisa ou, em chão maciço, anda até a beirada mais próxima e
## cai.

## Faixa do tempo de reação (s) ao chegar no alcance.
const REACTION_TIME := Vector2(0.1, 0.45)
const WAIT_SPEED_FACTOR := 0.6
## Já chegou no ponto (px): para de andar para não tremer.
const ARRIVE_RADIUS := 3.0
## Distância horizontal (px) do herói em que tenta subir até ele.
const JUMP_REACH := 70.0
## De quanto em quanto tempo (s) procura de novo a beirada para descer.
const LEDGE_RETHINK := 0.5

## Abaixo disto (px/s), sem querer andar, está parado.
const STILL_SPEED := 6.0
## Tempo (s) parado ou andando até trocar a animação (não pisca).
const PACE_SETTLE := 0.12

var _reaction_left: float = 0.0
## Há quanto tempo (s) a pose mostrada não bate com o que ele está fazendo.
var _pace_time: float = 0.0
## Lado da beirada para onde está indo descer (0 = nenhuma) e por quanto tempo.
var _ledge_side: float = 0.0
var _ledge_left: float = 0.0


func enter(_msg: Dictionary = {}) -> void:
	_reaction_left = randf_range(REACTION_TIME.x, REACTION_TIME.y)
	_ledge_side = 0.0
	_ledge_left = 0.0
	_pace_time = 0.0
	enemy.play_animation(&"chase")


func physics_update(delta: float) -> void:
	if not enemy.has_target():
		transition_to(&"Idle")
		return
	var to_target := enemy.to_target()
	enemy.set_facing(to_target)
	var has_slot := enemy.can_start_attack()
	# Quem tem cabeça ([EnemyBrain]) decide a distância por ela.
	var mind := enemy.mind()
	if mind != null:
		mind.update(delta, to_target)
	# Cuspe pronto e alvo colado: recua para cuspir em vez de bater.
	var ranged := mind != null and mind.keeps_distance()
	var eager := mind != null and mind.eager()
	var back_off := 0.0 if ranged or eager else enemy.back_off(absf(to_target.x), delta)
	var held := mind != null and (mind.waiting_downed() or mind.holding())
	if enemy.is_on_floor() and back_off == 0.0 and not held:
		var move := enemy.pick_move(to_target)
		if move != null:
			# Em fúria ou no meio da sequência não hesita.
			_reaction_left -= delta * (4.0 if mind != null and mind.quick() else 1.0)
			if _reaction_left <= 0.0:
				transition_to(&"Attack", {"move": move})
				return

	var descending := _seek_height(to_target, delta)
	# Degrau no caminho (salas com terreno): pula para não ficar empurrando a parede.
	if enemy.is_on_wall() and enemy.is_on_floor() and (mind == null or mind.stance != EnemyBrain.Stance.RETREAT):
		enemy.try_jump()

	var direction := Vector2(_ledge_side, 0.0)
	var speed := enemy.move_speed
	if not descending:
		# Onde quer ficar: na distância do golpe (com vaga) ou mais longe (esperando).
		var side := signf(to_target.x) if absf(to_target.x) > 1.0 else enemy.strafe_sign
		var want := back_off if back_off > 0.0 else enemy.stand_off(has_slot, absf(to_target.x))
		if ranged:
			want = mind.goal_distance(absf(to_target.x))
		elif mind != null:
			if back_off == 0.0:
				var gap := absf(to_target.x)
				want = mind.brawl_distance(want, enemy.stand_off(false, gap), enemy.stand_off(true, gap))
			if mind.post != 0.0:
				# Dando a volta: o ponto fica do outro lado do alvo.
				side = -mind.post
		var goal_x := enemy.target_position().x - side * want
		var offset := goal_x - enemy.global_position.x
		direction = Vector2(signf(offset) if absf(offset) > ARRIVE_RADIUS else 0.0, 0.0)
		direction.x += enemy.separation().x * 1.5
		if mind != null and absf(direction.x) > 0.05 and not _may_step(mind, direction.x, side):
			direction.x = 0.0
		if not has_slot and not eager and (mind == null or mind.post == 0.0):
			speed *= WAIT_SPEED_FACTOR
	var target_speed := SideView.run_speed(direction, speed)
	enemy.velocity.x = move_toward(enemy.velocity.x, target_speed, enemy.acceleration * delta)
	enemy.step(delta)
	_show_pace(absf(target_speed) < 1.0 and absf(enemy.velocity.x) < STILL_SPEED, delta)


## Sobe ou desce atrás do alvo. Devolve [code]true[/code] quando está indo
## para uma beirada (o movimento do passo é esse, não o de cercar o alvo).
func _seek_height(to_target: Vector2, delta: float) -> bool:
	_ledge_left -= delta
	var level := absf(to_target.y) <= enemy.height_tolerance
	# Atirador (Vigia): de onde está ainda acerta o alvo; fica no seu andar.
	if enemy.keep_away > 0.0 and absf(to_target.y) <= enemy.shot_height():
		level = true
	if level or not enemy.target_grounded():
		_ledge_side = 0.0
		return false
	# Quem segura o terreno não desce atrás do alvo enquanto tem paciência.
	var mind := enemy.mind()
	if to_target.y > 0.0 and mind != null and not mind.may_leave_floor():
		_ledge_side = 0.0
		return false
	if to_target.y < 0.0:
		_ledge_side = 0.0
		if absf(to_target.x) <= JUMP_REACH:
			enemy.try_jump()
		return false
	if not enemy.is_on_floor():
		# Já caindo da beirada: segue o embalo até pousar.
		return _ledge_side != 0.0
	if enemy.on_platform():
		_ledge_side = 0.0
		if absf(to_target.x) <= JUMP_REACH:
			enemy.drop_through()
		return false
	if _ledge_left <= 0.0:
		_ledge_left = LEDGE_RETHINK
		var prefer := signf(to_target.x) if absf(to_target.x) > 1.0 else enemy.strafe_sign
		_ledge_side = enemy.nearest_ledge(prefer)
	return _ledge_side != 0.0


## Quem tem cabeça olha onde pisa: recuando nunca sai da beirada; avançando,
## só se já desistiu do posto ([method EnemyBrain.may_leave_floor]).
func _may_step(mind: EnemyBrain, step_side: float, target_side: float) -> bool:
	if enemy.floor_ahead(signf(step_side)):
		return true
	return signf(step_side) == target_side and mind.may_leave_floor()


## Segurando o lugar, fica na pose parada; voltou a andar, anda. (No ar a
## pose é a do pulo ou da queda, [method Enemy._show_air].)
func _show_pace(still: bool, delta: float) -> void:
	if not enemy.is_on_floor() or not enemy.animation_now in [&"chase", &"idle"]:
		_pace_time = 0.0
		return
	if still == (enemy.animation_now == &"idle"):
		_pace_time = 0.0
		return
	_pace_time += delta
	if _pace_time >= PACE_SETTLE:
		_pace_time = 0.0
		enemy.play_animation(&"idle" if still else &"chase")
