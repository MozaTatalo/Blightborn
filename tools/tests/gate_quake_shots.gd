extends SceneTree
## Capturas do tremor do Colosso do Portão (fase 2) para montar um GIF.
## Uso: xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 -s tools/tests/gate_quake_shots.gd -- /tmp/pasta

const BOSS := "res://src/actors/enemies/husk/colossus_gate.tscn"
var _out := "/tmp/quake"
var _frame := 0
var _hero: Node2D
var _boss: Node2D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero == null:
		return
	_frame += 1
	_hero.health.current_health = _hero.health.max_health
	if _frame == 20:
		for node: Node in _hero.get_parent().get_children():
			if node.has_method(&"pick_move"):
				node.queue_free()
	if _frame == 30:
		_boss = (load(BOSS) as PackedScene).instantiate()
		_boss.set(&"aggro_range", 0.0)
		_boss.set(&"spawn_time", 0.05)
		_boss.set(&"lurk_range", 0.0)
		_boss.set(&"entrance_animation", &"")
		_boss.set(&"entrance_from", Vector2.ZERO)
		_boss.position = _hero.global_position + Vector2(170.0, -4.0)
		_hero.get_parent().add_child(_boss)
		_boss.set(&"raged", true)
	if _frame > 30:
		_hero.velocity = Vector2.ZERO
	if _frame == 33:
		var quake: Resource = load("res://src/actors/enemies/moves/gate_quake.tres")
		_boss.get(&"state_machine").call(&"transition_to", &"Attack", {"move": quake})
	if _frame >= 33 and _frame % 3 == 0:
		root.get_texture().get_image().save_png("%s/%04d.png" % [_out, _frame])
	if _frame >= 150:
		quit(0)
