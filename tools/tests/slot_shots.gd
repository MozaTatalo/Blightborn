extends SceneTree
## Captura das casas VAZIAS do inventário, nas duas abas, para conferir as
## silhuetas (assets/ui/slots) no tamanho real da tela.
##
## Uso: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 \
##   --resolution 1920x1080 -s tools/tests/slot_shots.gd -- PASTA

var _frame: int = 0
var _folder: String = ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0] if not args.is_empty() else "."
	change_scene_to_file("res://src/world/lobby/lobby.tscn")
	process_frame.connect(_on_frame)


func _on_frame() -> void:
	_frame += 1
	var profile := root.get_node(^"Profile")
	match _frame:
		150:
			for prompt: Node in root.get_node(^"Net").get_children():
				if prompt.has_signal(&"chosen"):
					prompt.emit_signal(&"chosen", "Teste")
					prompt.free()
			for slot: int in 16:
				profile.call(&"unequip", slot)
			_press(&"inventory")
		165:
			_shot("casas-equipamentos")
			_press(&"use_item")
		175:
			_shot("casas-acessorios")
			quit(0)


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [_folder, name])
