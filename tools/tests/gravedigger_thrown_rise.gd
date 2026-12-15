extends SceneTree
## Confere, na sala do servidor, o fim da entrada do Coveiro: a Carcaça que
## ele arremessa ([member RoomSpawn.thrown]) só entra na sala no arremesso,
## sai da mão dele voando, cai à frente e se levanta.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/gravedigger_thrown_rise.gd

const STEPS := 900

var _room: Node
var _frame: int = 0
var _boss: Node2D
var _cast_at: int = -1
var _cast: Vector2 = Vector2.ZERO
var _thrown_index: int = -1
var _early: bool = false
var _risen_x: float = -1.0e6
var _risen_y: float = 0.0
var _husk: Node2D
var _spare_before: int = -2
var _picks_full: bool = true
var _picks_spare: bool = false


## Com os outros golpes em espera, a 300 px ele escolhe o Desenterrar?
func _picked_exhume() -> bool:
	var waits: Dictionary = _boss.get(&"_cooldowns")
	for _try: int in 40:
		for move: Resource in _boss.get(&"moves"):
			waits[move.get(&"id")] = 0.0 if move.get(&"id") == &"exhume" else 99.0
		var picked: Resource = _boss.call(&"pick_move", Vector2(-300.0, 0.0))
		if picked != null and picked.get(&"id") == &"exhume":
			return true
	return false


func _initialize() -> void:
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	_frame += 1
	if _frame == 1:
		var mission: RefCounted = load("res://src/systems/missions/mission_catalog.gd").call(&"find", &"last_rites")
		var id: StringName = mission.call(&"room_id", int(mission.get(&"rooms")) - 1)
		_room = load("res://src/net/server/server_room.gd").new(id)
		_room.set(&"mission", true)
		root.add_child(_room)
		return
	if _frame == 5:
		var spawns: Array = _room.get(&"layout").get(&"spawns")
		for index: int in spawns.size():
			if spawns[index].get(&"thrown"):
				_thrown_index = index
		for enemy: Node in _room.get(&"enemies").values():
			if enemy.scene_file_path.ends_with("gravedigger.tscn"):
				_boss = enemy
		if _boss == null or _thrown_index < 0:
			print("sala sem chefe ou sem o morto arremessado  FALHOU")
			quit(1)
			return
		_boss.connect(&"special_cast", func(special: StringName) -> void:
			if special == &"thrown_body" and _cast_at < 0:
				_cast_at = _frame
				_cast = _boss.get(&"cast_point"))
		# Alguém parado perto do lugar do chefe: é o que o faz vir.
		var bait := Node2D.new()
		_boss.get_parent().add_child(bait)
		bait.global_position = _boss.global_position + Vector2(-500.0, 0.0)
		load("res://src/core/util/scope.gd").call(&"join", bait, &"hero")
	if _boss == null:
		return
	var enemies: Dictionary = _room.get(&"enemies")
	if _cast_at < 0 and enemies.has(_thrown_index):
		_early = true
	if _cast_at > 0 and _risen_x < -1.0e5 and enemies.has(_thrown_index):
		_husk = enemies[_thrown_index]
		_risen_x = _husk.global_position.x
		_risen_y = _husk.global_position.y
	if (_cast_at > 0 and _frame >= _cast_at + 200) or _frame >= STEPS:
		# Golpe Desenterrar: com mortos na terra pode sair; sem nenhum, não.
		_spare_before = _boss.get(&"spare_dead")
		_boss.get(&"health").set(&"current_health", 10)
		_picks_spare = _picked_exhume()
		_boss.set(&"spare_dead", 0)
		_picks_full = _picked_exhume()
		var state := ""
		var landed := Vector2.ZERO
		if is_instance_valid(_husk):
			state = String(_husk.get_node("StateMachine").get(&"current_state").name)
			landed = _husk.global_position
		var ok := true
		for check: Array in [["o corpo foi arremessado", _cast_at > 0],
				["o morto não estava de pé antes", not _early],
				["entrou na sala na mão dele", absf(_risen_x - _cast.x) < 8.0 and absf(_risen_y - _cast.y) < 8.0],
				["caiu à frente dele e se levantou", absf(landed.x - _cast.x) > 120.0 and landed.y > _cast.y + 60.0
					and state != "Knockdown" and state != "Spawn"],
				["a sala contou os mortos que sobram na terra", _spare_before > 0],
				["Desenterrar só sai com morto na terra", _picks_spare and not _picks_full]]:
			print("%s: %s" % [check[0], "ok" if check[1] else "FALHOU"])
			ok = ok and check[1]
		print(_cast_at, " ", _cast, " ", _risen_x, " ", landed, " ", state, " ", _spare_before, " ", _picks_spare, " ", _picks_full)
		print("OK" if ok else "FALHOU")
		quit(0 if ok else 1)
