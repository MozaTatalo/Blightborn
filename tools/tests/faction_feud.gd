extends SceneTree
## Confere a briga de facções sem rede: numa sala do servidor com a região
## Disputada os Saqueadores ficam de pé, eles e a praga se ferem, e ninguém
## fere os da própria facção. Com a região Tomada eles não aparecem.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/faction_feud.gd

const FRAMES := 2400

## Sem tipos: os scripts do jogo dependem dos autoloads, que ainda não
## existem quando este arquivo é compilado.
var _room: Node
var _taken: Node
var _started: bool = false
var _frame: int = 0
var _feuds: Dictionary = {}
var _same_faction_hits: int = 0


func _initialize() -> void:
	physics_frame.connect(_on_physics_frame)


func _start() -> void:
	var room_script: GDScript = load("res://src/net/server/server_room.gd")
	var region_script: GDScript = load("res://src/net/server/server_region.gd")
	_room = room_script.new(&"dry_cistern")
	_room.set(&"region", region_script.new())
	_room.connect(&"feud_kill", func(faction: StringName) -> void: _feuds[faction] = int(_feuds.get(faction, 0)) + 1)
	root.add_child(_room)
	var taken: RefCounted = region_script.new()
	taken.set(&"plague", 90.0)
	_taken = room_script.new(&"rampart")
	_taken.set(&"region", taken)
	root.add_child(_taken)


func _on_physics_frame() -> void:
	if not _started:
		_started = true
		_start()
	_frame += 1
	if _frame == 5:
		for enemy: Node in _room.get(&"enemies").values():
			enemy.get(&"hurtbox").connect(&"hit_received", _on_hit.bind(enemy))
	if _frame < FRAMES:
		return
	var failed := 0
	failed += _check(_count(_taken, &"raider") == 0, "região Tomada não tem Saqueadores")
	failed += _check(_count(_taken, &"plague") > 0, "região Tomada mantém a praga")
	failed += _check(not _feuds.is_empty(), "as facções se mataram (%s)" % [_feuds])
	failed += _check(_same_faction_hits == 0, "ninguém feriu a própria facção")
	print("briga de facções: %s  quedas=%s" % ["OK" if failed == 0 else "%d FALHAS" % failed, _feuds])
	quit(failed)


func _on_hit(hitbox: Node, victim: Node) -> void:
	var attacker: Node = hitbox.call(&"get_attacker")
	if attacker != null and attacker.get(&"faction") != null and attacker.get(&"faction") == victim.get(&"faction"):
		_same_faction_hits += 1


func _count(room: Node, faction: StringName) -> int:
	var count := 0
	for enemy: Node in room.get(&"enemies").values():
		if enemy.get(&"faction") == faction:
			count += 1
	return count


func _check(ok: bool, what: String) -> int:
	if not ok:
		print("FALHOU: " + what)
	return 0 if ok else 1
