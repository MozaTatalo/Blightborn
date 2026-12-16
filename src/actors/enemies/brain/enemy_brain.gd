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
## Lado do alvo (-1 ou +1) para onde está dando a volta; 0 = não está.
var post: float = 0.0
var _flank_left: float = 0.0
var _flank_rest: float = 0.0
## Fúria (s que faltam) e a última atadura do alvo que já viu.
var _frenzy_left: float = 0.0
var _mend_seen: int = 0
## Alvo no chão, levantando (não adianta bater).
var _target_down: bool = false
## Escolha de golpe: o último que saiu, quando cada um saiu (quadro de
## física), quantos saíram em sequência e até quantos vai antes de respirar.
var _last_move: StringName = &""
var _used_at: Dictionary[StringName, int] = {}
var _chain: int = 0
var _chain_limit: int = 2
var _struck: bool = false
var _breather_left: float = 0.0
var _quick_left: float = 0.0
var _idle_time: float = 0.0
var _allies: int = 0


func _init(enemy: Enemy, temper: EnemyTemper) -> void:
	_enemy = enemy
	_temper = temper
	# O bando não pensa todo no mesmo quadro.
	_think_left = randf() * THINK_EVERY
	_chain_limit = randi_range(temper.chain_min, maxi(temper.chain_max, temper.chain_min))


## Chamado todo quadro de física pelo Chase, com o vetor até o alvo.
func update(delta: float, to_target: Vector2) -> void:
	if not _temper.keeps_distance:
		_update_brawler(delta, to_target)
		return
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


## Briga de longe (segura a faixa do tiro) ou de perto.
func keeps_distance() -> bool:
	return _temper.keeps_distance


## Em fúria: vem para cima sem hesitar (o alvo acabou de se curar).
func eager() -> bool:
	return _frenzy_left > 0.0


## O alvo está caído e ele prefere esperar a bater no vazio.
func waiting_downed() -> bool:
	return _target_down and _temper.waits_downed


## Respirando depois de uma sequência de golpes: não ataca.
func holding() -> bool:
	return _breather_left > 0.0


## Acabou de bater e ainda está na sequência: o próximo golpe sai sem hesitar.
func quick() -> bool:
	return _quick_left > 0.0 or eager()


## Distância (px) em que a briga de perto quer ficar; [param usual] é a do
## repertório ([method Enemy.stand_off]) e [param waiting] a de quem espera.
func brawl_distance(usual: float, waiting: float, close: float) -> float:
	if waiting_downed() or holding():
		return waiting
	if eager():
		return close
	if _temper.rear_distance > 0.0 and _allies > 0:
		return _temper.rear_distance
	return usual


## Um golpe saiu ([method Enemy.rest_move] avisa).
func note_move(move: EnemyMove) -> void:
	_last_move = move.id
	_used_at[move.id] = Engine.get_physics_frames()
	_chain += 1
	_struck = true


## O melhor entre os golpes que cabem agora ([param candidates], na ordem do
## repertório), ou null se nenhum vale a pena (ou está respirando).
func choose(candidates: Array[EnemyMove], offset: Vector2) -> EnemyMove:
	if holding() or candidates.is_empty():
		return null
	var best: EnemyMove = null
	var best_score := 0.3
	for index: int in candidates.size():
		var score := _rate(candidates[index], absf(offset.x)) + 0.05 * (candidates.size() - index)
		if score > best_score:
			best_score = score
			best = candidates[index]
	return best


func _rate(move: EnemyMove, distance: float) -> float:
	var score := 1.0 + randf_range(-0.15, 0.15)
	# Variedade: não repete o último; o que não sai há tempo ganha vez.
	if move.id == _last_move:
		score *= 0.3
	var rested := 12.0
	if _used_at.has(move.id):
		rested = float(Engine.get_physics_frames() - _used_at[move.id]) / Engine.physics_ticks_per_second
	score += minf(rested / 12.0, 1.0) * 0.4
	# Golpe de longe vale mais com o alvo longe.
	if move.min_range >= 100.0 and move.max_range > move.min_range:
		score += 0.4 * clampf((distance - move.min_range) / (move.max_range - move.min_range), 0.0, 1.0)
	# Levantar os mortos: sozinho quer muito; com lacaios vivos, não.
	if move.special == &"raise_dead":
		score += 0.8 if _allies == 0 else -0.6 * _allies
	# Laço: com o bando vivo, puxa o alvo para o meio dele; e é a resposta
	# para quem se cura de longe.
	if move.special == &"lasso" or move.special == &"hang":
		score += (0.3 if _allies > 0 else 0.0) + (0.6 if eager() else 0.0)
	# Alvo acabou de se curar: o golpe mais rápido.
	if eager():
		score += 0.5 / maxf(move.windup_scale, 0.3) - (0.6 if move.special == &"raise_dead" else 0.0)
	# Alvo no ar: golpe rente ao chão passa por baixo.
	if not _enemy.target_grounded() and (move.ground_reach > 0.0 or move.wave_range > 0.0):
		score -= 0.5
	return score


func _count_allies() -> int:
	var count := 0
	for node: Node in Scope.nodes(_enemy, &"enemies"):
		var ally := node as Enemy
		if ally != null and ally != _enemy and ally.faction == _enemy.faction and not ally.health.is_dead \
				and not ally.is_hanging():
			count += 1
	return count


## Ritmo da sequência: conta os golpes e, no limite, respira.
func _keep_rhythm(delta: float) -> void:
	_breather_left = maxf(_breather_left - delta, 0.0)
	_quick_left = maxf(_quick_left - delta, 0.0)
	if _struck:
		# Primeira volta ao Chase depois de um golpe.
		_struck = false
		_idle_time = 0.0
		if _chain >= _chain_limit:
			_chain = 0
			_chain_limit = randi_range(_temper.chain_min, maxi(_temper.chain_max, _temper.chain_min))
			var raging := _enemy.health.current_health * 2 < _enemy.health.max_health
			_breather_left = _temper.breather_rage if raging else _temper.breather
		else:
			_quick_left = 0.8
		return
	_idle_time += delta
	if _idle_time > 3.0:
		_chain = 0
	if eager():
		_breather_left = 0.0


## Pode sair do piso em que está (descer de beirada) atrás do alvo?
func may_leave_floor() -> bool:
	return not _temper.holds_ground or _release_left > 0.0


## Está de pé firme (cansou de recuar ou foi encurralado).
func standing_ground() -> bool:
	return _stand_left > 0.0


# --- Briga de perto -------------------------------------------------------------

func _update_brawler(delta: float, to_target: Vector2) -> void:
	_frenzy_left = maxf(_frenzy_left - delta, 0.0)
	_flank_rest = maxf(_flank_rest - delta, 0.0)
	if _temper.scores_moves:
		_keep_rhythm(delta)
	if post != 0.0:
		_flank_left -= delta
		var arrived := signf(-to_target.x) == post and absf(to_target.x) > 20.0
		if arrived or _flank_left <= 0.0 or eager():
			post = 0.0
			_flank_rest = _temper.flank_rest
	_think_left -= delta
	if _think_left > 0.0:
		return
	_think_left = THINK_EVERY
	var target := _enemy.target()
	_target_down = _is_down(target)
	_allies = _count_allies()
	_watch_mend(target, to_target)
	if post == 0.0 and _temper.flanks and _flank_rest <= 0.0 and not eager() \
			and _enemy.is_on_floor() and absf(to_target.y) <= _enemy.height_tolerance \
			and _should_flank(target, to_target):
		post = signf(to_target.x)
		_flank_left = _temper.flank_timeout


## O alvo usou a atadura agora? Sorteia a fúria uma vez por atadura.
func _watch_mend(target: Node2D, to_target: Vector2) -> void:
	var mend: int = target.get_meta(Enemy.MENDED_META, 0)
	if mend == _mend_seen:
		return
	_mend_seen = mend
	if absf(to_target.x) <= _temper.frenzy_range and randf() < _temper.heal_frenzy:
		_frenzy_left = _temper.frenzy_time


static func _is_down(target: Node2D) -> bool:
	var hero := target as Hero
	if hero == null or hero.state_machine == null:
		return false
	return hero.state_machine.get_current_state_name() in [&"Knockdown", &"GetUp"]


## O bando está todo do meu lado e sou eu o de trás: vale dar a volta. Conta
## como "do outro lado" quem já está indo para lá.
func _should_flank(target: Node2D, to_target: Vector2) -> bool:
	var my_side := signf(-to_target.x)
	if my_side == 0.0:
		return false
	var mine := 0
	var others := 0
	for node: Node in Scope.nodes(_enemy, &"enemies"):
		var ally := node as Enemy
		if ally == null or ally == _enemy or ally.faction != _enemy.faction or ally.target() != target \
				or ally.health.is_dead or absf(ally.global_position.y - _enemy.global_position.y) > 40.0:
			continue
		var side := signf(ally.global_position.x - target.global_position.x)
		var ally_mind := ally.mind()
		if ally_mind != null and ally_mind.post != 0.0:
			side = ally_mind.post
		if side != my_side:
			others += 1
			continue
		mine += 1
		# Quem dá a volta é o de trás; o da frente segue na briga.
		if absf(ally.global_position.x - target.global_position.x) > absf(to_target.x):
			return false
	return mine >= others + 1


# --- Briga de longe -------------------------------------------------------------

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
	# Alvo em outro andar não entra "no espaço dele" pelo lado: conta a
	# distância de verdade (quem está embaixo, colado na beira, está longe).
	var level := absf(to_target.y) <= _enemy.height_tolerance
	var gap := distance if level else to_target.length()
	var too_close := gap < near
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
		var closeness := 1.0 - gap / maxf(near, 1.0)
		scores[Stance.HOLD] = 0.3
		scores[Stance.RETREAT] = 0.0 if firm else 0.6 + 0.4 * closeness
		# Partir para cima só com o alvo no mesmo andar (senão o golpe não pega).
		if level and _enemy.melee_engage() > 0.0:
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
