extends SceneTree
## Capturas dos condenados do Cadafalso: abre a sala fora do servidor, pendura
## uma Carcaça em cada forca, mata uma na corda e solta outra (a Sentença), e
## guarda uma captura a cada 6 quadros.
##
## Uso: BLIGHTBORN_CALM=1 xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 -s tools/tests/hanged_shots.gd -- /tmp/pasta

const HUSK := "res://src/actors/enemies/husk/husk_roamer.tscn"

var _out: String = "/tmp/hanged"
var _frame: int = 0
var _husks: Array[Node2D] = []
var _probe: Node2D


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
	var map: Node2D = scene.get(&"map")
	var hero: Node2D = scene.get(&"hero")
	if _frame == 30:
		for layer: Node in root.find_children("*", "CanvasLayer", true, false):
			if (layer as CanvasLayer).layer > 0:
				(layer as CanvasLayer).visible = false
		_probe = Node2D.new()
		scene.add_child(_probe)
		_probe.global_position = map.to_global(Vector2(520.0, -90.0))
		(scene.get(&"camera") as Camera2D).set(&"target", _probe)
		hero.global_position = map.to_global(Vector2(430.0, 0.0))
		for spawn: RefCounted in map.get(&"layout").get(&"spawns"):
			if not spawn.get(&"hanged"):
				continue
			var husk: Node2D = (load(HUSK) as PackedScene).instantiate()
			husk.set(&"hanged", true)
			husk.set(&"aggro_range", 0.0)
			husk.position = map.to_global(spawn.get(&"at"))
			hero.get_parent().add_child(husk)
			_husks.append(husk)
	if _frame == 150 and _husks.size() > 2:
		_husks[2].call(&"cut_down")
	if _frame == 170 and _husks.size() > 1:
		(_husks[1].get(&"health") as Node).call(&"take_damage", 9999, null)
	if _frame >= 60 and _frame % 6 == 0:
		root.get_texture().get_image().save_png("%s/%04d.png" % [_out, _frame / 6])
	if _frame >= 330:
		quit(0)
