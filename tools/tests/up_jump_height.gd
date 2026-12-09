extends SceneTree
## Pulo pela seta ↑ ("Subir/Pular") tem a mesma altura do pulo por "Pular".
## Uso: BLIGHTBORN_CALM=1 godot --headless -s tools/tests/up_jump_height.gd

const KEYS: Array[StringName] = [&"jump", &"move_up"]

var _frame: int = 0
var _index: int = 0
var _start_y: float = 0.0
var _peak: float = 0.0
var _phase: int = 0
var _heights: Array[float] = []


func _initialize() -> void:
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	var hero := get_first_node_in_group(&"hero")
	if hero == null:
		return
	_frame += 1
	if _frame < 120:
		return
	var at: Vector2 = hero.global_position
	var state: StringName = hero.state_machine.get_current_state_name()
	var action := KEYS[_index]
	match _phase:
		0:
			if state == &"Idle":
				_start_y = at.y
				_peak = at.y
				Input.action_press(action)
				_phase = 1
		1:
			_peak = minf(_peak, at.y)
			if state == &"Idle" and hero.grounded and _start_y - _peak > 1.0:
				Input.action_release(action)
				_heights.append(_start_y - _peak)
				print("%s: subiu %.1f px" % [action, _start_y - _peak])
				_index += 1
				_phase = 0
				if _index >= KEYS.size():
					var ok := absf(_heights[0] - _heights[1]) < 2.0 and _heights[1] > 60.0
					print("OK" if ok else "FALHOU: alturas diferentes")
					quit(0 if ok else 1)
	if _frame > 2000:
		print("FALHOU: tempo")
		quit(1)
