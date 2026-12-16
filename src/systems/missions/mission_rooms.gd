class_name MissionRooms
extends RefCounted
## As salas das missões: quais existem e como se enfileiram.
##
## Cada missão tem um script em [code]src/world/rooms/layouts/missions/[/code]
## que monta as salas dela, uma por número. A sala [code]n[/code] da missão
## [code]x[/code] se chama [code]x_n[/code] (a primeira é a 1). Toda sala
## tem a chegada à esquerda ([constant ENTRY], que nunca se abre) e, menos a
## última, a passagem da frente à direita ([constant EXIT]), barrada até a
## sala ser limpa. Sala nova = um caso a mais no script da missão e
## [member MissionData.rooms] maior.

const ENTRY := &"in"
const EXIT := &"out"
## O portão levadiço de toda porta de raid, a da sala do chefe também
## (Italo, 2026-12-11): a fachada sem a grade ([RoomGate] desenha a grade
## subindo), a mesma com a grade no chão (a porta por onde se chegou, que
## fecha atrás do grupo) e a de grade erguida (porta que já se pode cruzar).
const DOOR := &"gate_raid"
const DOOR_SHUT := &"gate_raid_shut"
const DOOR_OPEN := &"gate_cistern"
## Tipo dos que chegam em onda num final de defesa: sabem sempre onde o
## grupo e a pira estão.
const SWARM := &"husk_swarm"


static func room_id(mission_id: StringName, stage: int) -> StringName:
	return StringName("%s_%d" % [mission_id, stage + 1])


## A missão e o número (0 = primeira) da sala [param id], ou [code]{}[/code]
## se não é sala de missão.
static func parse(id: StringName) -> Dictionary:
	var text := String(id)
	var cut := text.rfind("_")
	if cut <= 0 or not text.substr(cut + 1).is_valid_int():
		return {}
	var mission := MissionCatalog.find(StringName(text.left(cut)))
	var stage := text.substr(cut + 1).to_int() - 1
	if mission == null or stage < 0 or stage >= mission.rooms:
		return {}
	return {"mission": mission, "stage": stage}


static func has(id: StringName) -> bool:
	return not parse(id).is_empty()


## Monta a sala [param id], ou [code]null[/code] se não é sala de missão.
static func build(id: StringName) -> RoomLayout:
	var found := parse(id)
	if found.is_empty():
		return null
	var mission: MissionData = found["mission"]
	var stage: int = found["stage"]
	var layout: RoomLayout
	match mission.id:
		&"last_rites":
			layout = LastRitesRooms.build(mission, stage)
		&"tower_trial":
			layout = TowerTrialRooms.build(mission, stage)
		&"castle_gate":
			layout = CastleGateRooms.build(mission, stage)
	if layout != null:
		layout.sealed = true
	return layout


## A casca de uma sala de missão: nome, tamanho, a chegada à esquerda (com
## o piso a [param in_height] do chão) e, se não for a última, a passagem
## da frente à direita (piso a [param out_height]).
static func frame(mission: MissionData, stage: int, title: String, subtitle: String, size: Vector2,
		in_height: float = 0.0, out_height: float = 0.0) -> RoomLayout:
	var room := RoomLayout.new()
	room.id = room_id(mission.id, stage)
	room.title = title
	room.subtitle = subtitle
	room.size = size
	room.sealed = true
	room.add_side_exit(ENTRY, RoomExit.Edge.LEFT, in_height, &"", &"")
	# Cada porta é a mesma peça dos dois lados, cortada ao meio pela borda:
	# a saída de uma sala é a chegada da seguinte.
	var last := mission.rooms - 1
	if stage > 0:
		room.add_facade(DOOR_SHUT, 0.0, in_height)
	if stage < last:
		room.add_side_exit(EXIT, RoomExit.Edge.RIGHT, out_height, room_id(mission.id, stage + 1), ENTRY, "adiante")
		room.gate = EXIT
		room.add_facade(DOOR, size.x, out_height)
		room.add_gateway(EXIT, 30.0, 68.0, false, 151.0)
	return room


## Carcaças comuns: cada item é [x, altura, ronda].
static func husks(room: RoomLayout, places: Array) -> void:
	for place: Array in places:
		room.add_spawn(StringName("husk_%d" % room.spawns.size()), &"husk", float(place[0]), float(place[1]),
			float(place[2]) if place.size() > 2 else 60.0)


## Uma onda da defesa: no instante [param at_time], uma carcaça em cada x.
static func wave(room: RoomLayout, at_time: float, places: Array) -> void:
	for x: float in places:
		room.add_wave(StringName("wave_%d" % room.spawns.size()), SWARM, at_time, x)


## Confere todas as salas de todas as missões: existem, as passagens se
## encaixam e ninguém repete nome. Devolve os problemas (vazio = tudo certo).
static func check() -> PackedStringArray:
	var problems: PackedStringArray = []
	for mission: MissionData in MissionCatalog.all():
		for stage: int in mission.rooms:
			var id := room_id(mission.id, stage)
			var room := build(id)
			if room == null:
				problems.append("%s: a sala não existe" % id)
				continue
			var last := stage == mission.rooms - 1
			if not room.exits.has(ENTRY):
				problems.append("%s: falta a chegada" % id)
			if last == room.exits.has(EXIT):
				problems.append("%s: %s" % [id, "a última sala não tem passagem da frente" if last else "falta a passagem da frente"])
			if room.spawns.size() > 250:
				problems.append("%s: moradores demais" % id)
			var ids := {}
			var boss := false
			for spawn: RoomSpawn in room.spawns:
				if ids.has(spawn.id):
					problems.append("%s: morador repetido '%s'" % [id, spawn.id])
				ids[spawn.id] = true
				boss = boss or spawn.is_boss
			if last and mission.goal == MissionData.Goal.BOSS and not boss:
				problems.append("%s: o final é um chefe, e a sala não tem" % id)
			if last and mission.goal == MissionData.Goal.DEFEND and not room.has_ward():
				problems.append("%s: o final é uma defesa, e não há o que defender" % id)
	return problems
