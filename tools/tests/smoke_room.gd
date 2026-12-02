extends SceneTree
## Fumaça: põe o herói numa sala do mundo com inimigos, anda, bate, pula e
## esquiva por meio minuto. Não confere números; serve para pegar erro de
## script em combate de verdade (golpe, dano, morte).
##
## Uso: godot --headless -s tools/tests/smoke_room.gd

const FRAMES := 1800

var _frame: int = 0
var _started: bool = false


func _initialize() -> void:
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	var hero := get_first_node_in_group(&"hero")
	if hero == null:
		return
	_frame += 1
	_hold(&"move_right", _frame % 400 < 300)
	_hold(&"move_left", _frame % 400 >= 320)
	_hold(&"attack", _frame % 20 < 3)
	_hold(&"jump", _frame % 90 < 8)
	_hold(&"dodge", _frame % 150 < 3)
	_hold(&"skill_1", _frame % 300 < 3)
	if _frame % 300 == 0:
		print("quadro %d: %s vida %d em %s" % [_frame, hero.state_machine.get_current_state_name(), hero.health.current_health, hero.global_position.round()])
	if _frame >= FRAMES:
		quit()


func _hold(action: StringName, pressed: bool) -> void:
	if Input.is_action_pressed(action) == pressed:
		return
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
