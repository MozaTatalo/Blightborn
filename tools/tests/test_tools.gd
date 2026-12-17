extends SceneTree
## Confere as ferramentas de teste do menu do Esc sem servidor: Invisível
## (os inimigos largam o herói e não acertam), Limpar inimigos e a câmera
## afastada (a sala inteira cabe na tela sem a câmera sair da sala).
##
## Uso: BLIGHTBORN_ROOM=hanged_road godot --headless --fixed-fps 60 -s tools/tests/test_tools.gd

var _hero: Node
var _frame: int = 0
var _failed: bool = false


func _initialize() -> void:
	var room := OS.get_environment("BLIGHTBORN_ROOM")
	root.get_node("WorldState").room_id = StringName(room if room != "" else "hanged_road")
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FALHA ") + what)
	_failed = _failed or not ok


func _enemies() -> Array[Node]:
	return get_nodes_in_group(&"enemies").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())


func _on_physics_frame() -> void:
	if _hero == null:
		_hero = get_first_node_in_group(&"hero")
		return
	_frame += 1
	var net: Node = root.get_node("Net")
	if _frame == 20:
		_check(net.god_mode_allowed(), "sem servidor as ferramentas valem")
		_check(_enemies().size() > 0, "a sala tem inimigos (%d)" % _enemies().size())
		# Põe um inimigo colado no herói, de olho nele.
		var foe: Node2D = _enemies()[0]
		foe.global_position = (_hero as Node2D).global_position + Vector2(40, 0)
		net.set_unseen(true)
		_check(_hero.unseen and get_nodes_in_group(&"hero").is_empty(), "invisível: fora do grupo dos heróis")
		_check(_hero.hurtbox.save_state().has(&"unseen"), "invisível: não leva golpe")
	if _frame == 80:
		var any_target := false
		for foe: Node in _enemies():
			any_target = any_target or foe.has_target()
		_check(not any_target, "nenhum inimigo mira o herói invisível")
		net.set_unseen(false)
		_check(not _hero.unseen and not get_nodes_in_group(&"hero").is_empty(), "desligar volta ao grupo dos heróis")
		net.debug_enemies(true)
	if _frame == 84:
		_check(_enemies().is_empty(), "limpar tira todos os inimigos (%d)" % _enemies().size())
		var cam: Camera2D = current_scene.get_node("Camera")
		cam.set("test_zoom", 0.5)
	if _frame == 200:
		var cam: Camera2D = current_scene.get_node("Camera")
		_check(absf(cam.zoom.x - 0.5) < 0.01, "câmera afastada chega a 50%% (%.2f)" % cam.zoom.x)
		cam.set("test_zoom", 1.0)
		print("FALHOU" if _failed else "TUDO CERTO")
		quit(1 if _failed else 0)
