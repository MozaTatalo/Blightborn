extends SceneTree
## Captura lado a lado: Pira da Vila nível 3 (F comum) e Pira despertada (F
## com as 3 brasas queimadas), no Pátio de Treino.
## Uso: xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720
##      --fixed-fps 60 -s tools/tests/awakened_shots.gd -- --shots=PASTA

var _frame: int = -1
var _hero: Node
var _dummy: Node2D
var _dir := ""
const PYRE_AT := 80
const AWAKE_AT := 520
const SPAN := 440


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_dir = arg.trim_prefix("--shots=")
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero != null and not _hero.get(&"moves_free"):
		# As 3 casas da Brasa vêm da árvore: o teste libera todas.
		_hero.set(&"moves_free", true)
	if _hero == null:
		return
	if _dummy == null:
		for node: Node in current_scene.find_children("*", "Node2D", true, false):
			if node.get_script() != null and node.get_script().get_global_name() == &"TrainingDummy":
				_dummy = node
	_frame += 1
	root.get_node("GameFeel").set("muted", true)
	if _frame == 40 and _dummy != null:
		_hero.global_position = _dummy.global_position + Vector2(-50.0, 0.0)
		_hero.set_facing(Vector2.RIGHT)
	if _frame == PYRE_AT:
		var pyre: Object = _hero.hero_class.skills[3].at_level(3)
		_hero.state_machine.transition_to(&"Skill", {"skill": pyre})
	if _frame == AWAKE_AT - 20:
		_hero.global_position = _dummy.global_position + Vector2(-50.0, 0.0)
		_hero.set_facing(Vector2.RIGHT)
	if _frame == AWAKE_AT - 10:
		# Carcaças para ver os tiques lançando (perto, meio e longe).
		for offset: float in [70.0, 150.0, 250.0]:
			var husk := (load("res://src/actors/enemies/husk/husk.tscn") as PackedScene).instantiate() as Node2D
			current_scene.add_child(husk)
			husk.global_position = _hero.global_position + Vector2(offset, -4.0)
			husk.get_node("HealthComponent").set("max_health", 99999)
			husk.get_node("HealthComponent").set("current_health", 99999)
	if _frame == AWAKE_AT:
		_hero.state_machine.transition_to(&"Skill", {"skill": _hero.signature.data.awakened})
	if _dir != "" and _frame % 3 == 0:
		if _frame >= PYRE_AT and _frame < PYRE_AT + SPAN:
			root.get_texture().get_image().save_png("%s/pyre_%04d.png" % [_dir, _frame - PYRE_AT])
		elif _frame >= AWAKE_AT and _frame < AWAKE_AT + SPAN:
			root.get_texture().get_image().save_png("%s/awake_%04d.png" % [_dir, _frame - AWAKE_AT])
	if _frame >= AWAKE_AT + SPAN:
		quit(0)
