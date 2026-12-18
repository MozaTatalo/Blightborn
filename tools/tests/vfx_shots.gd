extends SceneTree
## Fotografa uma habilidade (ou golpe) no Pátio de Treino, quadro a quadro,
## para comparar efeitos antes e depois.
##
## Uso (precisa de tela; no container: xvfb-run):
##   godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 \
##     -s tools/tests/vfx_shots.gd -- <ação> <pasta> [quadros=90] [a_cada=3] [perto] [bicho] [pontos] [espera] [ar]
## [perto] > 0: põe o herói essa distância (px) à esquerda do boneco antes.
## [bicho] = husk: tira o boneco e põe uma Carcaça de verdade nesse lugar
## (para ver efeitos presos a um inimigo que é arrastado).
## [pontos] > 0: finge um combo com esses pontos antes de soltar (a nota do
## combo muda a Sete Covas: 6 = C, 14 = B, 24 = A, 34 = S).
## [espera]: quadros até soltar a ação (padrão 40). Com [bicho] = husk use
## uns 130: a Carcaça leva 1,25 s saindo do chão e não apanha antes disso.
## [ar] = 1: pula antes e solta a ação no ar (a forma aérea da habilidade).
## Ex.: -- skill_2 /tmp/shots/meia_lua 90 3

var _frame: int = -1
var _hero: Node2D
var _action: StringName
var _near: float = 0.0
var _creature: String = ""
var _points: int = 0
var _start: int = 40
var _airborne: bool = false
var _folder: String
var _frames: int = 90
var _every: int = 3
var _shot: int = 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_action = StringName(args[0])
	_folder = args[1]
	if args.size() > 2:
		_frames = int(args[2])
	if args.size() > 3:
		_every = int(args[3])
	if args.size() > 4:
		_near = float(args[4])
	if args.size() > 5:
		_creature = args[5]
	if args.size() > 6:
		_points = int(args[6])
	if args.size() > 7:
		_start = int(args[7])
	if args.size() > 8:
		_airborne = int(args[8]) > 0
	DirAccess.make_dir_recursive_absolute(_folder)
	change_scene_to_file("res://src/world/training/training.tscn")
	process_frame.connect(_on_frame)


func _on_frame() -> void:
	if _hero == null:
		_hero = get_first_node_in_group(&"hero") as Node2D
		if _hero == null:
			return
	_frame += 1
	# Espera o herói assentar e então solta a ação.
	var START := _start
	if _frame == START - 10 and _near != 0.0:
		_place_near_dummy()
	if _airborne and (_frame == START - 14 or _frame == START - 6):
		_press(_frame == START - 14, &"jump")
	if _action == &"impacts":
		if _frame == START or _frame == START + 45:
			_impacts()
	elif _frame == START:
		if _points > 0:
			var meter: Object = _hero.get(&"combo_meter")
			meter.set(&"hits", _points)
			meter.set(&"since", 0.0)
		_press(true)
	elif _frame == START + 2:
		_press(false)
	if _frame >= START and (_frame - START) % _every == 0:
		var image := root.get_texture().get_image()
		image.save_png("%s/%03d.png" % [_folder, _shot])
		_shot += 1
	if _frame >= START + _frames:
		quit()


## [_near] px à esquerda do boneco de treino (5º argumento), para ver o
## golpe acertando.
func _place_near_dummy() -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node.get_script() != null and (node.get_script() as Script).get_global_name() == &"TrainingDummy":
			var spot := (node as Node2D).global_position
			_hero.global_position = Vector2(spot.x - _near, _hero.global_position.y)
			if _creature == "husk":
				var husk := (load("res://src/actors/enemies/husk/husk.tscn") as PackedScene).instantiate() as Node2D
				node.get_parent().add_child(husk)
				husk.global_position = spot
				node.queue_free()
			return
		stack.append_array(node.get_children())


func _press(down: bool, action: StringName = &"") -> void:
	var event := InputEventAction.new()
	event.action = action if action != &"" else _action
	event.pressed = down
	Input.parse_input_event(event)


func _impacts() -> void:
	var vfx: Node = root.get_node(^"Vfx")
	var at := _hero.global_position + Vector2(60.0, -20.0)
	vfx.call(&"sparks", at, Vector2.RIGHT, 8)
	vfx.call(&"blood", at + Vector2(50.0, 0.0), Vector2.RIGHT, 12, Color(0.42, 0.04, 0.05))
	vfx.call(&"blood", at + Vector2(100.0, 0.0), Vector2.RIGHT, 12, Color(0.20, 0.24, 0.08))
	vfx.call(&"sheet", &"shard_shatter", at + Vector2(150.0, 0.0), 1.0)
	var flight: Node2D = vfx.call(&"sheet", &"shard_flight", at + Vector2(200.0, 0.0), 1.0)
	if flight != null:
		flight.set(&"loop", true)
		get_root().get_tree().create_timer(0.7).timeout.connect(flight.queue_free)
