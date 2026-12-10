extends SceneTree
## Volta do Acampamento: quem sobe pelo vão do teto de lá tem de aparecer
## de pé na beira do rombo da Falha na Muralha, e não dentro da pedra nem
## caindo de novo pelo rombo.
##
## Uso: BLIGHTBORN_CALM=1 godot --headless --fixed-fps 60 -s tools/tests/breach_return.gd

var _frame := 0
var _start := Vector2.ZERO


func _initialize() -> void:
	var world := root.get_node(^"WorldState")
	world.set(&"room_id", &"wall_breach")
	world.set(&"arrival_exit", &"breach")
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	var hero := get_first_node_in_group(&"hero") as Node2D
	if hero == null:
		return
	_frame += 1
	if _frame == 2:
		_start = hero.global_position
	if _frame < 120:
		return
	var room := str(root.get_node(^"WorldState").get(&"room_id"))
	var moved := hero.global_position - _start
	var ok := room == "wall_breach" and absf(moved.x) < 4.0 and absf(moved.y) < 4.0 and bool(hero.get(&"grounded"))
	print("%s: sala=%s chegou em %s, depois de 2 s está em %s, no chão=%s" % [
		"OK" if ok else "FALHOU", room, _start.round(), hero.global_position.round(), hero.get(&"grounded")])
	quit(0 if ok else 1)
