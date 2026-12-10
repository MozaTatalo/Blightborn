extends SceneTree
## Confere o nascer (sair do chão) da Carcaça e do Vigia no chão plano:
## 1) tocam a animação "spawn" e ficam invulneráveis durante ela;
## 2) só passam a perseguir depois de [member Enemy.spawn_time];
## 3) o efeito de terra (husk_emerge) nasce junto.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/emerge_spawn.gd
## Com uma pasta depois de "--", grava capturas (xvfb-run, opengl3).

const SCENES := {
	"husk": "res://src/actors/enemies/husk/husk.tscn",
	"watcher": "res://src/actors/enemies/husk/watcher.tscn",
}
const AT := 20
const STEPS := 150

var _frame: int = 0
var _hero: Node2D
var _shots: String = ""
var _born: Dictionary = {}
var _left_at: Dictionary = {}
var _shielded: Dictionary = {}
var _fx_seen: bool = false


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
	_hero.velocity = Vector2.ZERO
	_hero.health.current_health = _hero.health.max_health
	if _frame == AT:
		var offset := 70.0
		for id: String in SCENES:
			var enemy: Node2D = (load(SCENES[id]) as PackedScene).instantiate()
			enemy.set(&"aggro_range", 0.0)
			enemy.set(&"roam_radius", 0.0)
			# A posição vem antes de entrar na cena, como no RoomPopulation:
			# o efeito de terra nasce onde o bicho está ao entrar.
			enemy.position = _hero.get_parent().to_local(_hero.global_position + Vector2(offset, 0.0))
			_hero.get_parent().add_child(enemy)
			_born[id] = enemy
			var machine: Node = enemy.get_node("StateMachine")
			machine.state_changed.connect(func(from: StringName, _to: StringName) -> void:
				if from == &"Spawn":
					_left_at[id] = _frame - AT)
			offset += 70.0
	if _frame == AT + 10:
		for id: String in _born:
			_shielded[id] = _born[id].hurtbox.save_state().has(&"spawn")
		for node: Node in get_nodes_in_group(&"vfx_layer"):
			for child: Node in node.get_children():
				if child.get(&"sheet_id") == &"husk_emerge":
					_fx_seen = true
	if _shots != "" and _frame >= AT and _frame % 3 == 0 and _frame < AT + 100:
		root.get_texture().get_image().save_png("%s/%04d.png" % [_shots, _frame])
	if _frame >= STEPS:
		_report()


func _report() -> void:
	var ok := _fx_seen
	print("efeito de terra: ", _fx_seen)
	for id: String in _born:
		var wanted := int(round(float(_born[id].get(&"spawn_time")) * 60.0))
		var left: int = _left_at.get(id, -1)
		print("%s: invulnerável nascendo = %s, saiu do nascer em %d passos (esperado ~%d)" % [id, _shielded.get(id), left, wanted])
		if not _shielded.get(id, false) or absi(left - wanted) > 3:
			ok = false
	print("OK" if ok else "FALHOU")
	quit(0 if ok else 1)
