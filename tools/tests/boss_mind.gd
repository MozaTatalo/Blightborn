extends SceneTree
## Confere a cabeça de chefe ([EnemyBrain] com escolha de golpe por nota) no
## Coveiro:
## 1) sozinho, com o herói parado a 100 px: varia os golpes (3 ou mais
##    diferentes), levanta os mortos e respira entre sequências;
## 2) com 3 lacaios vivos: não levanta os mortos e fica atrás do bando.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/boss_mind.gd
## Outro chefe: acrescente "-- --boss=executioner" (o Carrasco).

var BOSS := "res://src/actors/enemies/husk/gravedigger.tscn"
const HUSK := "res://src/actors/enemies/husk/husk.tscn"

var _frame: int = 0
var _hero: Node2D
var _floor_y: float = 0.0
var _boss: Node2D
var _husks: Array[Node2D] = []
var _last: StringName = &""
var _last_stamp: int = -1
var _sequence: Array[StringName] = []
var _breathed: bool = false
var _raised_escorted: bool = false
var _rear_sum: float = 0.0
var _rear_frames: int = 0


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--boss="):
			BOSS = "res://src/actors/enemies/husk/%s.tscn" % argument.trim_prefix("--boss=")
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _spawn(path: String, offset: float) -> Node2D:
	var body: Node2D = (load(path) as PackedScene).instantiate()
	body.set(&"aggro_range", 0.0)
	body.set(&"spawn_time", 0.05)
	# Sem a entrada do chefe (chegada a pé e arremesso): aqui só a decisão.
	body.set(&"lurk_range", 0.0)
	body.set(&"entrance_animation", &"")
	body.set(&"entrance_from", Vector2.ZERO)
	body.position = Vector2(_hero.global_position.x + offset, _floor_y - 4.0)
	_hero.get_parent().add_child(body)
	(body.get(&"_cooldowns") as Dictionary).clear()
	return body


## Anota cada golpe novo que o chefe solta.
func _watch() -> void:
	var mind: RefCounted = _boss.call(&"mind")
	var used: Dictionary = mind.get(&"_used_at")
	var last: StringName = mind.get(&"_last_move")
	if last != &"" and (last != _last or used[last] != _last_stamp):
		_last = last
		_last_stamp = used[last]
		_sequence.append(last)
	if mind.call(&"holding"):
		_breathed = true


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero == null:
		return
	_frame += 1
	_hero.health.current_health = _hero.health.max_health
	if _frame == 20:
		_floor_y = _hero.global_position.y
		for node: Node in _hero.get_parent().get_children():
			if node.has_method(&"pick_move"):
				node.queue_free()
	if _frame == 30:
		_pin_x = _hero.global_position.x
		_boss = _spawn(BOSS, 100.0)
	if _frame > 30:
		# Preso no lugar: os golpes não o empurram para fora da sala.
		_hero.global_position.x = _pin_x
	if _frame > 31 and not is_instance_valid(_boss):
		print("a sala caiu no quadro ", _frame, " herói em ", _hero.global_position, " vida ", _hero.health.current_health)
		quit(1)
		return
	if _frame > 30 and _frame < 1800:
		_watch()
	if _frame == 1800:
		_boss.queue_free()
		_boss = _spawn(BOSS, 260.0)
		for offset: float in [60.0, 90.0, 120.0]:
			_husks.append(_spawn(HUSK, offset))
		_last = &""
		_solo = _sequence.duplicate()
		_sequence.clear()
	if _frame > 1800:
		for husk: Node2D in _husks:
			husk.get(&"health").set(&"current_health", husk.get(&"health").get(&"max_health"))
		_watch()
		if (_sequence.has(&"raise") or _sequence.has(&"sentence")):
			_raised_escorted = true
		if _boss.get(&"state_machine").call(&"get_current_state_name") == &"Chase" and _frame > 1900:
			_rear_sum += absf(_boss.global_position.x - _hero.global_position.x)
			_rear_frames += 1
	if _frame >= 2700:
		_report()


var _solo: Array[StringName] = []
var _pin_x: float = 0.0


func _report() -> void:
	var kinds: Dictionary = {}
	for id: StringName in _solo:
		kinds[id] = true
	var rear := _rear_sum / float(maxi(_rear_frames, 1))
	print("1) sozinho: ", _solo)
	print("   golpes diferentes: ", kinds.size(), " | levantou os mortos: ", (kinds.has(&"raise") or kinds.has(&"sentence")), " | respirou: ", _breathed)
	print("2) com lacaios: ", _sequence, " | levantou os mortos: ", _raised_escorted, " | distância média: ", rear)
	var ok := kinds.size() >= 3 and (kinds.has(&"raise") or kinds.has(&"sentence")) and _breathed and not _raised_escorted and rear >= 130.0
	print("OK" if ok else "FALHOU")
	quit(0 if ok else 1)
