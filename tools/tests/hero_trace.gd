extends SceneTree
## Grava o que o herói faz, quadro a quadro, para uma sequência fixa de
## botões no Pátio de Treino. Serve para comparar duas versões do código:
## se o arquivo sai igual, o jogo se comporta igual.
##
## Uso: godot --headless -s tools/tests/hero_trace.gd -- saida.txt

const FRAMES := 1000
## quadro -> [ação, apertou]
const SCRIPT: Array = [
	[30, &"move_right", true], [90, &"jump", true], [96, &"jump", false], [150, &"move_right", false],
	[160, &"attack", true], [162, &"attack", false], [175, &"attack", true], [177, &"attack", false],
	[190, &"attack", true], [192, &"attack", false],
	[260, &"move_left", true], [263, &"move_left", false], [268, &"move_left", true],
	[330, &"attack", true], [332, &"attack", false], [360, &"move_left", false],
	[400, &"dodge", true], [402, &"dodge", false],
	[440, &"jump", true], [450, &"attack", true], [452, &"attack", false], [470, &"jump", false],
	[520, &"skill_1", true], [522, &"skill_1", false],
	[640, &"skill_2", true], [642, &"skill_2", false],
	[800, &"move_right", true], [810, &"jump", true], [840, &"jump", false],
	[870, &"dodge", true], [872, &"dodge", false], [900, &"attack", true], [902, &"attack", false],
	[905, &"dodge", true], [907, &"dodge", false], [960, &"move_right", false],
]

var _frame: int = -1
var _lines: PackedStringArray = []
var _hero: Node


func _initialize() -> void:
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	if _hero == null:
		_hero = get_first_node_in_group(&"hero")
		if _hero == null:
			return
	_frame += 1
	for step: Array in SCRIPT:
		if step[0] == _frame:
			var event := InputEventAction.new()
			event.action = step[1]
			event.pressed = step[2]
			Input.parse_input_event(event)
	var body := _hero as CharacterBody2D
	_lines.append("%d %s %.2f %.2f %.2f %.2f %d %.1f" % [
		_frame, _hero.state_machine.get_current_state_name(), body.position.x, body.position.y,
		body.velocity.x, body.velocity.y, _hero.health.current_health, _hero.mana.current,
	])
	if _frame >= FRAMES:
		var args := OS.get_cmdline_user_args()
		var file := FileAccess.open(args[0] if not args.is_empty() else "user://hero_trace.txt", FileAccess.WRITE)
		file.store_string("\n".join(_lines))
		file.close()
		quit()
