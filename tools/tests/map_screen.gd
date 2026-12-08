extends SceneTree
## Tela de mapa: confere a carta do mundo (nenhuma sala em cima de outra),
## abre o mapa numa sala e no Refúgio, anda pela seleção e guarda capturas.
##
## Uso: xvfb-run -a godot --rendering-driver opengl3 -s tools/tests/map_screen.gd -- PASTA
## (sem PASTA, ou com --headless, só confere e não guarda captura).

var _frame: int = 0
var _folder: String = ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0] if not args.is_empty() else ""
	var chart: RefCounted = load("res://src/world/rooms/world_chart.gd").call(&"build")
	var rooms: Array = chart.get(&"rooms")
	var problems := 0
	for a: int in rooms.size():
		for b: int in range(a + 1, rooms.size()):
			if (chart.call(&"rect", rooms[a]) as Rect2).intersects(chart.call(&"rect", rooms[b])):
				print("ERRO: %s e %s se sobrepõem na carta" % [rooms[a], rooms[b]])
				problems += 1
	print("carta: %d salas, %d sobreposições, limites %s" % [rooms.size(), problems, chart.call(&"bounds")])
	root.get_node(^"WorldState").set(&"room_id", &"dry_cistern")
	change_scene_to_file("res://src/world/rooms/room.tscn")
	process_frame.connect(_on_frame)


func _on_frame() -> void:
	_frame += 1
	var profile := root.get_node(^"Profile")
	var layer := root.get_node(^"MapLayer")
	match _frame:
		30:
			layer.call(&"open")
			print("aberto na sala: %s" % layer.call(&"is_open"))
		50:
			_shot("mapa-parcial")
			_press(&"move_left")
		60:
			_shot("mapa-selecao")
			for room: StringName in [&"hanged_road", &"cemetery", &"ossuary", &"rampart", &"wall_breach", &"gravedigger_yard", &"the_pile", &"pile_gate"]:
				profile.call(&"explore", room)
			root.get_node(^"WorldState").call(&"apply_global_boss", true, 64)
		80:
			_shot("mapa-completo")
			layer.get_node(^"WorldMap").set(&"_selected", &"gravedigger_yard")
		85:
			_shot("mapa-raid-liberada")
			profile.get(&"state").call(&"complete_mission", &"last_rites")
		90:
			_shot("mapa-raid-feita")
			_press(&"map")
		95:
			print("fechado pela tecla: %s" % (not layer.call(&"is_open")))
			quit()


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)


func _shot(name: String) -> void:
	if _folder != "" and DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("%s/%s.png" % [_folder, name])
