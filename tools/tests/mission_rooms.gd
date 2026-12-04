extends SceneTree
## Confere as salas das missões: todas existem, as passagens se encaixam,
## cada tipo de morador tem cena e toda plataforma dá para alcançar.
##
## Uso: godot --headless -s tools/tests/mission_rooms.gd


func _initialize() -> void:
	var rooms: GDScript = load("res://src/systems/missions/mission_rooms.gd")
	var catalog: GDScript = load("res://src/systems/missions/mission_catalog.gd")
	var population: GDScript = load("res://src/world/rooms/room_population.gd")
	var problems: PackedStringArray = rooms.call(&"check")
	var scenes: Dictionary = population.get_script_constant_map()["SCENES"]
	var count := 0
	for mission: RefCounted in catalog.call(&"all"):
		for stage: int in int(mission.get(&"rooms")):
			var room: RefCounted = rooms.call(&"build", mission.call(&"room_id", stage))
			if room == null:
				continue
			count += 1
			var spawns: Array = room.get(&"spawns")
			for spawn: RefCounted in spawns:
				if not scenes.has(spawn.get(&"kind")):
					problems.append("%s: tipo sem cena '%s'" % [room.get(&"id"), spawn.get(&"kind")])
			print("%-14s %-22s %4dx%-4d moradores=%d grade=%s defesa=%s" % [room.get(&"id"), room.get(&"title"),
				int(room.get(&"size").x), int(room.get(&"size").y), spawns.size(), room.get(&"gate"), room.call(&"has_ward")])
	for problem: String in problems:
		print("PROBLEMA: %s" % problem)
	print("SALAS DE MISSAO: %d   %s" % [count, "OK" if problems.is_empty() else "FALHOU"])
	quit(0 if problems.is_empty() else 1)
