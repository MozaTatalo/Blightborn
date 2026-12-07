extends SceneTree
## Confere o mergulho em diagonal do Aurélio (↓ + Z no ar) no Pátio de Treino:
## 1) mergulhando em cima do boneco, acerta, NÃO quica e segue até o chão;
## 2) mergulhando longe de tudo, só pousa;
## 3) um mergulho por pulo: gasto, ↓ + Z no ar não dá outro até pisar.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/dive_strike.gd
## Com uma pasta depois de "--", grava um quadro da tela a cada passo
## (rodar com xvfb-run e --rendering-driver opengl3, sem --fixed-fps).

const Z := &"attack"
const D := &"move_down"
## Onde o herói começa cada caso, relativo ao boneco (pés), olhando para a direita.
const STARTS: Array[Vector2] = [Vector2(-130.0, -120.0), Vector2(-420.0, -80.0)]
const CASE_FRAMES := 120

var _frame: int = -1
var _case: int = -1
var _case_frame: int = 0
var _hero: Node
var _dummy: Node2D
var _dove: bool = false
var _bounced: bool = false
var _hits: int = 0
var _landed: bool = false
var _one_per_jump: bool = false
var _results: Array = []
var _shots: String = ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_shots = args[0] if not args.is_empty() else ""
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	var current := get_first_node_in_group(&"hero")
	if current == null:
		return
	if current != _hero:
		_hero = current
		# Os golpes direcionais se desbloqueiam na árvore: o teste libera todos.
		_hero.set(&"moves_free", true)
		_hero.hitbox.hit_landed.connect(func(_h: Object) -> void: _hits += 1)
	if _dummy == null:
		for node: Node in current_scene.find_children("*", "Node2D", true, false):
			if node.get_script() != null and node.get_script().get_global_name() == &"TrainingDummy":
				_dummy = node
	_frame += 1
	if _frame < 60 or _dummy == null:
		return
	if _case < 0 or _case_frame >= CASE_FRAMES:
		if _case >= 0:
			_results.append([_dove, _bounced, _hits > 0, _landed])
		_case += 1
		_case_frame = 0
		_dove = false
		_bounced = false
		_hits = 0
		_landed = false
		if _case >= STARTS.size():
			_report()
			return
		_hero.global_position = _dummy.global_position + STARTS[_case]
		_hero.velocity = Vector2.ZERO
		_hero.set_facing(Vector2.RIGHT)
		_hero.state_machine.transition_to(&"Air")
	_case_frame += 1
	if _case_frame == 4:
		Input.action_press(D)
		Input.action_press(Z)
	elif _case_frame == 7:
		Input.action_release(Z)
	elif _case_frame == 30:
		Input.action_release(D)
	var attack: Resource = _hero.current_attack
	var state: StringName = _hero.state_machine.get_current_state_name()
	if state == &"Attack" and attack != null and attack.id == &"dive_strike":
		_dove = true
	if _dove and not _hero.grounded and _hero.velocity.y < 0.0:
		_bounced = true
	if _dove and _hero.grounded:
		_landed = true
	if _case == 1 and _case_frame == 2:
		# Um mergulho por pulo: marcado como gasto no ar, ↓ + Z não dá outro.
		_hero.dive_spent = true
		_one_per_jump = _hero.directional_attack(3, true) == null
		_hero.dive_spent = false
	if _shots != "" and _case_frame % 2 == 0 and _case_frame < 70:
		root.get_texture().get_image().save_png("%s/%d_%03d.png" % [_shots, _case, _case_frame])


func _report() -> void:
	var failures := 0
	if _results[0] != [true, false, true, true]:
		failures += 1
		print("FALHA em cima do boneco [mergulhou, quicou, acertou, chegou ao chão]: %s" % [_results[0]])
	if _results[1] != [true, false, false, true]:
		failures += 1
		print("FALHA longe de tudo [mergulhou, quicou, acertou, chegou ao chão]: %s" % [_results[1]])
	if not _one_per_jump:
		failures += 1
		print("FALHA deu para mergulhar de novo no mesmo pulo")
	print("mergulho em diagonal: %s" % ("tudo certo" if failures == 0 else "%d falhas" % failures))
	quit(1 if failures > 0 else 0)
