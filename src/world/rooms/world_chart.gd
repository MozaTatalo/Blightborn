class_name WorldChart
extends RefCounted
## A carta do mundo: onde cada sala fica no papel, para a tela de mapa.
##
## Ninguém escreve posição à mão. A carta sai das passagens do
## [WorldAtlas]: a sala vizinha encosta na borda da passagem, alinhada pelo
## vão (a porta do leste de uma com a porta do oeste da outra, o poço de uma
## com o vão no teto da outra). Sala nova no atlas aparece aqui sozinha.
##
## Coordenadas da carta em px do jogo, com y para baixo: a origem de uma
## sala é o canto de baixo à esquerda dela (o ponto 0,0 do [RoomLayout]).

## Espaço entre duas salas vizinhas na carta (px do jogo).
const GAP := 90.0
## Altura do Refúgio na carta (ele não é um [RoomLayout]).
const REFUGE_HEIGHT := 300.0

## sala -> origem dela na carta.
var origins: Dictionary[StringName, Vector2] = {}
## sala -> layout (o Refúgio não tem).
var layouts: Dictionary[StringName, RoomLayout] = {}
## Todas as salas, na ordem do atlas, com o Refúgio na frente.
var rooms: Array[StringName] = []


static func build() -> WorldChart:
	var chart := WorldChart.new()
	for room_id: StringName in WorldAtlas.ROOMS:
		chart.layouts[room_id] = WorldAtlas.build(room_id)
	chart._place()
	return chart


## Retângulo da sala na carta.
func rect(room_id: StringName) -> Rect2:
	var room_size := size_of(room_id)
	return Rect2(origins[room_id] - Vector2(0.0, room_size.y), room_size)


func size_of(room_id: StringName) -> Vector2:
	if room_id == WorldAtlas.REFUGE:
		return Vector2(RefugeLayout.LENGTH, REFUGE_HEIGHT)
	return layouts[room_id].size


func title_of(room_id: StringName) -> String:
	return "Refúgio" if room_id == WorldAtlas.REFUGE else layouts[room_id].title


## Passagens da sala (as do Refúgio vêm do atlas).
func exits_of(room_id: StringName) -> Array[RoomExit]:
	var list: Array[RoomExit] = []
	if room_id == WorldAtlas.REFUGE:
		var out := WorldAtlas.refuge_exit()
		out.to = RoomLayout.DOOR_HEIGHT
		list.append(out)
	else:
		list.assign(layouts[room_id].exits.values())
	return list


## Ponto do meio de uma passagem, na carta.
func exit_point(room_id: StringName, exit: RoomExit) -> Vector2:
	return origins[room_id] + _exit_offset(size_of(room_id), exit)


## Retângulo que abraça a carta inteira.
func bounds() -> Rect2:
	var all := rect(rooms[0])
	for room_id: StringName in rooms:
		all = all.merge(rect(room_id))
	return all


## Ponto de uma sala (coordenadas dela) na carta.
func to_chart(room_id: StringName, point: Vector2) -> Vector2:
	return origins[room_id] + point


# --- Montagem ---------------------------------------------------------------------

## Espalha as salas a partir da primeira, seguindo as passagens. A primeira
## ligação que alcança uma sala decide o lugar dela. Atalhos
## ([member RoomExit.shortcut]) só valem para salas que nada mais alcança.
func _place() -> void:
	var first := WorldAtlas.FIRST_ROOM
	origins[first] = Vector2.ZERO
	for use_shortcuts: bool in [false, true]:
		var queue: Array[StringName] = []
		queue.assign(origins.keys())
		while not queue.is_empty():
			var room_id: StringName = queue.pop_front()
			for exit: RoomExit in exits_of(room_id):
				if origins.has(exit.to_room) or (exit.shortcut and not use_shortcuts):
					continue
				origins[exit.to_room] = _free_spot(exit.to_room, _neighbour_origin(room_id, exit))
				queue.append(exit.to_room)
	rooms = [WorldAtlas.REFUGE]
	for room_id: StringName in WorldAtlas.ROOMS:
		if origins.has(room_id):
			rooms.append(room_id)


## O mundo não é plano (passa-se por baixo da muralha, sobe-se por dentro de
## torres): a sala que cairia em cima de outra já posta desce na carta até
## ficar livre, e a ligação entre as duas sai torta.
func _free_spot(room_id: StringName, origin: Vector2) -> Vector2:
	var room_size := size_of(room_id)
	for attempt: int in 40:
		var here := Rect2(origin - Vector2(0.0, room_size.y), room_size).grow(GAP * 0.5 - 1.0)
		var clash := false
		for other: StringName in origins:
			if other == room_id:
				continue
			var there := rect(other)
			if here.intersects(there):
				origin.y = there.end.y + GAP + room_size.y
				clash = true
				break
		if not clash:
			return origin
	return origin


func _neighbour_origin(room_id: StringName, exit: RoomExit) -> Vector2:
	var here := origins[room_id]
	var here_size := size_of(room_id)
	var there_size := size_of(exit.to_room)
	var back := find_exit(exit.to_room, exit.to_exit)
	var back_from := back.from if back != null else 0.0
	var back_middle := (back.from + back.to) * 0.5 if back != null else there_size.x * 0.5
	match exit.edge:
		RoomExit.Edge.RIGHT:
			return Vector2(here.x + here_size.x + GAP, here.y - exit.from + back_from)
		RoomExit.Edge.LEFT:
			return Vector2(here.x - GAP - there_size.x, here.y - exit.from + back_from)
		RoomExit.Edge.TOP:
			return Vector2(here.x + (exit.from + exit.to) * 0.5 - back_middle, here.y - here_size.y - GAP)
		_:
			return Vector2(here.x + (exit.from + exit.to) * 0.5 - back_middle, here.y + there_size.y + GAP)


func find_exit(room_id: StringName, exit_id: StringName) -> RoomExit:
	for exit: RoomExit in exits_of(room_id):
		if exit.id == exit_id:
			return exit
	return null


## Meio do vão, a partir da origem da sala.
static func _exit_offset(room_size: Vector2, exit: RoomExit) -> Vector2:
	var middle := (exit.from + exit.to) * 0.5
	match exit.edge:
		RoomExit.Edge.LEFT:
			return Vector2(0.0, -middle)
		RoomExit.Edge.RIGHT:
			return Vector2(room_size.x, -middle)
		RoomExit.Edge.TOP:
			return Vector2(middle, -room_size.y)
		_:
			return Vector2(middle, 0.0)
