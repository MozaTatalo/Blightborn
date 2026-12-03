extends SceneTree
## Escadas em rampa do Refúgio: o herói sobe ao andaime andando, cai da ponta
## dele, passa por cima do alçapão sem descer, desce à adega segurando
## "baixo" e volta ao pátio pela mesma escada.
##
## Uso: godot --headless -s tools/tests/stairs.gd
## (com xvfb e uma PASTA depois de "--", guarda capturas de cada andar).

const DECK := -112.0
const CELLAR := 128.0

var _frame: int = 0
var _phase: int = 0
var _phase_frames: int = 0
var _folder: String = ""
var _failed: bool = false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0] if not args.is_empty() else ""
	change_scene_to_file("res://src/world/lobby/lobby.tscn")
	process_frame.connect(_on_frame)


func _hero() -> Node2D:
	return current_scene.get(&"hero") as Node2D


func _x() -> float:
	return (current_scene.get(&"map") as Node2D).to_local(_hero().global_position).x


func _y() -> float:
	return (current_scene.get(&"map") as Node2D).to_local(_hero().global_position).y


func _hold(actions: Array) -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_down"]:
		if actions.has(action):
			Input.action_press(action)
		else:
			Input.action_release(action)


func _next(note: String, ok: bool) -> void:
	print("%s: %s  (x=%.0f y=%.0f, %d quadros)" % ["ok" if ok else "FALHOU", note, _x(), _y(), _phase_frames])
	_failed = _failed or not ok
	if _folder != "" and DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("%s/escada-%d.png" % [_folder, _phase])
	_phase += 1
	_phase_frames = 0


func _on_frame() -> void:
	_frame += 1
	if _frame < 120 or current_scene == null or _hero() == null:
		return
	# Conta nova: responde a pergunta do nome para o herói ficar livre.
	for prompt: Node in root.get_node(^"Net").get_children():
		if prompt.has_signal(&"chosen"):
			prompt.emit_signal(&"chosen", "Teste")
			prompt.free()
			_hero().process_mode = Node.PROCESS_MODE_INHERIT
	_phase_frames += 1
	if _phase_frames > 6000:
		_next("tempo esgotado na fase %d" % _phase, false)
		_phase = 99
	match _phase:
		0:  # até a ponta esquerda, passando por baixo da escada
			_hold([&"move_left"])
			if _x() < 16.0:
				_next("passou por baixo da escada até a ponta", absf(_y()) < 2.0)
		1:  # sobe a rampa andando
			_hold([&"move_right"])
			if _x() > 260.0:
				_next("subiu ao andaime andando", absf(_y() - DECK) < 3.0)
		2:  # cai da ponta do andaime e segue até o alçapão
			_hold([&"move_right"])
			if _x() > 1700.0:
				_next("andou por cima do alçapão sem descer", absf(_y()) < 2.0)
		3:  # volta e desce segurando baixo
			_hold([&"move_left", &"move_down"])
			if _x() < 1440.0:
				_next("desceu à adega pela escada", absf(_y() - CELLAR) < 3.0)
		4:  # sobe de volta
			_hold([&"move_right"])
			if _x() > 1700.0:
				_next("voltou ao pátio pela escada", absf(_y()) < 2.0)
		5:  # segurando baixo, o pé da escada do andaime não puxa para cima
			_hold([&"move_left"])
			if _x() < 16.0:
				_phase_frames = 0
				_phase = 6
		6:
			_hold([&"move_right", &"move_down"])
			if _x() > 260.0:
				_next("segurando baixo, passou pelo pé sem subir", absf(_y()) < 2.0)
		_:
			_hold([])
			print("escadas: %s" % ("FALHOU" if _failed else "OK"))
			quit(1 if _failed else 0)
