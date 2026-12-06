extends SceneTree
## Retrato só do fundo do palco: uma vista, uma faixa da praga, sem sala na
## frente. Serve para conferir a vila e o que a praga põe por cima dela.
##
## Uso: xvfb-run -a godot --rendering-driver opengl3 -s tools/tests/backdrop_shot.gd -- --vista=high --plague=2 --lift=-60 --out=/tmp/fundo.png

var _frames := 0
var _out := "/tmp/fundo.png"


func _initialize() -> void:
	var vista := &"high"
	var plague := -1
	var lift := 0.0
	var x := 0.0
	for argument: String in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=")
		match pair[0]:
			"vista": vista = StringName(pair[1])
			"plague": plague = int(pair[1])
			"lift": lift = float(pair[1])
			"x": x = float(pair[1])
			"out": _out = pair[1]
	var stage := Node2D.new()
	var camera := Camera2D.new()
	camera.position = Vector2(x, -180.0)
	stage.add_child(camera)
	var backdrop: CanvasLayer = load("res://src/world/map/stage_backdrop.gd").new()
	backdrop.set(&"vista", vista)
	backdrop.set(&"horizon_lift", lift)
	backdrop.set(&"room_width", 1600.0)
	backdrop.set(&"plague_band", plague)
	stage.add_child(backdrop)
	root.add_child(stage)
	camera.make_current()
	process_frame.connect(_on_frame)


func _on_frame() -> void:
	_frames += 1
	if _frames == 20:
		root.get_texture().get_image().save_png(_out)
		quit()
