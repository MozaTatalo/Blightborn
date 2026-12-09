extends SceneTree
## Retrato da tela de morte com uma conta de exemplo, para conferir o desenho.
##
## Uso: xvfb-run -a godot --rendering-driver opengl3 -s tools/tests/death_screen_shot.gd -- --out=/tmp/morte.png [--empty] [--candle]

var _frames := 0
var _out := "/tmp/morte.png"
var _screen: Control


func _initialize() -> void:
	var empty := false
	var candle := false
	for argument: String in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=")
		match pair[0]:
			"out": _out = pair[1]
			"empty": empty = true
			"candle": candle = true
	var record := root.get_node(^"RunRecord")
	record.set(&"last_ashes_lost", 0 if empty else (62 if candle else 124))
	record.set(&"last_ashes_kept", 62 if candle else 0)
	record.set(&"last_bandages_lost", 0 if empty else 2)
	var supplies: Array[StringName] = []
	if candle:
		supplies.append(&"votive_candle")
	record.set(&"last_supplies_lost", supplies)
	root.get_node(^"WorldState").set(&"room_id", &"cemetery")
	_screen = (load("res://src/ui/hud/death_screen.gd") as GDScript).new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_screen)
	_screen.set(&"_place", "Cemitério")
	_screen.set(&"_kills", 12)
	_screen.call(&"_open", true)
	process_frame.connect(_on_frame)


func _on_frame() -> void:
	_frames += 1
	if _frames == 330:
		root.get_texture().get_image().save_png(_out)
		quit()
