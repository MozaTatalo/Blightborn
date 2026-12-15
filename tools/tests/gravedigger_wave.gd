extends SceneTree
## Confere o que os golpes do Coveiro soltam: a onda de choque da pazada
## (alcança além da pá, pula-se por cima, sai para os dois lados com ele
## ferido, morre na beira do piso), os torrões ao sair da cova e os jogados
## com a pá, e os mortos chamados no começo da conjuração.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/gravedigger_wave.gd
## Com uma pasta depois de "--", grava capturas (xvfb-run, opengl3).

const AT := Vector2(420.0, 0.0)
const WAVE := "ground_wave.gd"
const CLOD := "dirt_clod.gd"

var _frame: int = 0
var _hero: Node2D
var _boss: Node2D
var _shots: String = ""
var _hits: Dictionary = {}
var _phase: StringName = &""
var _gap := Vector2(170.0, 0.0)
var _most: Dictionary = {}
var _raise_cast: int = -1
var _raise_anim: int = -1
var _ledge_wave: Node2D
var _ledge_end: float = 0.0
var _ledge_last: float = 0.0
var _far_clod: float = 0.0
var _checks: Array = []
var _echo: Dictionary = {}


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


func _force(id: StringName) -> void:
	_boss.call(&"set_facing", _hero.global_position - _boss.global_position)
	_boss.get_node(^"StateMachine").call(&"transition_to", &"Attack", {"move": _move(id)})


func _count(script_name: String) -> int:
	var total := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		var script: Script = node.get_script()
		if script != null and script.resource_path.ends_with(script_name) and not node.is_queued_for_deletion():
			total += 1
			if script_name == CLOD and _phase == &"toss":
				_far_clod = maxf(_far_clod, (node as Node2D).global_position.x - _boss.global_position.x)
		stack.append_array(node.get_children())
	return total


## Gravando capturas o herói fica no chão (a câmera segue ele): mostra os
## golpes como se veem no jogo, e aí o resultado dos testes não vale.
func _air(height: float) -> float:
	return 0.0 if _shots != "" else height


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero == null:
		return
	_frame += 1
	for node: Node in get_nodes_in_group(&"enemies"):
		if node != _boss and not node.is_queued_for_deletion():
			node.queue_free()
	if _frame == 150:
		_boss = load("res://src/actors/enemies/husk/gravedigger.tscn").instantiate()
		_boss.set(&"lurk_range", 0.0)  # sem a entrada: já nasce lutando
		_hero.get_parent().add_child(_boss)
		_boss.global_position = AT
		_boss.animation_requested.connect(func(animation: StringName) -> void:
			if animation == &"raise" and _raise_anim < 0:
				_raise_anim = _frame)
		_boss.special_cast.connect(func(special: StringName) -> void:
			if special == &"raise_dead" and _raise_cast < 0:
				_raise_cast = _frame)
		_hero.health.damaged.connect(func(_amount: int, _source: Node) -> void:
			_hits[_phase] = int(_hits.get(_phase, 0)) + 1)
	if not is_instance_valid(_boss):
		return
	_hero.health.current_health = _hero.health.max_health
	_boss.global_position.y = 0.0
	# Só os golpes que o teste manda: a escolha dele fica travada.
	var waits: Dictionary = _boss.get(&"_cooldowns")
	for move: Resource in _boss.get(&"moves"):
		waits[move.get(&"id")] = 99.0
	match _frame:
		220:
			_phase = &"wave_far"
			_gap = Vector2(170.0, 0.0)
			_force(&"slam")
		480:
			_phase = &"wave_jump"
			_gap = Vector2(170.0, -44.0)
			_boss.global_position = AT
			_force(&"slam")
		740:
			_phase = &"wave_rage"
			_gap = Vector2(230.0, _air(-120.0))
			var health: Node = _boss.get(&"health")
			health.set(&"current_health", int(health.get(&"max_health")) * 2 / 5)
			_boss.global_position = AT
			_force(&"slam")
		1000:
			_phase = &"burrow"
			_gap = Vector2(215.0, _air(-200.0))
			_boss.global_position = AT
			_force(&"burrow")
		1320:
			_phase = &"toss"
			_gap = Vector2(215.0, _air(-200.0))
			_boss.global_position = AT
			_force(&"toss")
		1560:
			_phase = &"raise"
			_force(&"raise")
		1700:
			_phase = &"ledge"
			_start_ledge()
		1706:
			_launch_ledge()
		1760:
			_phase = &"echo"
			_start_echo()
	if _frame < 1700:
		_hero.global_position = _boss.global_position + _gap if _phase != &"burrow" else AT + _gap
		_hero.velocity = Vector2.ZERO
	if _phase != &"":
		var key := StringName("%s_waves" % _phase)
		_most[key] = maxi(int(_most.get(key, 0)), _count(WAVE))
		key = StringName("%s_clods" % _phase)
		_most[key] = maxi(int(_most.get(key, 0)), _count(CLOD))
	if is_instance_valid(_ledge_wave):
		_ledge_last = _ledge_wave.global_position.x
	if _shots != "" and _frame >= 200 and _frame % 3 == 0:
		root.get_texture().get_image().save_png("%s/%04d.png" % [_shots, _frame / 3])
	if _frame >= 1860:
		_report()


## Uma onda solta em cima de uma laje no ar: tem de morrer na beira dela.
func _start_ledge() -> void:
	var slab := StaticBody2D.new()
	slab.collision_layer = 1
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(120.0, 10.0)
	shape.shape = box
	slab.add_child(shape)
	_hero.get_parent().add_child(slab)
	slab.global_position = Vector2(700.0, -195.0)
	_ledge_end = 760.0


func _launch_ledge() -> void:
	var wave_script: Script = load("res://src/combat/ground_wave.gd")
	_ledge_wave = wave_script.call(&"spawn", _boss, Vector2(650.0, -200.0), 1.0, 260.0, 400.0, 0, 0.0, true)


## O lado do cliente: um boneco (sem regras) solta os mesmos desenhos só de
## ver a animação começar.
func _start_echo() -> void:
	var puppet: Node2D = load("res://src/actors/enemies/husk/gravedigger.tscn").instantiate()
	puppet.call(&"make_puppet")
	_hero.get_parent().add_child(puppet)
	puppet.global_position = Vector2(900.0, 0.0)
	var health: Node = puppet.get(&"health")
	health.set(&"current_health", health.get(&"max_health"))
	var before := _count(WAVE) + _count(CLOD)
	var waves := _count(WAVE)
	puppet.call(&"echo_cast", &"spawn", &"idle")
	_echo["nascendo"] = _count(WAVE) + _count(CLOD) - before
	puppet.call(&"echo_cast", &"slam_strike", &"slam_windup")
	_echo["pazada"] = _count(WAVE) - waves
	puppet.call(&"echo_cast", &"spawn", &"burrow")
	_echo["cova"] = _count(CLOD)
	puppet.call(&"echo_cast", &"spit_mid", &"spit_windup")
	_echo["terra"] = _count(CLOD) - int(_echo["cova"])


func _check(label: String, passed: bool, detail: Variant = "") -> void:
	_checks.append([label, passed, detail])


func _report() -> void:
	if _shots != "":
		quit(0)
		return
	_check("onda acerta a 170 px (além da pá)", int(_hits.get(&"wave_far", 0)) > 0, _hits)
	_check("pulando (44 px) a onda passa por baixo", int(_hits.get(&"wave_jump", 0)) == 0, _hits)
	_check("inteiro: uma onda só", int(_most.get(&"wave_far_waves", 0)) == 1, _most)
	_check("ferido: onda para os dois lados", int(_most.get(&"wave_rage_waves", 0)) == 2, _most)
	_check("saindo da cova: 6 torrões", int(_most.get(&"burrow_clods", 0)) == 6, _most)
	_check("jogando terra: 3 torrões", int(_most.get(&"toss_clods", 0)) == 3, _most)
	_check("torrão mais longe cai perto de 304 px", _far_clod > 270.0 and _far_clod < 325.0, _far_clod)
	_check("mortos chamados junto com a conjuração", _raise_cast >= 0 and _raise_cast == _raise_anim, [_raise_cast, _raise_anim])
	_check("onda morre na beira da laje", _ledge_last > 700.0 and _ledge_last <= _ledge_end + 1.0, _ledge_last)
	_check("boneco do cliente solta os mesmos desenhos", _echo.get("nascendo") == 0 and _echo.get("pazada") == 1
		and _echo.get("cova") == 6 and _echo.get("terra") == 3, _echo)
	var ok := true
	for check: Array in _checks:
		print("%s %s  %s" % ["ok   " if check[1] else "FALHA", check[0], check[2]])
		ok = ok and check[1]
	print("PASSOU" if ok else "FALHOU")
	quit(0 if ok else 1)
