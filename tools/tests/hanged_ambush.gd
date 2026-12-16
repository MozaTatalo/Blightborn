extends SceneTree
## Confere os enforcados de emboscada dos Arredores da Muralha: começam
## pendurados, não caem com o herói longe, despencam quando ele passa por
## baixo (e só aquele), levantam e lutam.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/hanged_ambush.gd

var _room: Node
var _frame: int = 0
var _hung: Array = []
var _target: Node2D
var _hero: Node2D
var _checks: Array = []


func _initialize() -> void:
	physics_frame.connect(_on_physics_frame)


func _hanging() -> Array:
	var out: Array = []
	for enemy: Node in _room.get(&"enemies").values():
		if is_instance_valid(enemy) and enemy.call(&"is_hanging"):
			out.append(enemy)
	return out


func _on_physics_frame() -> void:
	_frame += 1
	if _frame == 1:
		_room = load("res://src/net/server/server_room.gd").new(&"hanged_road")
		root.add_child(_room)
	elif _frame == 90:
		_hung = _hanging()
		_checks.append(["3 enforcados pendurados desde o começo", _hung.size() == 3])
		_target = _hung[0]
		for enemy: Node2D in _hung:
			if enemy.global_position.x < _target.global_position.x:
				_target = enemy
		_hero = Node2D.new()
		_target.get_parent().add_child(_hero)
		load("res://src/core/util/scope.gd").call(&"join", _hero, &"hero")
		_hero.global_position = _target.global_position + Vector2(220.0, 0.0)
	elif _frame == 150:
		_checks.append(["com o herói longe, ninguém cai", _hanging().size() == 3])
		_hero.global_position = _target.global_position + Vector2(40.0, 0.0)
	elif _frame == 170:
		_checks.append(["herói passou por baixo: o dele despencou", not _target.call(&"is_hanging")])
		_checks.append(["os outros dois seguem na corda", _hanging().size() == 2])
		_hero.global_position = _target.global_position + Vector2(2000.0, -2000.0)
	elif _frame == 480:
		var state: StringName = (_target.get(&"state_machine") as Node).call(&"get_current_state_name") if is_instance_valid(_target) else &""
		_checks.append(["levantou e está de pé (%s)" % state, state in [&"Idle", &"Chase", &"Attack", &"Patrol", &"Wander", &"Return"]])
		var ok := true
		for check: Array in _checks:
			print("%s %s" % ["ok   " if check[1] else "FALHA", check[0]])
			ok = ok and check[1]
		print("PASSOU" if ok else "FALHOU")
		quit(0 if ok else 1)
