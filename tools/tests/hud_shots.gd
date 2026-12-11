extends SceneTree
## Captura da HUD do herói (vida, mana, brasa e as casas de habilidade) na
## sala, com uma habilidade em recarga, para conferir o desenho ampliado.
##
## Uso: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 \
##   --resolution 1920x1080 -s tools/tests/hud_shots.gd -- PASTA [CENA] [LAYOUT] [ESTILO]

var _frame: int = 0
var _folder: String = ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0] if not args.is_empty() else "."
	if args.size() > 2:
		load("res://src/ui/hud/skill_bar.gd").set(&"layout", args[2])
	if args.size() > 3:
		load("res://src/ui/hud/skill_bar.gd").set(&"style", args[3])
	change_scene_to_file(args[1] if args.size() > 1 else "res://src/world/rooms/room.tscn")
	process_frame.connect(_on_frame)


func _on_frame() -> void:
	_frame += 1
	match _frame:
		150:
			for prompt: Node in root.get_node(^"Net").get_children():
				if prompt.has_signal(&"chosen"):
					prompt.emit_signal(&"chosen", "Teste")
					prompt.free()
		200:
			_shot("hud-cheia")
			# Estado cheio de coisa: brasas queimando, mana pela metade e a
			# primeira habilidade em recarga.
			var hero: Node = current_scene.get_node(^"Entities/Hero")
			hero.get(&"mana").set(&"current", 100.0)
			var gauge: Object = hero.get(&"signature")
			gauge.set(&"burned", 2)
			gauge.set(&"charge", 0.6)
			gauge.set(&"burn_left", 4.0)
			hero.get(&"mana").set(&"current", 55.0)
			var cooldowns: Array = hero.get(&"_skill_cooldowns")
			cooldowns[0] = 2.4
		203:
			_shot("hud-recarga")
			quit(0)


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [_folder, name])
