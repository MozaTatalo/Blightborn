extends SceneTree
## Confere a fenda da Pilha (pedido do Italo, 2026-12-07): só passa quem
## corre, pula e dá o arranco no ar. O herói corre pelo alto do muro, pula
## na beira e (com --dash=N) dá o arranco N quadros depois do pulo.
## Imprime PASSOU (terminou no outro lado) ou CAIU (no fundo da fenda).
##
## Uso: BLIGHTBORN_CALM=1 godot --headless --fixed-fps 60 -s tools/tests/pile_gap.gd -- --dash=20
## Casos: --dash=-1 (sem arranco) CAI; --dash=16 (arranco antes do alto) CAI;
## --dash=24, 32, 40 PASSAM; --walk --dash=32 e 40 (andando, sem correr) CAEM.

const PILE := preload("res://src/world/rooms/layouts/the_pile.gd")

var _frame := -1
var _dash_at := -1
## Quantos px antes da beira ele pula (--early=N; o padrão 2 é pular quase na beira).
var _early := 2.0
## --walk: sem correr (sem o toque duplo). Com o arranco, ainda tem que CAIR.
var _walk := false
var _jump_frame := -1
var _map: Node2D
## Onde o herói estava (x) ao descer de volta à altura do muro: o alcance.
var _reach: float = -1.0
var _hero: Node2D


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--dash="):
			_dash_at = int(argument.trim_prefix("--dash="))
		elif argument == "--walk":
			_walk = true
		elif argument.begins_with("--early="):
			_early = float(argument.trim_prefix("--early="))
	root.get_node(^"WorldState").set(&"room_id", &"the_pile")
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_tick)


func _tick() -> void:
	_hero = get_first_node_in_group(&"hero") as Node2D
	if _hero == null or current_scene == null:
		return
	_map = current_scene.get(&"map")
	_frame += 1
	root.get_node("GameFeel").set("muted", true)
	if _frame == 10:
		_hero.global_position = _map.to_global(Vector2(PILE.WALL.x + 20.0, -PILE.TIER - 2.0))
	if _frame == 30 and not _walk:
		Input.action_press(&"move_right")
	if _frame == 33 and not _walk:
		Input.action_release(&"move_right")
	if _frame == 36:
		Input.action_press(&"move_right")
	var x := _map.to_local(_hero.global_position).x
	if _jump_frame < 0 and _frame > 36 and x >= PILE.GAP.x - _early:
		_jump_frame = _frame
		Input.action_press(&"jump")
	if _jump_frame > 0 and _frame == _jump_frame + 30:
		Input.action_release(&"jump")
	if _dash_at >= 0 and _jump_frame > 0 and _frame == _jump_frame + _dash_at:
		Input.action_press(&"dodge")
	if _dash_at >= 0 and _jump_frame > 0 and _frame == _jump_frame + _dash_at + 3:
		Input.action_release(&"dodge")
	if _jump_frame > 0 and _frame > _jump_frame + 3 and _reach < 0.0 and _map.to_local(_hero.global_position).y >= -PILE.TIER:
		_reach = _map.to_local(_hero.global_position).x
	if _jump_frame > 0 and _frame == _jump_frame + 90:
		var at := _map.to_local(_hero.global_position)
		var crossed := at.x > PILE.GAP.y and at.y < -PILE.TIER + 4.0
		print("%s dash=%d alcance x=%.0f (precisa > %.0f) herói em %s (fenda %s)" % ["PASSOU" if crossed else "CAIU", _dash_at, _reach, PILE.GAP.y - 6.0, at.round(), PILE.GAP])
		quit()
	if _frame > 600:
		print("TEMPO ESGOTADO")
		quit()
