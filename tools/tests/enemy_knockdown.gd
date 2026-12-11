extends SceneTree
## Confere o tombo da Carcaça: o corte que sobe (↑ + Z no combo) lança a carcaça
## para o ar, ela cai derrubada, fica no chão e se levanta para brigar de novo.
##
## Uso: godot --headless -s tools/tests/enemy_knockdown.gd
## Com uma pasta depois de "--", grava capturas (xvfb-run, opengl3).

const STEPS := 420

var _frame: int = 0
var _hero: Node2D
var _enemy: Node2D
var _seen: Array[StringName] = []
var _peak: float = 0.0
var _shots: String = ""
var _shot: int = 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_shots = args[0] if not args.is_empty() and not args[0].begins_with("--") else ""
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)
	process_frame.connect(_on_process_frame)


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero == null:
		return
	_frame += 1
	_hero.health.current_health = _hero.health.max_health
	if _frame == 90:
		# A primeira carcaça mora em x = 440; o herói aparece colado nela.
		for node: Node in get_nodes_in_group(&"enemies"):
			var body := node as Node2D
			if _enemy == null or absf(body.global_position.x - 440.0) < absf(_enemy.global_position.x - 440.0):
				_enemy = body
		_enemy.health.max_health = 999
		_enemy.health.current_health = 999
		_enemy.animation_requested.connect(func(animation: StringName) -> void: _seen.append(animation))
	if _frame == 96:
		_hero.global_position = _enemy.global_position - Vector2(30.0, 0.0)
		_hero.set_facing(Vector2.RIGHT)
		# O corte que sobe fica trancado na árvore: o teste o libera.
		_hero.moves_free = true
		# O corte que sobe, direto (sem depender da seta e do Z no meio do combo).
		_hero.state_machine.transition_to(&"Attack", {"directional": 2, "combo_index": 1, "used": 2})
	if _enemy != null and is_instance_valid(_enemy):
		_peak = minf(_peak, _enemy.global_position.y)
	if _frame >= STEPS:
		_report()


func _on_process_frame() -> void:
	if _shots == "" or _frame < 96 or _frame > 330:
		return
	root.get_texture().get_image().save_png("%s/%03d.png" % [_shots, _shot])
	_shot += 1


func _report() -> void:
	print("animações da carcaça: ", _seen)
	var order: Array[StringName] = [&"knockdown_air", &"knockdown", &"getup", &"chase"]
	var at := 0
	for animation: StringName in _seen:
		if at < order.size() and animation == order[at]:
			at += 1
	var ok := true
	for check: Array in [["caiu, ficou no chão, levantou e voltou a perseguir", at == order.size()],
			["foi lançada para o ar (subiu %d px)" % int(-_peak), _peak < -25.0]]:
		print("%s %s" % ["ok   " if check[1] else "FALHA", check[0]])
		ok = ok and check[1]
	print("PASSOU" if ok else "FALHOU")
	quit(0 if ok else 1)
