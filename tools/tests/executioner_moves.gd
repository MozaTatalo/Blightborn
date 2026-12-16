extends SceneTree
## Confere os golpes do Carrasco: põe um na sala e segura o herói a 60 px
## (giro e machadada), depois a 220 px (laço: o herói tem de ser puxado para
## perto). A sentença sai em qualquer distância.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/executioner_moves.gd
## Com uma pasta depois de "--", grava capturas (xvfb-run, opengl3).

const STEPS := 3000
const FAR_FROM := 1500
const AT := Vector2(420.0, 0.0)

var _frame: int = 0
var _hero: Node2D
var _boss: Node2D
var _log: Array = []
var _shots: String = ""
var _hits: int = 0
## Laço: passos que faltam com o herói solto, e a menor distância a que chegou.
var _loose: int = 0
var _pulled_to: float = INF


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
		if node != _boss and not node.is_queued_for_deletion():
			node.queue_free()
	if _frame == 150:
		_boss = load("res://src/actors/enemies/husk/executioner.tscn").instantiate()
		# Sem a entrada pela corda: o teste é dos golpes.
		_boss.set(&"lurk_range", 0.0)
		_boss.position = AT
		_hero.get_parent().add_child(_boss)
		_boss.animation_requested.connect(_on_animation)
		_hero.health.damaged.connect(func(_amount: int, _source: Node) -> void: _hits += 1)
	if _frame >= STEPS:
		_report()
		return
	if not is_instance_valid(_boss):
		return
	_hero.health.current_health = _hero.health.max_health
	(_boss.get(&"health") as Node).set(&"current_health", int((_boss.get(&"health") as Node).get(&"max_health")))
	if _frame == 200 or _frame == FAR_FROM:
		(_boss.get(&"_cooldowns") as Dictionary).clear()
	if _loose > 0:
		_loose -= 1
		# Só enquanto é arrastado: depois o Carrasco vem para cima e bate.
		if (_hero.get(&"state_machine") as Node).call(&"get_current_state_name") == &"Hurt":
			_pulled_to = minf(_pulled_to, absf(_boss.global_position.x - _hero.global_position.x))
	else:
		var gap := 60.0 if _frame < FAR_FROM else 220.0
		_hero.global_position = Vector2(maxf(_boss.global_position.x - gap, 40.0), 0.0)
		_hero.velocity = Vector2.ZERO
	if _shots != "" and _frame % 4 == 0:
		root.get_texture().get_image().save_png("%s/%04d.png" % [_shots, _frame / 4])


func _on_animation(animation: StringName) -> void:
	_log.append([_frame, animation])
	if animation == &"spit_mid":
		_loose = 240  # o tranco do golpe deixa o tempo lento por uns passos


func _count(animation: StringName) -> int:
	return _log.filter(func(entry: Array) -> bool: return entry[1] == animation).size()


func _report() -> void:
	print(_log)
	print("laço puxou o herói até %.0f px" % _pulled_to)
	var ok := true
	for check: Array in [["ceifada saiu", _count(&"strike") > 0], ["machadada no cepo saiu", _count(&"slam_strike") > 0],
			["acertou o herói", _hits > 0], ["sentença saiu", _count(&"raise") > 0],
			["laço saiu", _count(&"spit_mid") > 0], ["laço puxou para perto", _pulled_to < 120.0],
			["parou na frente dele, não embaixo", _pulled_to > 40.0]]:
		print("%s %s" % ["ok   " if check[1] else "FALHA", check[0]])
		ok = ok and check[1]
	print("PASSOU" if ok else "FALHOU")
	quit(0 if ok else 1)
