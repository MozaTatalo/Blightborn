class_name EnemyBrain
extends RefCounted
## A cabeça de um inimigo: algumas vezes por segundo dá nota a cada postura
## (segurar, avançar, recuar, partir para cima) e fica com a melhor por um
## tempo mínimo, para não tremer. Só decide ONDE ficar; qual golpe sai é do
## repertório ([method Enemy.pick_move]) e quem anda é o estado Chase.
##
## O que ele olha: distância e altura do alvo, se o tiro alcança, parede ou
## beirada atrás, o cansaço de recuar e há quanto tempo está sem tiro. Os
## pesos vêm do [EnemyTemper] do inimigo. Roda só no servidor (boneco não
## pensa).

enum Stance { HOLD, ADVANCE, RETREAT, PRESS }

## De quanto em quanto tempo (s) repensa, e o mínimo (s) numa postura.
const THINK_EVERY := 0.2
const COMMIT := 0.45
## Velocidade (px/s) a partir da qual conta que está mesmo recuando.
const MOVING := 6.0

var stance: Stance = Stance.HOLD
## Notas da última pensada, por postura (para teste e depuração).
var scores: Array[float] = [0.0, 0.0, 0.0, 0.0]

var _enemy: Enemy
var _temper: EnemyTemper
var _think_left: float = 0.0
var _commit_left: float = 0.0
## Cansaço de recuar (0 descansado, 1 esgotado).
var _fatigue: float = 0.0
## Tempo (s) que ainda fica de pé firme, sem recuar.
var _stand_left: float = 0.0
## Há quanto tempo (s) não tem tiro possível, e por quanto ainda pode
## largar o posto.
var _blind_time: float = 0.0
var _release_left: float = 0.0
var _approach: bool = false


func _init(enemy: Enemy, temper: EnemyTemper) -> void:
	_enemy = enemy
	_temper = temper


## Chamado todo quadro de física pelo Chase, com o vetor até o alvo.
func update(delta: float, to_target: Vector2) -> void:
	var away := _away(to_target)
	var retreating := stance == Stance.RETREAT and _enemy.velocity.x * away > MOVING
	if retreating:
		_fatigue += delta / maxf(_temper.retreat_stamina, 0.05)
		if _fatigue >= 1.0:
			_plant()
	else:
		_fatigue = maxf(_fatigue - delta / maxf(_temper.retreat_rest, 0.05), 0.0)
	_stand_left = maxf(_stand_left - delta, 0.0)
	_release_left = maxf(_release_left - delta, 0.0)
	_commit_left -= delta
	_think_left -= delta
	if _think_left <= 0.0:
		_think_left = THINK_EVERY
		_think(to_target, away, THINK_EVERY)


## Distância (px) do alvo em que quer ficar agora, estando a [param distance].
func goal_distance(distance: float) -> float:
	var shot := _enemy.shot_move()
	match stance:
		Stance.RETREAT:
			return _near(shot) + _temper.retreat_step
		Stance.PRESS:
			return _enemy.melee_engage()
		Stance.ADVANCE:
			if _approach:
				# Tem distância mas não tem tiro (algo na frente): chega mais.
				return maxf(_near(shot) + _temper.retreat_step, distance - 60.0)
			return _far(shot) - 20.0
	return distance


## Pode sair do piso em que está (descer de beirada) atrás do alvo?
func may_leave_floor() -> bool:
	return not _temper.holds_ground or _release_left > 0.0


## Está de pé firme (cansou de recuar ou foi encurralado).
func standing_ground() -> bool:
	return _stand_left > 0.0


func _plant() -> void:
	_fatigue = 0.0
	_stand_left = _temper.stand_time
	_commit_left = 0.0
	_think_left = 0.0


func _think(to_target: Vector2, away: float, elapsed: float) -> void:
	var distance := absf(to_target.x)
	var shot := _enemy.shot_move()
	var near := _near(shot)
	var far := _far(shot)
	var too_close := distance < near
	var reach := shot.height if shot != null and shot.height > 0.0 else _enemy.height_tolerance
	var in_height := absf(to_target.y) <= reach
	# Sem tiro possível daqui: longe demais, alto/baixo demais ou algo na frente.
	var blind := distance > far or not in_height \
			or (not too_close and shot != null and not _enemy.shot_clear())
	_approach = blind and distance <= far
	if blind:
		_blind_time += elapsed
		if _blind_time >= _temper.patience:
			_blind_time = 0.0
			_release_left = _temper.release_time
	else:
		_blind_time = 0.0
	var cornered := _enemy.is_on_floor() and (not _enemy.floor_ahead(away) or _enemy.wall_ahead(away))
	if cornered and stance == Stance.RETREAT:
		_stand_left = maxf(_stand_left, _temper.stand_time)
	var firm := cornered or _stand_left > 0.0

	scores[Stance.HOLD] = 0.5
	scores[Stance.ADVANCE] = 0.7 if blind else 0.0
	scores[Stance.RETREAT] = 0.0
	scores[Stance.PRESS] = 0.0
	if too_close:
		# Quanto mais dentro do espaço dele, mais vontade de abrir.
		var closeness := 1.0 - distance / maxf(near, 1.0)
		scores[Stance.HOLD] = 0.3
		scores[Stance.RETREAT] = 0.0 if firm else 0.6 + 0.4 * closeness
		if _enemy.melee_engage() > 0.0:
			scores[Stance.PRESS] = (0.75 if firm else 0.2) + 0.2 * closeness
	var best := stance
	var best_score := scores[stance] + (0.1 if _commit_left > 0.0 else 0.0)
	for candidate: int in scores.size():
		if scores[candidate] > best_score:
			best_score = scores[candidate]
			best = candidate as Stance
	if best != stance:
		stance = best
		_commit_left = COMMIT


func _away(to_target: Vector2) -> float:
	return -signf(to_target.x) if absf(to_target.x) > 1.0 else -_enemy.facing.x


func _near(shot: EnemyMove) -> float:
	return (shot.min_range if shot != null else 0.0) + _temper.near_margin


func _far(shot: EnemyMove) -> float:
	return (shot.max_range if shot != null else _enemy.attack_range) - _temper.far_margin
