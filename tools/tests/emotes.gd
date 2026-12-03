extends SceneTree
## Confere os gestos do herói (teclas 1 a 5) no Pátio de Treino: cada gesto
## começa parado, os de pose ficam até o jogador se mexer, o de inspecionar
## a arma volta sozinho à guarda e a tecla 5 (ainda sem gesto) não faz nada.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/emotes.gd
## Com uma pasta depois de "--", grava um quadro da tela a cada 4 passos
## (rodar com xvfb-run e --rendering-driver opengl3).

## quadro -> [ação, apertou]
const SCRIPT: Array = [
	[60, &"emote_1", true], [62, &"emote_1", false],
	[240, &"emote_2", true], [242, &"emote_2", false],
	[420, &"emote_3", true], [422, &"emote_3", false],
	[600, &"move_right", true], [615, &"move_right", false],
	[660, &"emote_4", true], [662, &"emote_4", false],
	[860, &"emote_5", true], [862, &"emote_5", false],
	[900, &"emote_2", true], [902, &"emote_2", false],
	[960, &"attack", true], [962, &"attack", false],
]
## quadro -> estado esperado do herói.
const EXPECTED: Dictionary = {
	50: &"Idle", 120: &"Emote", 230: &"Emote", 300: &"Emote", 500: &"Emote", 608: &"Move",
	650: &"Idle", 700: &"Emote", 830: &"Idle", 880: &"Idle", 950: &"Emote", 966: &"Attack",
}
const FRAMES := 1000

var _frame: int = -1
var _hero: Node
var _failures: int = 0
var _shots: String = ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_shots = args[0] if not args.is_empty() else ""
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
	if EXPECTED.has(_frame):
		var state: StringName = _hero.state_machine.get_current_state_name()
		var ok: bool = state == EXPECTED[_frame]
		_failures += 0 if ok else 1
		print("%s quadro %d: %s (esperado %s)" % ["ok  " if ok else "FALHA", _frame, state, EXPECTED[_frame]])
	if _shots != "" and _frame % 4 == 0:
		root.get_texture().get_image().save_png("%s/%04d.png" % [_shots, _frame / 4])
	if _frame >= FRAMES:
		print("gestos: %s" % ("tudo certo" if _failures == 0 else "%d falhas" % _failures))
		quit(1 if _failures > 0 else 0)
