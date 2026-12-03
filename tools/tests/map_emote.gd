extends SceneTree
## Abrir o mapa (M ou Tab) faz o herói olhar o mapa dele; ao fechar ele
## continua olhando até o jogador se mexer. Abrir andando espera ele parar. Confere numa sala do mundo.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/map_emote.gd
## Com uma pasta depois de "--", guarda capturas (xvfb-run, opengl3).

var _frame: int = 0
var _failures: int = 0
var _folder: String = ""
var _wait: int = 0
## Com "local" nos argumentos, não espera o servidor.
var _local: bool = false

const WAIT_FOR_SERVER := 1200


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--"):
			continue
		if arg == "local":
			_local = true
		else:
			_folder = arg
	root.get_node(^"WorldState").set(&"room_id", &"dry_cistern")
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_frame)


func _on_frame() -> void:
	var hero := get_first_node_in_group(&"hero")
	if hero == null or not hero.is_node_ready():
		return
	# Espera a sala do servidor (ou desiste e confere com o herói local).
	_wait += 1
	if _frame == 0 and hero.get(&"local_control") and _wait < WAIT_FOR_SERVER and not _local:
		return
	if _frame == 0:
		print("herói %s" % ("local, sem servidor" if hero.get(&"local_control") else "na sala do servidor"))
	_frame += 1
	var layer := root.get_node(^"MapLayer")
	match _frame:
		120:
			layer.call(&"open")
		240:
			_expect(hero, "mapa aberto", true)
			_shot("aberto")
		250:
			layer.call(&"close")
		290:
			_expect(hero, "mapa fechado, segue olhando", true)
			_shot("fechado")
		300:
			_press(&"move_right", true)
		320:
			_expect(hero, "andou", false)
		330:
			layer.call(&"open")
			_press(&"move_right", false)
		450:
			_expect(hero, "aberto andando", true)
		460:
			layer.call(&"close")
		500:
			_expect(hero, "fechado de novo, segue olhando", true)
			print("gesto do mapa: %s" % ("tudo certo" if _failures == 0 else "%d falhas" % _failures))
			quit(1 if _failures > 0 else 0)


func _expect(hero: Node, label: String, emoting: bool) -> void:
	var state: StringName = hero.get(&"state_machine").call(&"get_current_state_name")
	var ok: bool = bool(hero.call(&"is_emoting", &"map")) == emoting
	_failures += 0 if ok else 1
	print("%s %s: estado %s pos %s" % ["ok  " if ok else "FALHA", label, state, hero.get(&"global_position")])


func _press(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func _shot(shot_name: String) -> void:
	if _folder != "":
		root.get_texture().get_image().save_png("%s/mapa-%s.png" % [_folder, shot_name])
