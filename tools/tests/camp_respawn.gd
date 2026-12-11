extends SceneTree
## Confere, sem rede, que trocar de build na fogueira do acampamento não
## desfaz o descanso: o herói oficial é refeito com a vida e a mana que tinha
## na hora, não com as que trouxe da sala anterior.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/camp_respawn.gd

## Sem tipos: os scripts do jogo dependem dos autoloads, que ainda não
## existem quando este arquivo é compilado.
var _room: Node
var _player: RefCounted
var _frame: int = 0
var _failed: int = 0


func _initialize() -> void:
	physics_frame.connect(_on_physics_frame)


func _health() -> Node:
	return _player.get(&"hero").get(&"health")


func _on_physics_frame() -> void:
	_frame += 1
	match _frame:
		1:
			_room = load("res://src/net/server/server_room.gd").new(&"breach_camp")
			root.add_child(_room)
			_player = load("res://src/net/server/server_player.gd").new()
			_player.set(&"id", 1)
			_player.set(&"peer", 99)
			# Chegou ferido da sala anterior: 30 de vida, 5 de mana.
			_player.set(&"carry", {"health": 30, "mana": 5.0})
			_room.call(&"add_player", _player, _room.get(&"layout").get(&"exits").keys()[0])
		10:
			_check(_health().current_health == 30, "chega com a vida que trouxe (30)")
			_room.call(&"rest_player", _player)
			_check(_health().current_health == _health().max_health, "descansar cura tudo")
			_player.get(&"hero").get(&"mana").set(&"current", 12.0)
		20:
			# Comprou um nó ou trocou de arma: o servidor refaz o herói no lugar.
			_room.call(&"respawn_player", _player)
		30:
			_check(_health().current_health == _health().max_health,
				"trocar de build depois de descansar mantém a vida cheia (ficou %d)" % _health().current_health)
			_check(is_equal_approx(_player.get(&"hero").get(&"mana").get(&"current"), 12.0), "e a mana de agora")
			_health().call(&"take_damage", 40, null)
		40:
			var left: int = _health().current_health
			_room.call(&"respawn_player", _player)
			_check(_health().current_health == left, "ferido, trocar de build não cura (%d -> %d)" % [left, _health().current_health])
			print("fogueira do acampamento: %s" % ("OK" if _failed == 0 else "%d FALHAS" % _failed))
			quit(_failed)


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FALHA ") + what)
	if not ok:
		_failed += 1
