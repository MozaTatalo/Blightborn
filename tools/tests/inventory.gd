extends SceneTree
## Inventário: abre no Refúgio, ganha as peças de teste, veste e tira uma
## pela tela, confere o bônus no herói e guarda capturas.
##
## Uso: xvfb-run -a godot --rendering-driver opengl3 -s tools/tests/inventory.gd -- PASTA
## (sem PASTA, ou com --headless, só confere e não guarda captura).

var _frame: int = 0
var _folder: String = ""
var _health_before: int = 0
var _hoods_before: int = 0
var _problems: int = 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0] if not args.is_empty() else ""
	change_scene_to_file("res://src/world/lobby/lobby.tscn")
	process_frame.connect(_on_frame)


func _on_frame() -> void:
	_frame += 1
	var profile := root.get_node(^"Profile")
	var layer := root.get_node(^"InventoryLayer")
	var state: RefCounted = profile.get(&"state")
	match _frame:
		150:
			# Conta nova: responde a pergunta do nome para a tela ficar livre.
			for prompt: Node in root.get_node(^"Net").get_children():
				if prompt.has_signal(&"chosen"):
					prompt.emit_signal(&"chosen", "Teste")
					prompt.free()
			_hero().process_mode = Node.PROCESS_MODE_INHERIT
			# Cinzas pelo atalho de teste (online quem dá é o servidor) e duas ataduras.
			profile.call(&"add_ashes", 200)
			root.get_node(^"Net").call(&"request", {"do": "debug_ashes", "amount": 200})
			var supplies: GDScript = load("res://src/systems/progression/supply_catalog.gd")
			for bought: int in 2:
				profile.call(&"buy_supply", supplies.call(&"find", &"bandage"))
			profile.call(&"add_test_gear")
			# A conta fica salva entre rodadas: começa sem nada vestido.
			for slot: int in 16:
				profile.call(&"unequip", slot)
			_health_before = _hero().get(&"health").get(&"max_health")
			_hoods_before = state.call(&"gear_free", &"test_hood")
			_press(&"inventory")
		160:
			_check("abre pela tecla", layer.call(&"is_open"))
			_shot("inventario-mochila")
			# A mochila começa nas provisões: anda até o capuz e veste.
			var bag: Array = layer.get_node(^"Inventory").get(&"_bag")
			for index: int in bag.size():
				if bag[index]["id"] == &"test_hood":
					break
				_press(&"move_right")
		165:
			_press(&"attack")
		170:
			_check("capuz vestido", state.call(&"equipped_in", &"wanderer", 1) == &"test_hood")
			_check("vida máxima subiu 15", _hero().get(&"health").get(&"max_health") == _health_before + 15)
			_check("capuz saiu da mochila", state.call(&"gear_free", &"test_hood") == _hoods_before - 1)
			# Da mochila (1ª linha) vai às casas da direita (Ombros) e passa à Cabeça.
			for step: int in 8:
				_press(&"move_left")
		175:
			_check("cursor na cabeça", layer.get_node(^"Inventory").get(&"_slot") == 1 and layer.get_node(^"Inventory").get(&"_side") == 1)
		180:
			_shot("inventario-vestido")
			_press(&"attack")
		185:
			_check("capuz tirado", state.call(&"equipped_in", &"wanderer", 1) == &"")
			_check("vida máxima voltou", _hero().get(&"health").get(&"max_health") == _health_before)
			# Os dois anéis de teste: um em cada casa do par.
			state.call(&"unequip", &"wanderer", 6)
			state.call(&"unequip", &"wanderer", 11)
			var rings_free: int = state.call(&"gear_free", &"test_ring")
			for ring: int in 2:
				profile.call(&"equip", &"test_ring")
			_check("anel na 1ª casa", state.call(&"equipped_in", &"wanderer", 6) == &"test_ring")
			_check("anel na 2ª casa", state.call(&"equipped_in", &"wanderer", 11) == &"test_ring")
			_check("dois anéis saíram da mochila", state.call(&"gear_free", &"test_ring") == rings_free - 2)
			profile.call(&"equip", &"test_charm")
			profile.call(&"equip", &"test_blade")
			_press(&"use_item")
		188:
			_check("aba acessórios", layer.get_node(^"Inventory").get(&"_tab") == 1)
		192:
			_shot("inventario-acessorios")
			_press(&"use_item")
			profile.call(&"equip", &"test_hood")
		196:
			_shot("inventario-equipamentos")
			_press(&"inventory")
		200:
			_check("fecha pela tecla", not layer.call(&"is_open"))
			_shot("refugio-hud")
			print("inventário: %d problema(s)" % _problems)
			quit(1 if _problems > 0 else 0)


func _hero() -> Node:
	return get_first_node_in_group(&"hero")


func _check(what: String, ok: bool) -> void:
	print("%s: %s" % [what, "ok" if ok else "ERRO"])
	if not ok:
		_problems += 1


func _press(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)


func _shot(name: String) -> void:
	if _folder != "" and DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("%s/%s.png" % [_folder, name])
