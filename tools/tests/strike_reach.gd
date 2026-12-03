extends SceneTree
## Confere se o golpe pega onde a espada aparece: no Pátio de Treino, põe o
## herói a várias distâncias do boneco e dá um golpe (Z). Perto do alcance
## desenhado da lâmina tem que acertar; além dele, não.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/strike_reach.gd

## [distância até o centro do boneco (px), deve acertar].
const CASES: Array = [[30.0, true], [50.0, true], [62.0, true], [85.0, false]]
## Passos mínimos por caso; depois espera o golpe acabar (o congelamento do
## acerto usa relógio de verdade e estica o golpe em passos).
const WAIT := 30

var _hero: Node2D
var _dummy: Node2D
var _case: int = -1
var _frame: int = 0
var _warmup: int = 0
var _failed: bool = false
var _landed: int = 0
var _wired: Node


func _initialize() -> void:
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero == null:
		return
	if _wired != _hero:
		_wired = _hero
		_hero.hitbox.hit_landed.connect(func(_hurtbox: Area2D) -> void: _landed += 1)
	_warmup += 1
	if _warmup < 30:
		return
	if _dummy == null:
		_dummy = _find_dummy(root)
		if _dummy == null:
			print("FALHOU: boneco de treino não encontrado")
			quit(1)
			return
	if _case < 0:
		_next()
		return
	_frame += 1
	if _frame == 3:
		Input.action_press(&"attack")
	elif _frame == 6:
		Input.action_release(&"attack")
	elif _frame >= WAIT and _hero.state_machine.get_current_state_name() != &"Attack":
		var distance: float = CASES[_case][0]
		var expected: bool = CASES[_case][1]
		var hit := _landed > 0
		var ok := hit == expected
		_failed = _failed or not ok
		print("%s a %d px: %s (esperado: %s)" % ["ok   " if ok else "FALHA", int(distance),
			"acertou" if hit else "não acertou", "acertar" if expected else "não acertar"])
		_next()


func _next() -> void:
	_case += 1
	_frame = 0
	if _case >= CASES.size():
		print("FALHOU" if _failed else "PASSOU")
		quit(1 if _failed else 0)
		return
	_landed = 0
	_hero.global_position = _dummy.global_position - Vector2(CASES[_case][0], 0.0)
	_hero.velocity = Vector2.ZERO
	_hero.set_facing(Vector2.RIGHT)


func _find_dummy(node: Node) -> Node2D:
	if node is Node2D and node.get("_hits") != null and node.get("_lean") != null:
		return node
	for child: Node in node.get_children():
		var found := _find_dummy(child)
		if found != null:
			return found
	return null
