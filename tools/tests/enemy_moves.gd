extends SceneTree
## Confere a IA de combate da Carcaça na Estrada dos Enforcados:
## 1) com o herói sempre a 150 px, ela para, cospe e a gota acerta; com ele
##    parado, ela chega e bate de corpo (bote e garra);
## 2) com o herói no chão do Cemitério (x = 1960), a carcaça do degrau de
##    46 px (graves_2, em x = 2080) anda até a beirada e desce até ele.
##
## Uso: godot --headless -s tools/tests/enemy_moves.gd
## Com uma pasta depois de "--", grava capturas (xvfb-run, opengl3).

const STEPS := 2400

var _frame: int = 0
var _hero: Node2D
var _seen: Dictionary = {}
var _wired: Dictionary = {}
var _upper: Node2D
var _came_down: bool = false
var _shots: String = ""
var _spit_hits: int = 0
var _hero_wired: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_shots = args[0] if not args.is_empty() and not args[0].begins_with("--") else ""
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero == null:
		return
	_frame += 1
	if _hero_wired != _hero:
		_hero_wired = _hero
		_hero.health.damaged.connect(func(_amount: int, _source: Node) -> void:
			if _frame < 700:
				_spit_hits += 1)
	for node: Node in get_nodes_in_group(&"enemies"):
		if not _wired.has(node):
			_wired[node] = true
			node.animation_requested.connect(_on_animation.bind(node))
	# O herói não morre no teste.
	_hero.health.current_health = _hero.health.max_health
	if _frame < 700:
		# Parte 1a: sempre a 150 px da primeira carcaça (mora em x = 440).
		var first := _nearest(440.0)
		if _frame >= 30 and first != null:
			_hero.global_position = Vector2(maxf(first.global_position.x - 150.0, 60.0), 0.0)
			_hero.velocity = Vector2.ZERO
	elif _frame < 1300:
		# Parte 1b: parado no chão; ela vem bater de corpo.
		pass
	else:
		# Parte 2: no chão, ao pé do degrau de 46 px onde mora graves_2.
		# (A carcaça só nota quem está até aggro_height = 84 px acima ou abaixo.)
		_hero.global_position = Vector2(1960.0, 0.0)
		_hero.velocity = Vector2.ZERO
		if _upper == null:
			for node: Node in get_nodes_in_group(&"enemies"):
				var body := node as Node2D
				if body.name == &"graves_2":
					_upper = body
		elif is_instance_valid(_upper) and _upper.global_position.y > -10.0 and _upper.is_on_floor():
			_came_down = true
	if _shots != "" and _frame % 6 == 0:
		root.get_texture().get_image().save_png("%s/%04d.png" % [_shots, _frame / 6])
	if _frame >= STEPS:
		_report()


func _nearest(x: float) -> Node2D:
	var best: Node2D = null
	for node: Node in get_nodes_in_group(&"enemies"):
		var body := node as Node2D
		if best == null or absf(body.global_position.x - x) < absf(best.global_position.x - x):
			best = body
	return best


func _on_animation(animation: StringName, _enemy: Node) -> void:
	_seen[animation] = int(_seen.get(animation, 0)) + 1


func _report() -> void:
	print("upper: ", _upper.name if is_instance_valid(_upper) else "nenhuma", " ", _upper.global_position if is_instance_valid(_upper) else "")
	var spits := int(_seen.get(&"spit_near", 0)) + int(_seen.get(&"spit_mid", 0)) + int(_seen.get(&"spit_far", 0))
	print("animações: ", _seen)
	var ok := true
	for check: Array in [["cuspiu", spits > 0], ["o cuspe acertou", _spit_hits > 0], ["bateu de corpo", int(_seen.get(&"strike", 0)) > 0],
			["desceu do degrau", _came_down]]:
		print("%s %s" % ["ok   " if check[1] else "FALHA", check[0]])
		ok = ok and check[1]
	print("PASSOU" if ok else "FALHOU")
	quit(0 if ok else 1)
