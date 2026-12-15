extends SceneTree
## Confere o golpe Desenterrar do Coveiro: enfia a mão na terra, arranca uma
## Carcaça e a arremessa (avisa a sala no instante em que ela sai da mão; o
## teste faz as vezes do servidor e a solta voando). Ela derruba quem pegar,
## cai, levanta e luta. Bater forte nele durante o puxão interrompe o golpe.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/gravedigger_exhume.gd
## Com uma pasta depois de "--", grava capturas (xvfb-run, opengl3).

const AT := 150
const SECOND_AT := 620
const STEPS := 900

var _frame: int = 0
var _hero: Node2D
var _boss: Node2D
var _husk: Node2D
var _husk_states: Array = []
var _log: Array = []
var _casts: Array = []
var _hits: int = 0
var _shots: String = ""
var _spot: Vector2


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_shots = args[0] if not args.is_empty() and not args[0].begins_with("--") else ""
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _move(id: StringName) -> Resource:
	for move: Resource in _boss.get(&"moves"):
		if move.get(&"id") == id:
			return move
	return null


func _force() -> void:
	_boss.call(&"set_facing", _hero.global_position - _boss.global_position)
	_boss.get_node(^"StateMachine").call(&"transition_to", &"Attack", {"move": _move(&"exhume")})


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero == null:
		return
	_frame += 1
	for node: Node in get_nodes_in_group(&"enemies"):
		if node != _boss and node != _husk and not node.is_queued_for_deletion():
			node.queue_free()
	_hero.health.current_health = _hero.health.max_health
	if _frame == AT - 60:
		_spot = _hero.global_position + Vector2(320.0, 0.0)
		_boss = load("res://src/actors/enemies/husk/gravedigger.tscn").instantiate()
		_boss.set(&"lurk_range", 0.0)  # sem a entrada: já nasce lutando
		_boss.position = _hero.get_parent().to_local(_spot)
		_boss.animation_requested.connect(func(animation: StringName) -> void: _log.append([_frame, animation]))
		_boss.special_cast.connect(func(special: StringName) -> void:
			if special == &"exhume":
				_casts.append(_frame)
				_throw())
		_hero.health.damaged.connect(func(_amount: int, _source: Node) -> void:
			if _husk_states.size() <= 1:
				_hits += 1)
		_hero.get_parent().add_child(_boss)
		if _shots != "":
			_watch(_spot + Vector2(-230.0, 0.0))
	if _boss == null:
		return
	# Só o golpe que o teste manda: a escolha dele fica travada.
	var waits: Dictionary = _boss.get(&"_cooldowns")
	for move: Resource in _boss.get(&"moves"):
		waits[move.get(&"id")] = 99.0
	_boss.global_position = _spot
	if _frame < SECOND_AT:
		# No caminho da Carcaça (cai a uns 285 px dele).
		_hero.global_position = _spot + Vector2(-275.0, 0.0)
		_hero.velocity = Vector2.ZERO
	if _frame == AT:
		_force()
	if _frame == SECOND_AT:
		# Segunda vez: uma pancada forte no meio do puxão interrompe.
		if is_instance_valid(_husk):
			_husk.queue_free()
		_force()
	if _frame == SECOND_AT + 40:
		_boss.get(&"health").call(&"take_damage", 80, _hero)
	if _shots != "" and _frame >= AT - 6 and _frame % 3 == 0 and _frame < AT + 420:
		root.get_texture().get_image().save_png("%s/%04d.png" % [_shots, _frame])
	if _frame >= STEPS:
		_report()


## O que a sala do servidor faz ao ouvir o arremesso (ServerRoom._raise_thrown).
func _throw() -> void:
	var thrown: GDScript = load("res://src/combat/thrown_body.gd")
	_husk = load("res://src/actors/enemies/husk/husk.tscn").instantiate()
	_husk.set(&"thrown_in", thrown.call(&"release_velocity", _boss))
	_husk.set(&"thrown_by", _boss)
	_husk.position = _boss.get_parent().to_local(_boss.get(&"cast_point"))
	_boss.get_parent().add_child(_husk)
	_husk.get_node("StateMachine").state_changed.connect(func(_from: StringName, to: StringName) -> void:
		_husk_states.append(to))


func _watch(at: Vector2) -> void:
	var camera := root.get_camera_2d()
	if camera == null:
		return
	var anchor := Node2D.new()
	_hero.get_parent().add_child(anchor)
	anchor.global_position = at
	camera.set(&"target", anchor)


func _report() -> void:
	print(_log)
	var names: Array = []
	for entry: Array in _log:
		if entry[0] >= AT and entry[0] < SECOND_AT:
			names.append(entry[1])
	var wind_at := -1
	for entry: Array in _log:
		if entry[1] == &"exhume_windup" and wind_at < 0:
			wind_at = entry[0]
	var ok := true
	for check: Array in [["puxou, arremessou e recuou", names.slice(0, 3) == [&"exhume_windup", &"exhume_strike", &"exhume_recover"]],
			["deu tempo de ver o puxão (mais de 2 s)", _casts.size() >= 1 and _casts[0] - wind_at > 120],
			["a Carcaça arremessada acertou quem estava na frente", _hits == 1],
			["ela caiu, levantou e foi à luta", _husk_states.has(&"Knockdown") and _husk_states.back() != &"Knockdown"],
			["pancada forte no puxão interrompe (só um arremesso)", _casts.size() == 1]]:
		print("%s: %s" % [check[0], "ok" if check[1] else "FALHOU"])
		ok = ok and check[1]
	print(_casts, " ", _hits, " ", _husk_states)
	print("OK" if ok else "FALHOU")
	quit(0 if ok else 1)
