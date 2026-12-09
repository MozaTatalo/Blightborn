extends SceneTree
## Capturas da subida de escada (para comparar a animação).
## Uso: BLIGHTBORN_CALM=1 xvfb-run -a godot --rendering-driver opengl3 -s tools/tests/ladder_shots.gd -- --out=PASTA
## Grava sobe_NN.png (recorte em volta do herói subindo) e parado_A/B.png
## (soltou a seta no meio: o quadro tem que ser o mesmo nas duas).
## Com --top, sobe até o fim e grava topo_NN.png da chegada à beira.
## Com --down, sobe, para no andar e desce de novo gravando desce_NN.png.

const LADDER_X := 545.0
const TOP := -138.0
const CROP := Vector2i(110, 120)

var _frame: int = 0
var _step: int = 0
var _shots: int = 0
var _wait: int = 0
var _out: String = "/tmp"
var _top: bool = false
var _down: bool = false


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			_out = argument.trim_prefix("--out=")
		_top = _top or argument == "--top" or argument == "--down"
		_down = _down or argument == "--down"
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	var hero := get_first_node_in_group(&"hero")
	if hero == null:
		return
	_frame += 1
	load("res://src/world/lighting/day_cycle.gd").sync(12.0)
	var at: Vector2 = hero.global_position
	var state: StringName = hero.state_machine.get_current_state_name()
	match _step:
		0:
			_hold(&"move_right", at.x < LADDER_X - 2.0)
			_hold(&"move_left", at.x > LADDER_X + 6.0)
			if absf(at.x - LADDER_X) <= 6.0:
				_hold(&"move_right", false)
				_hold(&"move_left", false)
				_step = 1
		1 when _down:
			_hold(&"move_up", true)
			if state == &"Idle" and absf(at.y - TOP) < 3.0:
				_hold(&"move_up", false)
				_step = 3
		1 when _top:
			_hold(&"move_up", true)
			if state == &"ClimbTop" or (state == &"Climb" and at.y < TOP + 100.0) or (_shots > 0 and _wait < 12):
				_save(hero, "topo_%02d" % _shots)
				_shots += 1
				if state == &"Idle":
					_wait += 1
			if _wait >= 12:
				quit(0)
		1:
			_hold(&"move_up", true)
			if state == &"Climb" and _frame % 2 == 0:
				_save(hero, "sobe_%02d" % _shots)
				_shots += 1
			if state == &"Climb" and at.y < TOP * 0.55:
				_hold(&"move_up", false)
				_step = 2
		2:
			_wait += 1
			if _wait == 20:
				_save(hero, "parado_A")
			if _wait == 60:
				_save(hero, "parado_B")
				quit(0)
	if _step == 3:
		_wait += 1
		if _wait > 30:
			_hold(&"move_down", true)
		if _wait > 30 and (state == &"ClimbTop" or (state == &"Climb" and at.y < TOP + 100.0)):
			_save(hero, "desce_%02d" % _shots)
			_shots += 1
		if _shots > 0 and state == &"Climb" and at.y >= TOP + 100.0:
			quit(0)
	if _frame > 3000:
		quit(1)


func _save(hero: Node2D, name: String) -> void:
	var image := root.get_texture().get_image()
	# A tela é desenhada em 640x360 e ampliada: volta para o tamanho base.
	image.resize(640, 360, Image.INTERPOLATE_NEAREST)
	var center := Vector2i(hero.get_global_transform_with_canvas().origin)
	var rect := Rect2i(center - Vector2i(CROP.x / 2, CROP.y - 40), CROP)
	if _top:
		# Fixo no topo da escada, para ver o corpo subir.
		center.y -= roundi(hero.global_position.y - TOP)
		rect = Rect2i(center - Vector2i(70, 100), Vector2i(140, 150))
	image.get_region(rect.intersection(Rect2i(Vector2i.ZERO, image.get_size()))).save_png("%s/%s.png" % [_out, name])


func _hold(action: StringName, pressed: bool) -> void:
	if Input.is_action_pressed(action) == pressed:
		return
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)
