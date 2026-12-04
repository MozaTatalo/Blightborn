extends SceneTree
## Escada em rampa do Refúgio: segurando "baixo" o herói passa pelo pé sem
## subir, volta por baixo dela, sobe ao andaime andando e desce pela mesma
## escada.
##
## Uso: godot --headless -s tools/tests/stairs.gd
## (com xvfb e uma PASTA depois de "--", guarda capturas de cada andar).

const DECK := -160.0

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
		0:  # segurando baixo, o pé da escada não puxa para cima
			_hold([&"move_left", &"move_down"])
			if _x() < 16.0:
				_next("segurando baixo, passou pelo pé sem subir", absf(_y()) < 2.0)
		1:  # volta, passa por baixo da escada e chega ao pé dela
			_hold([&"move_right"])
			if _x() > 920.0:
				_next("passou por baixo da escada sem subir", absf(_y()) < 2.0)
		2:  # sobe a rampa andando para a esquerda
			_hold([&"move_left"])
			if _x() < 560.0:
				_next("subiu ao andaime andando", absf(_y() - DECK) < 3.0)
		3:  # desce pela mesma escada andando
			_hold([&"move_right"])
			if _x() > 920.0:
				_next("desceu a escada andando", absf(_y()) < 2.0)
		_:
			_hold([])
			print("escadas: %s" % ("FALHOU" if _failed else "OK"))
			quit(1 if _failed else 0)
