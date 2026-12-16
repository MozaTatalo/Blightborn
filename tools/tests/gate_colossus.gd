extends SceneTree
## Confere o Colosso do Portão (raid 3):
## 1) acima da metade da vida: só estocada e pancada (sem aríete nem tremor);
## 2) abaixo da metade: vira de fase (rage), passa a andar de guarda erguida
##    (guard_idle/guard_chase) e o escudo segura golpe da frente, mas não pelas
##    costas nem de cima;
## 3) de longe, com o herói encostado na parede: investe com o aríete, crava
##    na parede (stuck) e usa o tremor de perto.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/gate_colossus.gd

const BOSS := "res://src/actors/enemies/husk/colossus_gate.tscn"

var _frame: int = 0
var _hero: Node2D
var _floor_y: float = 0.0
var _boss: Node2D
var _pin_x: float = 0.0
var _moves1: Dictionary = {}
var _moves2: Dictionary = {}
var _anims2: Dictionary = {}
var _block := {}
var _wall_x: float = 0.0


func _initialize() -> void:
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _spawn(offset: float) -> Node2D:
	var body: Node2D = (load(BOSS) as PackedScene).instantiate()
	body.set(&"aggro_range", 0.0)
	body.set(&"spawn_time", 0.05)
	body.set(&"lurk_range", 0.0)
	body.set(&"entrance_animation", &"")
	body.set(&"entrance_from", Vector2.ZERO)
	body.position = Vector2(_hero.global_position.x + offset, _floor_y - 4.0)
	_hero.get_parent().add_child(body)
	(body.get(&"_cooldowns") as Dictionary).clear()
	return body


func _last_move() -> StringName:
	var mind: RefCounted = _boss.call(&"mind")
	return mind.get(&"_last_move") if mind != null else &""


func _fake_hit(from_x: float, height: float) -> bool:
	var hitbox: Node = load("res://src/components/hitbox.gd").new()
	var dummy := Node2D.new()
	_hero.get_parent().add_child(dummy)
	dummy.global_position = Vector2(from_x, _floor_y)
	dummy.add_child(hitbox)
	hitbox.set(&"attacker", dummy)
	hitbox.global_position = Vector2(from_x, _boss.global_position.y - height)
	var ok: bool = _boss.call(&"blocks", hitbox)
	dummy.queue_free()
	return ok


## Ergue uma parede de teste à esquerda do herói (camada 1, como os maciços).
func _find_wall() -> float:
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(40.0, 300.0)
	shape.shape = box
	wall.add_child(shape)
	_hero.get_parent().add_child(wall)
	var x := _pin_x - 30.0
	wall.global_position = Vector2(x - 20.0, _floor_y - 150.0)
	return x


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero == null:
		return
	_frame += 1
	_hero.health.current_health = _hero.health.max_health
	if _frame == 20:
		_floor_y = _hero.global_position.y
		for node: Node in _hero.get_parent().get_children():
			if node.has_method(&"pick_move"):
				node.queue_free()
	if _frame == 30:
		_pin_x = _hero.global_position.x
		_boss = _spawn(110.0)
	if _frame > 30:
		_hero.global_position.x = _pin_x
	if _frame > 31 and not is_instance_valid(_boss):
		print("o chefe sumiu no quadro ", _frame)
		quit(1)
		return
	if _frame > 30 and _frame < 900:
		var move := _last_move()
		if move != &"":
			_moves1[move] = true
	if _frame == 900:
		var health: Node = _boss.get(&"health")
		health.set(&"current_health", int(health.get(&"max_health")) / 2 + 2)
		health.call(&"take_damage", 5, _hero)
	if _frame > 900:
		_anims2[_boss.get(&"animation_now")] = true
	if _frame > 905 and _block.is_empty() and _boss.get(&"animation_now") in [&"guard_idle", &"guard_chase"]:
		var side: float = (_boss.get(&"facing") as Vector2).x
		var x: float = _boss.global_position.x
		_block = {
			"frente": _fake_hit(x + side * 60.0, 60.0),
			"costas": _fake_hit(x - side * 60.0, 60.0),
			"de cima": _fake_hit(x + side * 60.0, 170.0),
		}
	if _frame == 1300:
		_wall_x = _find_wall()
		_boss.global_position = Vector2(_pin_x + 520.0, _floor_y - 4.0)
		(_boss.get(&"_cooldowns") as Dictionary).clear()
	if _frame > 1300:
		var move := _last_move()
		if move != &"":
			_moves2[move] = true
	if _frame >= 3300:
		_report()


func _report() -> void:
	print("1) golpes acima da metade: ", _moves1.keys())
	print("2) animações depois da virada: ", _anims2.keys())
	print("   escudo: ", _block)
	print("3) golpes na fase 2 (parede em x=", _wall_x, "): ", _moves2.keys())
	var phase1_ok := not _moves1.has(&"gate_ram") and not _moves1.has(&"gate_quake") and _moves1.size() >= 2
	var phase2_ok := _anims2.has(&"rage") and (_anims2.has(&"guard_idle") or _anims2.has(&"guard_chase"))
	var block_ok: bool = _block.get("frente", false) and not _block.get("costas", true) and not _block.get("de cima", true)
	var ram_ok := _moves2.has(&"gate_ram") and _anims2.has(&"stuck")
	print("fase1 ", phase1_ok, " | virada ", phase2_ok, " | escudo ", block_ok, " | aríete cravado ", ram_ok, " | tremor ", _moves2.has(&"gate_quake"))
	var ok: bool = phase1_ok and phase2_ok and block_ok and ram_ok and _moves2.has(&"gate_quake")
	print("OK" if ok else "FALHOU")
	quit(0 if ok else 1)
