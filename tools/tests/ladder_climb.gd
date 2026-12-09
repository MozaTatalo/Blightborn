extends SceneTree
## Escada de mão: o herói anda até a primeira escada da Estrada dos
## Enforcados, sobe segurando "cima", fica de pé no andaime, desce segurando
## "baixo", sobe de novo até o meio e solta com o pulo.
##
## Uso: BLIGHTBORN_CALM=1 godot --headless -s tools/tests/ladder_climb.gd
## (a variável deixa a sala sem inimigos: o teste é só da escada)

const LADDER_X := 545.0
const TOP := -138.0
const LIMIT := 3600

var _frame: int = 0
var _step: int = 0
var _failed: bool = false
var _tap: int = 0


func _initialize() -> void:
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	var hero := get_first_node_in_group(&"hero")
	if hero == null:
		return
	_frame += 1
	var at: Vector2 = hero.global_position
	var state: StringName = hero.state_machine.get_current_state_name()
	match _step:
		0:
			_hold(&"move_right", at.x < LADDER_X - 2.0)
			_hold(&"move_left", at.x > LADDER_X + 6.0)
			if absf(at.x - LADDER_X) <= 6.0:
				_next("chegou ao pé", at, state)
		1:
			_hold(&"move_right", false)
			_hold(&"move_left", false)
			_hold(&"move_up", true)
			if state == &"Idle" and absf(at.y - TOP) < 3.0:
				_hold(&"move_up", false)
				_next("subiu e ficou de pé no andaime", at, state)
		2:
			_hold(&"move_down", true)
			if state == &"Idle" and absf(at.y) < 3.0:
				_hold(&"move_down", false)
				_next("desceu até o chão", at, state)
		3:
			_hold(&"move_up", true)
			if state == &"Climb" and at.y < TOP * 0.5:
				_shot()
				_hold(&"move_up", false)
				_tap = 0
				_next("no meio da escada, soltou a seta", at, state)
		4:
			# Solta e aperta ↑ de novo: na escada ela só sobe, nunca pula.
			_tap += 1
			_hold(&"move_up", _tap >= 6 and _tap < 9)
			if _tap >= 6 and state != &"Climb":
				print("FALHOU: ↑ na escada tirou o herói dela (%s)" % state)
				quit(1)
			if _tap == 20:
				_hold(&"jump", true)
				_next("apertou ↑ de novo e seguiu na escada; pulou com Pular", at, state)
		5:
			_hold(&"jump", false)
			if state == &"Air":
				_next("soltou", at, state)
		6:
			if state == &"Idle" and absf(at.y) < 3.0:
				_next("caiu de pé no chão", at, state)
				print("OK")
				quit(0)
	if _frame >= LIMIT:
		print("FALHOU no passo %d: %s em %s" % [_step, state, at.round()])
		quit(1)


func _next(what: String, at: Vector2, state: StringName) -> void:
	print("passo %d (quadro %d): %s | %s em %s" % [_step, _frame, what, state, at.round()])
	_step += 1


func _hold(action: StringName, pressed: bool) -> void:
	if Input.is_action_pressed(action) == pressed:
		return
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


## Com --shot=arquivo.png (e tela, via xvfb), guarda o herói no meio da escada.
func _shot() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shot="):
			root.get_texture().get_image().save_png(argument.trim_prefix("--shot="))
