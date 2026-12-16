extends SceneTree
## Confere, na sala do servidor, a Sentença do Carrasco: os 4 condenados
## começam pendurados nas forcas e apanham ali; um morto na corda não volta;
## a Sentença solta os outros 3, que caem, levantam e deixam de pender; sem
## ninguém pendurado o chefe não escolhe mais a Sentença.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/executioner_sentence.gd

var _room: Node
var _frame: int = 0
var _boss: Node2D
var _hung: Array = []
var _checks: Array = []


func _initialize() -> void:
	physics_frame.connect(_on_physics_frame)


func _hanging() -> Array:
	var out: Array = []
	for enemy: Node in _room.get(&"enemies").values():
		if is_instance_valid(enemy) and enemy.call(&"is_hanging"):
			out.append(enemy)
	return out


func _picks_sentence() -> bool:
	var waits: Dictionary = _boss.get(&"_cooldowns")
	for _try: int in 40:
		for move: Resource in _boss.get(&"moves"):
			waits[move.get(&"id")] = 0.0 if move.get(&"id") == &"sentence" else 99.0
		var picked: Resource = _boss.call(&"pick_move", Vector2(-300.0, 0.0))
		if picked != null and picked.get(&"id") == &"sentence":
			return true
	return false


func _on_physics_frame() -> void:
	_frame += 1
	if _frame == 1:
		var mission: RefCounted = load("res://src/systems/missions/mission_catalog.gd").call(&"find", &"tower_trial")
		var id: StringName = mission.call(&"room_id", int(mission.get(&"rooms")) - 1)
		_room = load("res://src/net/server/server_room.gd").new(id)
		_room.set(&"mission", true)
		root.add_child(_room)
	elif _frame == 90:
		for enemy: Node in _room.get(&"enemies").values():
			if enemy.scene_file_path.ends_with("executioner.tscn"):
				_boss = enemy
		_hung = _hanging()
		_checks.append(["4 condenados pendurados desde o começo", _hung.size() == 4])
		_checks.append(["com gente na corda ele pode sentenciar", _boss != null and _picks_sentence()])
		# Um golpe fraco não o solta; um forte o mata na corda.
		(_hung[0].get(&"health") as Node).call(&"take_damage", 1, null)
	elif _frame == 100:
		_checks.append(["apanha pendurado sem se soltar", _hung[0].call(&"is_hanging")])
		(_hung[0].get(&"health") as Node).call(&"take_damage", 9999, null)
	elif _frame == 240:
		_checks.append(["morto na corda não volta", _hanging().size() == 3])
		_room.call(&"_on_special_cast", &"raise_dead", _boss)
	elif _frame == 600:
		var up := 0
		for enemy: Node in _hung.slice(1):
			var state: StringName = (enemy.get(&"state_machine") as Node).call(&"get_current_state_name") if is_instance_valid(enemy) else &""
			if is_instance_valid(enemy) and not enemy.call(&"is_hanging") and state in [&"Idle", &"Chase", &"Attack"]:
				up += 1
		_checks.append(["a Sentença soltou os outros 3, de pé", up == 3])
		_checks.append(["o que morreu na corda continua morto", _room.get(&"enemies").size() == 4])
		_checks.append(["sem ninguém na corda, não sentencia", not _picks_sentence()])
		var ok := true
		for check: Array in _checks:
			print("%s %s" % ["ok   " if check[1] else "FALHA", check[0]])
			ok = ok and check[1]
		print("PASSOU" if ok else "FALHOU")
		quit(0 if ok else 1)
