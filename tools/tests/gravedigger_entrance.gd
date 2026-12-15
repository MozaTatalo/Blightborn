extends SceneTree
## Confere a entrada do Coveiro: espera escondido atrás da torre
## (invulnerável) enquanto o herói está longe; quando ele chega perto do
## lugar do chefe, vem a pé com uma Carcaça pendurada na mão ("drag"),
## arremessa-a ("entrance": avisa a sala, que aqui o teste faz as vezes do
## servidor e solta a Carcaça voando; [ThrownBody] derruba quem pegar) e só
## então persegue. A Carcaça cai, levanta e entra na luta.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/gravedigger_entrance.gd
## Com uma pasta depois de "--", grava capturas (xvfb-run, opengl3).

const AT := 30
const NEAR_AT := 150
const STEPS := 700
const THROWN := "thrown_body.gd"

var _frame: int = 0
var _hero: Node2D
var _boss: Node2D
var _husk: Node2D
var _husk_states: Array = []
var _spot: Vector2
var _shots: String = ""
var _log: Array = []
var _hidden_far: bool = false
var _shielded: bool = false
var _left_at: int = -1
var _bodies: int = 0
var _hits: int = 0
var _cast: Vector2 = Vector2.ZERO
var _reached: float = -1.0
## Tempo de jogo dentro da entrada (a pancada do corpo congela uns quadros).
var _entering: bool = false
var _entrance_clock: float = 0.0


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
	for node: Node in get_nodes_in_group(&"enemies"):
		if node != _boss and node != _husk and not node.is_queued_for_deletion():
			node.queue_free()
	_hero.health.current_health = _hero.health.max_health
	if _frame == AT:
		_spot = _hero.global_position + Vector2(620.0, 0.0)
		_boss = load("res://src/actors/enemies/husk/gravedigger.tscn").instantiate()
		_boss.position = _hero.get_parent().to_local(_spot)
		_boss.animation_requested.connect(func(animation: StringName) -> void:
			_log.append([_frame, animation])
			if animation == &"entrance":
				_entering = true
				_reached = absf(_boss.global_position.x - _spot.x))
		_boss.special_cast.connect(func(special: StringName) -> void:
			if special == &"thrown_body":
				_cast = _boss.get(&"cast_point")
				_throw())
		_hero.health.damaged.connect(func(_amount: int, _source: Node) -> void:
			# Só a pancada do arremesso: depois de levantar ela ataca por conta.
			if _husk_states.size() <= 1:
				_hits += 1)
		_hero.get_parent().add_child(_boss)
		_boss.get_node("StateMachine").state_changed.connect(func(from: StringName, _to: StringName) -> void:
			if from == &"Spawn":
				_entering = false
				_left_at = _frame)
		if _shots != "":
			_watch(_spot + Vector2(-170.0, 0.0))
	if _boss == null:
		return
	if _frame == NEAR_AT - 1:
		_shielded = _boss.hurtbox.save_state().has(&"spawn") and _left_at < 0
		_hidden_far = not (_boss.get_node("Visual") as CanvasItem).visible \
			and absf(_boss.global_position.x - (_spot.x + 250.0)) < 1.0
	if _frame >= NEAR_AT and _left_at < 0:
		# No caminho da Carcaça arremessada (cai a uns 285 px do chefe).
		_hero.global_position = _spot + Vector2(-275.0, 0.0)
		_hero.velocity = Vector2.ZERO
	if _entering:
		_entrance_clock += Engine.time_scale / 60.0
	_bodies = maxi(_bodies, _count(THROWN))
	if _shots != "" and _frame >= NEAR_AT - 6 and _frame % 3 == 0 and _frame < NEAR_AT + 520:
		root.get_texture().get_image().save_png("%s/%04d.png" % [_shots, _frame])
	if _frame >= STEPS:
		_report()


func _count(script_name: String) -> int:
	var total := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		var script: Script = node.get_script()
		if script != null and script.resource_path.ends_with(script_name) and not node.is_queued_for_deletion():
			total += 1
		stack.append_array(node.get_children())
	return total


## O que a sala do servidor faz ao ouvir o arremesso (ServerRoom._raise_thrown).
func _throw() -> void:
	var thrown: GDScript = load("res://src/combat/thrown_body.gd")
	_husk = load("res://src/actors/enemies/husk/husk.tscn").instantiate()
	_husk.set(&"thrown_in", thrown.call(&"release_velocity", _boss))
	_husk.set(&"thrown_by", _boss)
	_husk.position = _boss.get_parent().to_local(_cast)
	_boss.get_parent().add_child(_husk)
	_husk.get_node("StateMachine").state_changed.connect(func(_from: StringName, to: StringName) -> void:
		_husk_states.append(to))


## Só para a captura: a câmera fica no lugar do chefe em vez de seguir o herói.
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
	var drag_at := -1
	var enter_at := -1
	for entry: Array in _log:
		if entry[1] == &"drag" and drag_at < 0:
			drag_at = entry[0]
		if entry[1] == &"entrance" and enter_at < 0:
			enter_at = entry[0]
	var ok := true
	for check: Array in [["esperou escondido atrás, invulnerável", _shielded and _hidden_far and _log.size() > 0 and _log[0][1] == &"lurk"],
			["só veio com o herói perto do lugar dele", drag_at >= NEAR_AT and drag_at <= NEAR_AT + 3],
			["chegou a pé ao lugar dele", enter_at > drag_at + 120 and _reached >= 0.0 and _reached < 2.0],
			["arremessou uma Carcaça só", _bodies == 1],
			["a Carcaça arremessada acertou quem estava na frente", _hits == 1],
			["a Carcaça saiu da mão dele", absf(_cast.x - (_spot.x - 95.0)) < 2.0 and _cast.y < _spot.y - 80.0],
			["a Carcaça caiu à frente, levantou e foi à luta", _husk != null and _husk_states.has(&"Knockdown")
				and _husk_states.back() != &"Knockdown" and _husk.global_position.x < _spot.x - 200.0],
			["entrada durou o tempo certo", _left_at > 0 and absf(_entrance_clock - float(_boss.get(&"entrance_time"))) <= 0.08],
			["terminou virado para o herói", (_boss.get(&"facing") as Vector2).x < 0.0]]:
		print("%s: %s" % [check[0], "ok" if check[1] else "FALHOU"])
		ok = ok and check[1]
	print(_husk_states, " ", _husk.global_position if _husk != null else Vector2.ZERO)
	print(_bodies, " ", _hits, " ", _cast, " ", _reached, " ", _entrance_clock, " ", [drag_at, enter_at, _left_at])
	print("OK" if ok else "FALHOU")
	quit(0 if ok else 1)
