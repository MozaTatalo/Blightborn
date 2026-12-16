extends SceneTree
## Árvore só existe em chão de terra (Italo, 2026-12-16): confere, em todas
## as salas (mapa aberto e raids), se cada árvore está em cima de chão maciço
## (add_ground, que desce até o fim da tela) de sala com piso de terra, e não
## em laje solta, plataforma ou tábua.
##
## Uso: godot --headless -s tools/tests/tree_ground.gd
## Sai com erro se achar alguma.

const TOLERANCE := 2.0
## Chão de terra: &"soil" (terra batida das salas de fora, ramo do chão de
## terra); &"earth" enquanto esse ramo não chega na main.
const DIRT: Array[StringName] = [&"soil", &"earth"]


func _initialize() -> void:
	var atlas: Script = load("res://src/world/rooms/world_atlas.gd")
	var missions: Script = load("res://src/systems/missions/mission_rooms.gd")
	var catalog: Script = load("res://src/systems/missions/mission_catalog.gd")
	var rooms: Array = []
	for id: StringName in atlas.get_script_constant_map().get("ROOMS", []):
		rooms.append(atlas.call(&"build", id))
	for mission: Object in catalog.call(&"all"):
		for stage: int in int(mission.get(&"rooms")):
			rooms.append(missions.call(&"build", missions.call(&"room_id", mission.get(&"id"), stage)))
	var problems := 0
	var trees := 0
	for room: Object in rooms:
		if room == null:
			continue
		for piece: Dictionary in room.get(&"props"):
			if not String(piece["name"]).begins_with("dead_tree"):
				continue
			trees += 1
			var at: Vector2 = piece["at"]
			var where := "%s: árvore '%s' em x=%d, altura %d" % [room.get(&"id"), piece["name"], at.x, -at.y]
			if not DIRT.has(room.get(&"floor")):
				print("%s: a sala não tem chão de terra (floor = %s)" % [where, room.get(&"floor")])
				problems += 1
				continue
			if not _on_ground(at, room.get(&"solids")):
				print("%s: não está em cima de chão maciço (laje, tábua ou nada)" % where)
				problems += 1
	print("árvores: %d, fora da terra: %d" % [trees, problems])
	quit(1 if problems > 0 else 0)


## Chão maciço: o sólido do add_ground desce até sumir da tela.
func _on_ground(at: Vector2, solids: Array) -> bool:
	for solid: Rect2 in solids:
		if solid.size.y < 90.0:
			continue
		if at.x >= solid.position.x and at.x <= solid.end.x and absf(solid.position.y - at.y) <= TOLERANCE:
			return true
	return false
