extends SceneTree
## Subida no pulo: o herói segue uma lista de pontos (x, altura do piso)
## só andando e pulando, sem escada, e no fim pula pelo vão do teto (se a
## rota pedir) para a sala de cima. Confere que as tábuas de [method
## RoomLayout.add_hops] dão mesmo para subir com o pulo do jogo.
##
## Uso: BLIGHTBORN_CALM=1 godot --headless -s tools/tests/hop_climb.gd -- --route=cistern
## Com [code]--locked[/code] a conta não venceu o Coveiro: a rota da Cisterna
## tem de ficar presa na grade do vão do teto (tranca de [WorldKeys]).

const ROUTES := {
	"cistern": {"room": &"dry_cistern", "exit_to": &"rampart", "points": [
		[220, 46], [280, 92], [400, 138], [760, 184], [700, 230], [600, 276],
		[1100, 322], [1160, 368], [1300, 414], [1200, 460], [1260, 506], [1400, 552],
		[960, 598], [1020, 644], [1100, 690], [1110, 736], [1170, 782], [1212, 828]]},
	"ossuary": {"room": &"ossuary", "points": [
		[700, 0], [860, 46], [920, 92], [1100, 138], [1440, 184], [1380, 230], [1200, 276],
		[1300, 138], [1700, 0], [1540, 46], [1480, 92], [1300, 138], [600, 0], [340, 46], [400, 92], [500, 138],
		[1800, 0], [2060, 46], [2000, 92], [1900, 138]]},
	"rampart": {"room": &"rampart", "points": [
		[500, 0], [740, 46], [690, 92], [550, 138], [750, 184], [1000, 230], [1250, 184], [1260, 46],
		[1345, 92], [1600, 138], [2000, 46], [2325, 92], [2500, 138]]},
}
const LIMIT := 7200

var _route: Dictionary
var _points: Array = []
var _i := 0
var _frame := 0
var _jump_frames := 0
var _stuck := 0
var _locked := false
var _waited := 0


func _initialize() -> void:
	var key := "cistern"
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--route="):
			key = argument.trim_prefix("--route=")
		elif argument == "--locked":
			_locked = true
	_route = ROUTES[key]
	_points = _route["points"]
	root.get_node(^"WorldState").set(&"room_id", _route["room"])
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	var hero := get_first_node_in_group(&"hero")
	if hero == null:
		return
	_frame += 1
	if _frame == 1 and not _locked:
		# Conta que venceu o Coveiro: a grade deixa de prender o herói.
		root.get_node(^"Profile").get(&"state").call(&"complete_mission", &"last_rites")
		hero.collision_mask &= ~int(load("res://src/world/rooms/world_keys.gd").call(&"bit", &"gravedigger"))
	if _frame == 1:
		hero.global_position = Vector2(_points[0][0] - 120.0 if _points[0][1] > 0 else _points[0][0], 0.0)
	var world_room: StringName = root.get_node(^"WorldState").get(&"room_id")
	if _route.has("exit_to") and world_room == _route["exit_to"]:
		if _locked:
			print("FALHOU: passou pela grade trancada para %s" % world_room)
			quit(1)
			return
		print("OK: saiu pelo vão do teto para %s" % world_room)
		quit(0)
		return
	var at: Vector2 = hero.global_position
	var height := -at.y
	var floor_ok: bool = hero.is_on_floor()
	if OS.has_environment("HOP_TRACE") and _frame % 4 == 0:
		print(_frame, " ", at.round(), " ", floor_ok, " ", hero.state_machine.get_current_state_name())
	if _i >= _points.size():
		if _route.has("exit_to"):
			_press_jump(hero, floor_ok)
			_dir(0)
			_waited += 1
			if _locked and _waited > 600:
				print("OK: a grade trancada segurou o herói em %s" % at.round())
				quit(0)
		else:
			print("OK: %d pontos" % _points.size())
			quit(0)
		return
	var tx: float = _points[_i][0]
	var th: float = _points[_i][1]
	var dx := tx - at.x
	if floor_ok and absf(height - th) < 4.0 and absf(dx) < 14.0:
		print("ponto %d (quadro %d): %s" % [_i, _frame, at.round()])
		_i += 1
		_stuck = 0
		_jump_frames = 0
		_hold(&"jump", false)
		_dir(0)
		return
	if th > height + 4.0:
		# Pula perto do ponto ou na beirada (como um jogador faria).
		var edge: bool = floor_ok and not hero.test_move(
				hero.global_transform.translated(Vector2(signf(dx) * 10.0, 0.0)), Vector2(0.0, 6.0))
		if floor_ok and (absf(dx) < 70.0 or edge):
			_press_jump(hero, floor_ok)
		elif _jump_frames > 0:
			_press_jump(hero, floor_ok)
	elif th < height - 4.0 and floor_ok and absf(dx) < 14.0:
		_hold(&"move_down", true)
		_press_jump(hero, floor_ok)
	else:
		_hold(&"jump", false)
	if _jump_frames == 0 and not Input.is_action_pressed(&"jump"):
		_hold(&"move_down", false)
	_dir(signf(dx) if absf(dx) > 6.0 else 0.0)
	_stuck += 1
	if _stuck > 900 or _frame > LIMIT:
		print("FALHOU indo ao ponto %d %s: herói em %s, piso=%s, estado=%s, vel=%s" % [_i, _points[_i], at.round(), floor_ok, hero.state_machine.get_current_state_name(), hero.velocity])
		quit(1)


func _press_jump(_hero: Node, floor_ok: bool) -> void:
	if _jump_frames == 0 and floor_ok:
		_jump_frames = 24
	if _jump_frames > 0:
		_jump_frames -= 1
		_hold(&"jump", _jump_frames > 0)


func _dir(d: float) -> void:
	_hold(&"move_right", d > 0.0)
	_hold(&"move_left", d < 0.0)


func _hold(action: StringName, pressed: bool) -> void:
	if Input.is_action_pressed(action) == pressed:
		return
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)
