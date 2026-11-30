class_name NavGrid
extends RefCounted
## Grade de navegação do mapa (uma casa por célula de 16 unidades de chão).
##
## Resolve duas perguntas dos inimigos sem custo por inimigo:
## - "dá para ir em linha reta até o alvo?" ([method has_clear_line]);
## - "se não dá, para que lado contornar?" (campo de fluxo: uma busca em
##   largura a partir do alvo, refeita só quando ele muda de célula).

const UNREACHABLE := 1 << 20
const NEIGHBORS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]

var bounds: Rect2i

var _walkable: PackedByteArray = []
var _distance: PackedInt32Array = []
var _goal: Vector2i = Vector2i(UNREACHABLE, UNREACHABLE)


func setup(cell_bounds: Rect2i) -> void:
	bounds = cell_bounds
	_walkable.resize(bounds.size.x * bounds.size.y)
	_walkable.fill(1)
	_distance.resize(_walkable.size())
	_distance.fill(UNREACHABLE)


func block_cell(cell: Vector2i) -> void:
	if bounds.has_point(cell):
		_walkable[_index(cell)] = 0


## Bloqueia as células tocadas por um retângulo do chão (centro e tamanho).
func block_rect(center: Vector2, size: Vector2) -> void:
	var from := MapLayout.cart_to_cell(center - size * 0.5)
	var to := MapLayout.cart_to_cell(center + size * 0.5)
	for x: int in range(from.x, to.x + 1):
		for y: int in range(from.y, to.y + 1):
			block_cell(Vector2i(x, y))


func is_walkable(cell: Vector2i) -> bool:
	return bounds.has_point(cell) and _walkable[_index(cell)] == 1


## Define o alvo (posição no chão) e refaz o campo se ele mudou de célula.
func set_goal(cart: Vector2) -> void:
	var cell := _nearest_walkable(MapLayout.cart_to_cell(cart))
	if cell == _goal:
		return
	_goal = cell
	_distance.fill(UNREACHABLE)
	if not is_walkable(cell):
		return
	var queue: Array[Vector2i] = [cell]
	_distance[_index(cell)] = 0
	var head := 0
	while head < queue.size():
		var current := queue[head]
		head += 1
		var next_distance := _distance[_index(current)] + 1
		for step: Vector2i in NEIGHBORS:
			var next := current + step
			if _can_step(current, step) and _distance[_index(next)] > next_distance:
				_distance[_index(next)] = next_distance
				queue.append(next)


## Passos até o alvo a partir da célula ([constant UNREACHABLE] se não chega).
func distance_at(cell: Vector2i) -> int:
	return _distance[_index(cell)] if bounds.has_point(cell) else UNREACHABLE


## Não há parede entre os dois pontos do chão?
func has_clear_line(from: Vector2, to: Vector2) -> bool:
	var steps := maxi(ceili(from.distance_to(to) / (MapLayout.CELL * 0.4)), 1)
	for i: int in steps + 1:
		if not is_walkable(MapLayout.cart_to_cell(from.lerp(to, float(i) / steps))):
			return false
	return true


## Direção no chão para ir de [param from] até [param to] desviando das
## paredes. Chama [method set_goal] por conta própria.
func steer(from: Vector2, to: Vector2) -> Vector2:
	var direct := from.direction_to(to)
	if has_clear_line(from, to):
		return direct
	set_goal(to)
	var cell := MapLayout.cart_to_cell(from)
	if not is_walkable(cell):
		return direct
	var best := cell
	var best_distance := distance_at(cell)
	for step: Vector2i in NEIGHBORS:
		if _can_step(cell, step) and distance_at(cell + step) < best_distance:
			best = cell + step
			best_distance = distance_at(cell + step)
	if best == cell:
		return direct
	return from.direction_to(MapLayout.cell_center(best))


## Células de onde se chega até [param cart] andando (para sortear surgimentos).
func reachable_cells(cart: Vector2) -> Array[Vector2i]:
	set_goal(cart)
	var cells: Array[Vector2i] = []
	for x: int in range(bounds.position.x, bounds.end.x):
		for y: int in range(bounds.position.y, bounds.end.y):
			var cell := Vector2i(x, y)
			if distance_at(cell) < UNREACHABLE:
				cells.append(cell)
	return cells


func _can_step(from: Vector2i, step: Vector2i) -> bool:
	if not is_walkable(from + step):
		return false
	# Diagonal só passa se os dois lados estiverem livres (não corta quina).
	if step.x != 0 and step.y != 0:
		return is_walkable(from + Vector2i(step.x, 0)) and is_walkable(from + Vector2i(0, step.y))
	return true


func _nearest_walkable(cell: Vector2i) -> Vector2i:
	if is_walkable(cell):
		return cell
	for step: Vector2i in NEIGHBORS:
		if is_walkable(cell + step):
			return cell + step
	return cell


func _index(cell: Vector2i) -> int:
	return (cell.y - bounds.position.y) * bounds.size.x + (cell.x - bounds.position.x)
