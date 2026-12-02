extends SceneTree
## Confere o chefe global sem rede: só aparece quando a região o desperta,
## a vida dele é da região (sobrevive à sala esvaziar), some quando o tempo
## dele acaba e, derrubado, avisa quem o feriu.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/global_boss.gd

## Sem tipos: os scripts do jogo dependem dos autoloads, que ainda não
## existem quando este arquivo é compilado.
var _region: RefCounted
var _room: Node
var _frame: int = 0
var _failed: int = 0
var _fell: Array = []


func _initialize() -> void:
	physics_frame.connect(_on_physics_frame)


func _new_room() -> Node:
	var room: Node = load("res://src/net/server/server_room.gd").new(&"ossuary")
	room.set(&"region", _region)
	root.add_child(room)
	return room


func _boss() -> Node:
	for enemy: Node in _room.get(&"enemies").values():
		if enemy.scene_file_path.ends_with("plague_mother.tscn"):
			return enemy
	return null


func _on_physics_frame() -> void:
	_frame += 1
	match _frame:
		1:
			_region = load("res://src/net/server/server_region.gd").new()
			_region.connect(&"global_boss_fell", func(hitters: Dictionary, by: String) -> void: _fell.append([hitters, by]))
			_room = _new_room()
		90:
			_check(_boss() == null, "dormindo, não aparece")
			_region.call(&"wake_boss")
		180:
			_check(_boss() != null and _boss().get(&"health").current_health == 4000, "desperto, aparece com a vida cheia")
			_boss().get(&"health").call(&"take_damage", 1500, null)
			_check(_region.get(&"boss_health") == 2500, "a vida que sobra fica com a região")
			_room.queue_free()
		200:
			_room = _new_room()
		290:
			_check(_boss() != null and _boss().get(&"health").current_health == 2500, "sala nova, mesma vida")
			_region.set(&"boss_until", 0.0)
			_region.call(&"advance", 1.0)
			_check(not _region.get(&"boss_awake"), "o tempo dele acaba e ele dorme")
		380:
			_check(_boss() == null, "foi embora: some da sala")
			_region.call(&"wake_boss")
			_region.call(&"boss_hit", "ana", 10, 3990)
		470:
			_check(_boss() != null and _boss().get(&"health").current_health == 3990, "desperta de novo com a vida da região")
			var before: float = _region.get(&"plague")
			_boss().get(&"health").call(&"take_damage", 99999, null)
			_check(not _region.get(&"boss_awake") and _fell.size() == 1 and _fell[0][0].has("ana"), "derrubado: dorme e avisa quem o feriu")
			_check(_region.get(&"plague") <= before - 19.0, "derrubá-lo baixa a praga")
		560:
			_check(_region.get(&"next_boss_at") > Time.get_unix_time_from_system() + 20000.0, "só desperta de novo muito depois")
			print("chefe global: %s" % ("OK" if _failed == 0 else "%d FALHAS" % _failed))
			quit(_failed)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FALHOU: " + what)
