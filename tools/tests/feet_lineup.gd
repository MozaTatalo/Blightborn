extends SceneTree
## Fila de inimigos parados lado a lado no chão de uma sala, com a câmera
## ampliada, para conferir se os pés encostam no piso (pés flutuando).
##
## Uso: BLIGHTBORN_CALM=1 xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 -s tools/tests/feet_lineup.gd -- /tmp/pasta

const LINEUP := [
	"res://src/actors/enemies/husk/husk_roamer.tscn",
	"res://src/actors/enemies/husk/watcher.tscn",
	"res://src/actors/enemies/husk/gravedigger.tscn",
]
const GAP := 70.0

var _out: String = "/tmp/feet"
var _frame: int = 0
var _actors: Array[Node2D] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	root.get_node(^"WorldState").set(&"room_id", &"tower_trial_4")
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	var scene := current_scene
	if scene == null or scene.get(&"map") == null:
		return
	_frame += 1
	var hero: Node2D = scene.get(&"hero")
	if _frame == 30:
		for layer: Node in root.find_children("*", "CanvasLayer", true, false):
			if (layer as CanvasLayer).layer > 0:
				(layer as CanvasLayer).visible = false
		var start := hero.global_position
		for index in LINEUP.size():
			var actor: Node2D = (load(LINEUP[index]) as PackedScene).instantiate()
			actor.set(&"aggro_range", 0.0)
			# Chefe parado, sem a entrada de cena.
			actor.set(&"entrance_animation", &"")
			actor.set(&"entrance_from", Vector2.ZERO)
			actor.global_position = start + Vector2(GAP * (index + 1) + (90.0 if index == 2 else 0.0), -8.0)
			hero.get_parent().add_child(actor)
			_actors.append(actor)
			print("pôs %s em %s" % [actor.name, actor.global_position])
		var probe := Node2D.new()
		scene.add_child(probe)
		probe.global_position = start + Vector2(GAP * 2.0 + 20.0, -40.0)
		var camera := scene.get(&"camera") as Camera2D
		camera.set(&"target", probe)
	if _frame == 90:
		# Congela cada um parado no quadro 0 do idle, em fila longe do herói.
		var floor_y := 0.0
		var start := hero.global_position + Vector2(240.0, 0.0)
		var offsets := [0.0, 80.0, 220.0]
		for index in _actors.size():
			var actor := _actors[index]
			actor.process_mode = Node.PROCESS_MODE_DISABLED
			actor.global_position = Vector2(start.x + offsets[index], floor_y)
			var visual := actor.get_node(^"Visual") as SheetVisual
			visual.show_frame(&"idle", 0, Vector2.RIGHT)
			visual.modulate = Color.WHITE
	if _frame == 160:
		root.get_texture().get_image().save_png("%s/lineup.png" % _out)
		for actor in _actors:
			if is_instance_valid(actor):
				print("%s chão=%s tela=%s" % [actor.name, actor.global_position, actor.get_global_transform_with_canvas().origin])
		quit(0)
