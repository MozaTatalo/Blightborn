extends SceneTree
## Varredura de peças fora de lugar: confere, em todas as salas (mapa aberto
## e raids), se cada peça de cenário e cada miudeza está apoiada num piso
## (maciço ou plataforma) e se nenhuma laje de degrau atravessa uma peça.
## Peça pendurada (hang) e fachada de porta ficam de fora.
##
## Uso: godot --headless -s tools/tests/prop_support.gd
## Sai com erro se achar alguma coisa.

## Peças presas à parede do fundo: não precisam de piso.
const WALL_MOUNTED: Array[StringName] = [&"wall_torch", &"ivy", &"hanged_man"]
## Entulho e alvenaria: pesados demais para ficar em cima de tábua.
const HEAVY: Array[StringName] = [&"floor_collapse", &"rubble_1", &"rubble_2", &"rock_rubble", &"skull_pile", &"pillar", &"statue", &"tombstones"]
const TOLERANCE := 2.0


func _initialize() -> void:
	var atlas: Script = load("res://src/world/rooms/world_atlas.gd")
	var missions: Script = load("res://src/systems/missions/mission_rooms.gd")
	var catalog: Script = load("res://src/systems/missions/mission_catalog.gd")
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/tilesets/props.json"))["props"]
	var rooms: Array = []
	for id: StringName in atlas.get_script_constant_map().get("ROOMS", []):
		rooms.append(atlas.call(&"build", id))
	for mission: Object in catalog.call(&"all"):
		for stage: int in int(mission.get(&"rooms")):
			rooms.append(missions.call(&"build", missions.call(&"room_id", mission.get(&"id"), stage)))
	var problems := 0
	for room: Object in rooms:
		if room == null:
			continue
		var solids: Array = room.get(&"solids")
		var platforms: Array = room.get(&"platforms")
		var size: Vector2 = room.get(&"size")
		for kind: String in ["props", "decals"]:
			for piece: Dictionary in room.get(kind):
				if piece.get("hang", false) or piece.get("over", false) or WALL_MOUNTED.has(piece["name"]):
					continue
				var at: Vector2 = piece["at"]
				# Fachadas de porta ficam na borda, metade para fora.
				if at.x <= 2.0 or at.x >= size.x - 2.0:
					continue
				if not info.has(String(piece["name"])) and kind == "props":
					print("%s: a peça '%s' não existe (não é desenhada)" % [room.get(&"id"), piece["name"]])
					problems += 1
					continue
				if not _supported(at, solids, platforms):
					print("%s: %s '%s' em x=%d, altura %d, sem piso embaixo" % [room.get(&"id"), kind, piece["name"], at.x, -at.y])
					problems += 1
				if kind != "props":
					continue
				if HEAVY.has(piece["name"]) and not _supported(at, solids, []):
					print("%s: a peça '%s' em x=%d, altura %d, é pesada demais para ficar em cima de tábua" % [room.get(&"id"), piece["name"], at.x, -at.y])
					problems += 1
				var region: Array = info[String(piece["name"])]["region"]
				var body := Rect2(at.x - float(region[2]) * 0.3, at.y - float(region[3]) + 4.0, float(region[2]) * 0.6, float(region[3]) - 8.0)
				for platform: Dictionary in platforms:
					if platform.get("style", &"beam") != &"ledge":
						continue
					var slab := Rect2(float(platform["x"]), -float(platform["height"]), float(platform["width"]), 14.0)
					if slab.intersects(body):
						print("%s: a peça '%s' em x=%d, altura %d, é atravessada por um degrau de pedra (x=%d, altura %d)" % [
							room.get(&"id"), piece["name"], at.x, -at.y, slab.position.x, -slab.position.y])
						problems += 1
	print("peças fora de lugar: %d" % problems)
	quit(1 if problems > 0 else 0)


func _supported(at: Vector2, solids: Array, platforms: Array) -> bool:
	for solid: Rect2 in solids:
		if at.x >= solid.position.x - 1.0 and at.x <= solid.end.x + 1.0 and absf(solid.position.y - at.y) <= TOLERANCE:
			return true
	for platform: Dictionary in platforms:
		var left := float(platform["x"])
		if at.x >= left - 1.0 and at.x <= left + float(platform["width"]) + 1.0 and absf(-float(platform["height"]) - at.y) <= TOLERANCE:
			return true
	return false
