extends SceneTree
## Confere a entrada do Carrasco: fica pendurado na forca ("lurk",
## invulnerável) enquanto o herói está longe; quando ele chega perto, corta
## a corda, cai e só então persegue.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/executioner_entrance.gd
## Com uma pasta depois de "--", grava capturas (xvfb-run, opengl3).

const AT := 30
const NEAR_AT := 150
const STEPS := 330
const GALLOWS := Vector2(60.0 - 12.0, 0.0)

var _frame: int = 0
var _hero: Node2D
var _boss: Node2D
var _shots: String = ""
var _log: Array = []
var _shielded: bool = false
var _left_at: int = -1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_shots = args[0] if not args.is_empty() and not args[0].begins_with("--") else ""
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero == null:
		return
	_frame += 1
	for node: Node in get_nodes_in_group(&"enemies"):
		if node != _boss and not node.is_queued_for_deletion():
			node.queue_free()
	_hero.health.current_health = _hero.health.max_health
	_hero.velocity = Vector2.ZERO
	if _frame == AT:
		_boss = load("res://src/actors/enemies/husk/executioner.tscn").instantiate()
		_boss.position = _hero.get_parent().to_local(_hero.global_position + Vector2(480.0, 0.0))
		_boss.animation_requested.connect(func(animation: StringName) -> void: _log.append([_frame, animation]))
		_hero.get_parent().add_child(_boss)
		_boss.get_node("StateMachine").state_changed.connect(func(from: StringName, _to: StringName) -> void:
			if from == &"Spawn":
				_left_at = _frame)
		if _shots != "":
			_hang_gallows()
	if _boss == null:
		return
	if _frame == NEAR_AT - 1:
		_shielded = _boss.hurtbox.save_state().has(&"spawn") and _left_at < 0
	if _frame == NEAR_AT:
		_hero.global_position.x = _boss.global_position.x - 170.0
	if _shots != "" and _frame >= NEAR_AT - 12 and _frame % 3 == 0 and _frame < NEAR_AT + 130:
		root.get_texture().get_image().save_png("%s/%04d.png" % [_shots, _frame])
	if _frame >= STEPS:
		_report()


## Só para a captura: a forca alta atrás dele, como no Cadafalso.
func _hang_gallows() -> void:
	var atlas: Texture2D = load("res://assets/tilesets/props.png")
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/tilesets/props.json"))["props"]["gallows_tall"]
	var sprite := Sprite2D.new()
	sprite.texture = atlas
	sprite.region_enabled = true
	sprite.region_rect = Rect2(info["region"][0], info["region"][1], info["region"][2], info["region"][3])
	sprite.centered = false
	sprite.flip_h = true
	sprite.offset = -Vector2(info["anchor"][0], info["anchor"][1])
	_boss.get_parent().add_child(sprite)
	_boss.get_parent().move_child(sprite, 0)
	sprite.global_position = _boss.global_position + GALLOWS


func _report() -> void:
	print(_log)
	var spawn_at := -1
	for entry: Array in _log:
		if entry[1] == &"spawn":
			spawn_at = entry[0]
	var wanted := int(round(float(_boss.get(&"spawn_time")) * 60.0))
	var ok := true
	for check: Array in [["esperou pendurado e invulnerável", _shielded and _log.size() > 0 and _log[0][1] == &"lurk"],
			["só começou com o herói perto", spawn_at >= NEAR_AT and spawn_at <= NEAR_AT + 3],
			["entrada durou o tempo certo", _left_at > 0 and absi(_left_at - spawn_at - wanted) <= 3]]:
		print("%s: %s" % [check[0], "ok" if check[1] else "FALHOU"])
		ok = ok and check[1]
	print("OK" if ok else "FALHOU")
	quit(0 if ok else 1)
