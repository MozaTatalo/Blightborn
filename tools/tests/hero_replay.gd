extends SceneTree
## Prova que o herói pode ser rebobinado e refeito, que é o que a correção
## da rede precisa: de tempos em tempos volta alguns passos, refaz as mesmas
## entradas no mesmo quadro e confere se chegou exatamente ao mesmo momento.
##
## Uso: godot --headless -s tools/tests/hero_replay.gd
## Sai com código 1 se algum replay divergir.

const Trace := preload("res://tools/tests/hero_trace.gd")
## A cada tantos quadros, volta [constant REWIND] passos e refaz.
const CHECK_EVERY := 23
const REWIND := 15
const DELTA := 1.0 / 60.0
## Chaves do momento que precisam bater depois do replay.
const COMPARED: Array[String] = [
	"position", "velocity", "facing", "grounded", "collision_mask", "sprint_side",
	"dodge_cooldown", "skill_cooldowns", "mercy", "coyote", "drop",
	"state", "state_data", "input_buffer", "double_tap", "current_attack", "unstoppable",
]

var _frame: int = -1
## Sem tipo de propósito: este script roda fora do jogo, antes dos autoloads.
var _hero: Node
var _held: Dictionary[StringName, bool] = {}
## Últimos momentos e entradas, o mais antigo primeiro.
var _moments: Array[Dictionary] = []
var _inputs: Array[HeroInput] = []
var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	if _hero == null:
		_hero = get_first_node_in_group(&"hero")
		if _hero == null or _hero.state_machine.current_state == null:
			_hero = null
			return
		_hero.local_control = false
		# A Carcaça de treino sai de perto: acerto não se refaz no replay (o
		# golpe já acertou), então um golpe que pega nela dentro da janela
		# diverge sem ser erro do herói. O Contrafogo (A) a puxaria para cá.
		var sparring := current_scene.get_node_or_null(^"Entities/Sparring") as Node2D
		if sparring != null:
			sparring.global_position.x += 4000.0
	_frame += 1
	for step: Array in Trace.SCRIPT:
		if step[0] == _frame:
			_held[step[1]] = step[2]

	_moments.append(_hero.save_state())
	_inputs.append(_read_input())
	_hero.tick(_inputs[_inputs.size() - 1], DELTA)
	if _moments.size() > REWIND:
		_moments.pop_front()
		_inputs.pop_front()

	if _frame > REWIND and _frame % CHECK_EVERY == 0:
		_check()
	if _frame >= Trace.FRAMES:
		print("REPLAY: %d conferencias, %d divergencias" % [_checks, _failures])
		quit(1 if _failures > 0 else 0)


func _check() -> void:
	var lived: Dictionary = _hero.save_state()
	_hero.load_state(_moments[0])
	_hero.replaying = true
	for input: HeroInput in _inputs:
		_hero.tick(input, DELTA)
	_hero.replaying = false
	var redone: Dictionary = _hero.save_state()
	_checks += 1
	var wrong: PackedStringArray = []
	for key: String in COMPARED:
		if not _same(lived[key], redone[key]):
			wrong.append("%s: viveu %s, refez %s" % [key, lived[key], redone[key]])
	if not wrong.is_empty():
		_failures += 1
		print("quadro %d (%s) divergiu:\n  %s" % [_frame, lived["state"], "\n  ".join(wrong)])
	# Segue a partida do momento vivido, para um erro não contaminar o próximo teste.
	_hero.load_state(lived)


func _same(a: Variant, b: Variant) -> bool:
	if a is Vector2 and b is Vector2:
		return (a as Vector2).distance_to(b) < 0.01
	if a is float and b is float:
		return absf(float(a) - float(b)) < 0.0001
	if a is Dictionary and b is Dictionary:
		for key: Variant in a:
			if not b.has(key) or not _same(a[key], b[key]):
				return false
		return a.size() == b.size()
	if a is Array and b is Array:
		for index: int in a.size():
			if index >= b.size() or not _same(a[index], b[index]):
				return false
		return a.size() == b.size()
	return a == b


func _read_input() -> HeroInput:
	var input := HeroInput.new()
	var side := int(_held.get(&"move_right", false)) - int(_held.get(&"move_left", false))
	input.move = side * 127
	for action: StringName in HeroInput.PRESS_ACTIONS:
		if _held.get(action, false):
			input.buttons |= HeroInput.PRESS_ACTIONS[action]
	for action: StringName in HeroInput.HELD_ACTIONS:
		if _held.get(action, false):
			input.buttons |= HeroInput.HELD_ACTIONS[action]
	return input
