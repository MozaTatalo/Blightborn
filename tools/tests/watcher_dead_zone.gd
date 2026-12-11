extends SceneTree
## Zona morta do Vigia (pedido do Italo, 2026-12-11): com o Vigia em cima de
## um andaime de 138 px e o herói embaixo, perto da beira, no chão ou na
## escada, ele tem que fazer alguma coisa: atirar ou descer. Nunca ficar só
## andando.
##
## Para cada posição do herói roda 9 s e conta os tiros e se ele desceu.
## Uso: godot --headless --fixed-fps 60 -s tools/tests/watcher_dead_zone.gd

const WATCHER := "res://src/actors/enemies/husk/watcher.tscn"
const RISE := 138.0
const WIDTH := 300.0
const RUN := 540
## [distância do herói à direita do Vigia (px), altura dos pés acima do chão (px; > 0 = na escada)]
const CASES: Array[Vector2] = [
	Vector2(95, 0), Vector2(60, 0), Vector2(30, 0), Vector2(0, 0), Vector2(140, 0), Vector2(200, 0),
	Vector2(70, 40), Vector2(70, 80), Vector2(70, 110), Vector2(40, 60), Vector2(110, 60),
]

var _frame: int = 0
var _hero: Node2D
var _watcher: Node2D
var _floor_y: float = 0.0
var _slab_x: float = 0.0
var _case: int = -1
var _case_frame: int = 0
var _shots: int = 0
var _came_down: bool = false
var _failed: int = 0


func _initialize() -> void:
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _next_case() -> void:
	if _case >= 0:
		var ok := _shots > 0 or _came_down
		if not ok:
			_failed += 1
		print("%s  herói a %3d px, %3d px acima do chão: tiros %d, desceu %s" % [
			"ok   " if ok else "FALHA", int(CASES[_case].x), int(CASES[_case].y), _shots, _came_down])
	_case += 1
	if _case >= CASES.size():
		print("OK" if _failed == 0 else "FALHOU (%d)" % _failed)
		quit(0 if _failed == 0 else 1)
		return
	if is_instance_valid(_watcher):
		_watcher.queue_free()
	_watcher = (load(WATCHER) as PackedScene).instantiate()
	_watcher.set(&"aggro_range", 0.0)
	_watcher.set(&"spawn_time", 0.05)
	_watcher.position = Vector2(_slab_x + WIDTH * 0.5, _floor_y - RISE - 4.0)
	_hero.get_parent().add_child(_watcher)
	(_watcher.get(&"_cooldowns") as Dictionary).clear()
	_watcher.animation_requested.connect(func(animation: StringName) -> void:
		if animation == &"spit_windup":
			_shots += 1)
	_shots = 0
	_came_down = false
	_case_frame = 0


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero == null:
		return
	_frame += 1
	_hero.health.current_health = _hero.health.max_health
	if _frame == 20:
		_floor_y = _hero.global_position.y
		_slab_x = _hero.global_position.x + 300.0
		for node: Node in _hero.get_parent().get_children():
			if node.has_method(&"pick_move"):
				node.queue_free()
		# Andaime de verdade: camada de plataforma, mão única.
		var slab := StaticBody2D.new()
		slab.collision_layer = 32
		slab.collision_mask = 0
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(WIDTH, 8.0)
		shape.shape = box
		shape.one_way_collision = true
		slab.add_child(shape)
		_hero.get_parent().add_child(slab)
		slab.global_position = Vector2(_slab_x + WIDTH * 0.5, _floor_y - RISE + 4.0)
	if _frame < 30:
		return
	if _case < 0 or _case_frame >= RUN:
		_next_case()
		if _case >= CASES.size():
			return
	_case_frame += 1
	# Herói preso no lugar do caso (medido a partir de onde o Vigia nasceu).
	_hero.global_position = Vector2(_slab_x + WIDTH * 0.5 + CASES[_case].x, _floor_y - CASES[_case].y)
	_hero.velocity = Vector2.ZERO
	_hero.set(&"grounded", CASES[_case].y <= 0.0)
	if is_instance_valid(_watcher) and _watcher.global_position.y > _floor_y - RISE * 0.5:
		_came_down = true
