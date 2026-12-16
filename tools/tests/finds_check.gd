extends SceneTree
## Achados ([Finds]): ids únicos no mundo, cada um em cima de um piso de
## verdade (maciço ou plataforma na altura dele), a conta marca uma vez só,
## guarda no dicionário e 3 panos dão +1 atadura.
##
## Uso: godot --headless -s tools/tests/finds_check.gd


func _initialize() -> void:
	var ok := true
	var seen := {}
	var total := 0
	var atlas: Script = load("res://src/world/rooms/world_atlas.gd")
	var ids: Array = atlas.get_script_constant_map().get("ROOMS", []).duplicate()
	for room_id: StringName in ids:
		var layout: Object = atlas.call(&"build", room_id)
		for find: Dictionary in layout.get(&"finds"):
			total += 1
			if seen.has(find["id"]):
				print("FALHA id repetido: %s" % find["id"])
				ok = false
			seen[find["id"]] = true
			if not _on_floor(layout, find["at"]):
				print("FALHA %s não está em cima de piso (%s)" % [find["id"], find["at"]])
				ok = false
	print("achados no mundo: %d" % total)
	var account: Script = load("res://src/core/app/account_state.gd")
	var finds: Script = load("res://src/systems/progression/finds.gd")
	var cloth: StringName = finds.get_script_constant_map()["CLOTH"]
	var pouch: StringName = finds.get_script_constant_map()["ASH_POUCH"]
	var state: Object = account.new()
	ok = ok and _check("marca o primeiro", state.call(&"mark_found", &"a_0", cloth))
	ok = ok and _check("não marca de novo", not state.call(&"mark_found", &"a_0", cloth))
	state.call(&"mark_found", &"a_1", cloth)
	ok = ok and _check("2 panos ainda não dão atadura", state.call(&"bandage_bonus") == 0)
	state.call(&"mark_found", &"a_2", cloth)
	state.call(&"mark_found", &"a_3", pouch)
	ok = ok and _check("3 panos dão +1", state.call(&"bandage_bonus") == 1)
	var copy: Object = account.new()
	copy.call(&"load_dict", state.call(&"to_dict"))
	ok = ok and _check("vai e volta pelo dicionário", copy.call(&"has_found", &"a_3") and copy.call(&"bandage_bonus") == 1)
	ok = ok and _check("alcança de perto", finds.call(&"reaches", Vector2(10.0, -138.0), Vector2(0.0, -138.0)))
	ok = ok and _check("não alcança do andar de baixo", not finds.call(&"reaches", Vector2(0.0, 0.0), Vector2(0.0, -138.0)))
	print("PASSOU" if ok else "FALHOU")
	quit(0 if ok else 1)


func _check(label: String, value: bool) -> bool:
	print("%s %s" % ["ok   " if value else "FALHA", label])
	return value


func _on_floor(layout: Object, at: Vector2) -> bool:
	for solid: Rect2 in layout.get(&"solids"):
		if at.x >= solid.position.x and at.x <= solid.end.x and is_equal_approx(solid.position.y, at.y):
			return true
	for platform: Dictionary in layout.get(&"platforms"):
		var left := float(platform["x"])
		if at.x >= left and at.x <= left + float(platform["width"]) and is_equal_approx(-float(platform["height"]), at.y):
			return true
	return false
