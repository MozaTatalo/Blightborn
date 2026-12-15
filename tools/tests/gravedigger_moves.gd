extends SceneTree
## Confere os golpes do Coveiro: põe um na Estrada dos Enforcados, com uma
## pira, e segura o herói a 60 px. Fase 1: varrida, cravada, terra na pira e
## levantar os mortos. Fase 2 (vida abaixo da metade, herói a 260 px): afunda
## e surge embaixo dele.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/gravedigger_moves.gd
## Com uma pasta depois de "--", grava capturas (xvfb-run, opengl3).

const STEPS := 3600
var _ward: Node2D
var _ward_start: int = 0
const AT := Vector2(300.0, 0.0)

var _frame: int = 0
var _hero: Node2D
var _boss: Node2D
var _log: Array = []
var _shots: String = ""
var _far_hits: int = 0
var _near_hits: int = 0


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
	# Só o Colosso na sala.
	for node: Node in get_nodes_in_group(&"enemies"):
		if node != _boss and not node.is_queued_for_deletion():
			node.queue_free()
	if _frame == 150:
		_boss = load("res://src/actors/enemies/husk/gravedigger.tscn").instantiate()
		_boss.set(&"lurk_range", 0.0)  # sem a entrada: já nasce lutando
		_hero.get_parent().add_child(_boss)
		_boss.global_position = AT
		_ward = load("res://src/world/missions/mission_ward.gd").new()
		_hero.get_parent().add_child(_ward)
		_ward.global_position = AT + Vector2(220.0, 0.0)
		_boss.animation_requested.connect(func(animation: StringName) -> void: _log.append([_frame, animation]))
		_hero.health.damaged.connect(func(_amount: int, _source: Node) -> void:
			if _frame < 800:
				_far_hits += 1
			else:
				_near_hits += 1)
	if _frame >= STEPS:
		_report()
		return
	if not is_instance_valid(_boss):
		if _frame > 150 and _frame % 60 == 0:
			print("sem coveiro no passo ", _frame)
		return
	_hero.health.current_health = _hero.health.max_health
	if _frame == 200:
		# Os golpes nascem com espera sorteada: o teste começa com todos prontos.
		(_boss.get(&"_cooldowns") as Dictionary).clear()
	if _frame == 1800:
		var health: Node = _boss.get(&"health")
		health.set(&"current_health", int(health.get(&"max_health")) * 2 / 5)
		(_boss.get(&"_cooldowns") as Dictionary).clear()
	var gap := 60.0 if _frame < 1800 else 260.0
	_hero.global_position = Vector2(maxf(_boss.global_position.x - gap, 60.0), 0.0)
	_hero.velocity = Vector2.ZERO
	(_ward.get(&"health") as Node).set(&"current_health", 320) if _frame < 1800 else null
	if _shots != "" and _frame % 4 == 0:
		root.get_texture().get_image().save_png("%s/%04d.png" % [_shots, _frame / 4])


## Maior número de [param animation] seguidas, sem voltar a perseguir no meio.
func _run_of(animation: StringName, from: int, to: int) -> int:
	var best := 0
	var run := 0
	for entry: Array in _log:
		if entry[0] < from or entry[0] >= to:
			continue
		if entry[1] == animation:
			run += 1
			best = maxi(best, run)
		elif entry[1] == &"chase" or entry[1] == &"windup" or entry[1] == &"spit_windup":
			run = 0
	return best


func _count(animation: StringName) -> int:
	return _log.filter(func(entry: Array) -> bool: return entry[1] == animation).size()


func _report() -> void:
	print(_log)
	var ok := true
	for check: Array in [["pá varrida saiu", _count(&"strike") > 0], ["pá cravada saiu", _count(&"slam_strike") > 0],
			["acertou o herói", _far_hits + _near_hits > 0],
			["jogou terra na pira", _count(&"spit_mid") > 0], ["levantou os mortos", _count(&"raise") > 0],
			["afundou", _count(&"burrow") > 0], ["surgiu", _count(&"spawn") > 0]]:
		print("%s %s" % ["ok   " if check[1] else "FALHA", check[0]])
		ok = ok and check[1]
	print("PASSOU" if ok else "FALHOU")
	quit(0 if ok else 1)
