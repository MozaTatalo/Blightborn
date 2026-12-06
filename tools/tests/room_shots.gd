extends SceneTree
## Retrato de uma sala inteira: abre a sala fora do servidor, passeia a
## câmera por ela de tela em tela e guarda as capturas numa pasta. Serve para
## conferir a construção (plataformas, peças, onde moram os inimigos).
##
## Uso: xvfb-run -a godot --rendering-driver opengl3 -s tools/tests/room_shots.gd -- --room=hanged_road --out=/tmp/sala
## --plague=N fixa a faixa da praga (vila do fundo).
## As capturas saem como x<coluna>_y<linha>.png; juntar com tools/tests/room_stitch.py.

const VIEW := Vector2(640.0, 360.0)
const SETTLE := 40

var _room: StringName = &"hanged_road"
var _out: String = "/tmp/sala"
var _spots: Array[Vector2] = []
var _names: Array[String] = []
var _index: int = -1
var _wait: int = 0
var _probe: Node2D
var _bounds: Rect2
## --plague=N: faixa da praga a mostrar (0 Contida, 1 Disputada, 2 Tomada).
var _plague: int = -1
## --scene=res://...: abre outra cena com mapa (ex.: o Refúgio, lobby.tscn).
var _scene: String = "res://src/world/rooms/room.tscn"


func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--room="):
			_room = StringName(argument.trim_prefix("--room="))
		elif argument.begins_with("--out="):
			_out = argument.trim_prefix("--out=")
		elif argument.begins_with("--scene="):
			_scene = argument.trim_prefix("--scene=")
		elif argument.begins_with("--plague="):
			_plague = int(argument.trim_prefix("--plague="))
	DirAccess.make_dir_recursive_absolute(_out)
	root.get_node(^"WorldState").set(&"room_id", _room)
	change_scene_to_file(_scene)
	process_frame.connect(_on_frame)


func _on_frame() -> void:
	var scene := current_scene
	if scene == null or scene.get(&"map") == null:
		return
	var map: Node2D = scene.get(&"map")
	if _plague >= 0:
		root.get_node(^"WorldState").set(&"plague_band", _plague)
	var camera: Camera2D = scene.get(&"camera")
	if _probe == null:
		_probe = Node2D.new()
		scene.add_child(_probe)
		camera.set(&"target", _probe)
		# O herói fica fora do retrato e ninguém o persegue.
		var hero: Node2D = scene.get(&"hero")
		hero.visible = false
		hero.remove_from_group(&"hero")
		var bounds: Rect2
		if map.has_method(&"camera_bounds"):
			bounds = map.call(&"camera_bounds")
		else:  # o Refúgio (ArenaMap): uma faixa só, do comprimento do mapa
			var length: float = map.get(&"layout").get(&"length")
			bounds = Rect2(map.global_position + Vector2(0.0, -VIEW.y + 60.0), Vector2(length, VIEW.y))
		var columns := maxi(ceili(bounds.size.x / VIEW.x), 1)
		var rows := maxi(ceili(bounds.size.y / VIEW.y), 1)
		for row: int in rows:
			for column: int in columns:
				var x := bounds.position.x + VIEW.x * 0.5 + (bounds.size.x - VIEW.x) * (column / maxf(columns - 1.0, 1.0))
				var y := bounds.end.y - VIEW.y * 0.5 - (bounds.size.y - VIEW.y) * (row / maxf(rows - 1.0, 1.0))
				_spots.append(Vector2(x, y))
				_names.append("x%02d_y%02d" % [column, row])
		_bounds = bounds
		# Só a sala: sem barras, selo nem letreiro.
		for layer: Node in root.find_children("*", "CanvasLayer", true, false):
			if (layer as CanvasLayer).layer > 0:
				(layer as CanvasLayer).visible = false
		print("sala %s: %s, %d capturas" % [_room, bounds.size, _spots.size()])
		_next()
		return
	# O pedido de apelido (Refúgio) aparece depois de conectar: some com ele.
	for node: Node in root.find_children("*", "", true, false):
		var script: Script = node.get_script()
		if script != null and script.resource_path.ends_with("nick_prompt.gd"):
			node.queue_free()
	_wait -= 1
	if _wait > 0:
		return
	camera.global_position = _spots[_index]
	if _wait == 0:
		return
	# O nome leva onde a câmera de fato parou (ela respeita as bordas da sala).
	# E só depois de ela parar de vez: a imagem é a do quadro anterior.
	var center := camera.get_screen_center_position()
	if not center.is_equal_approx(_last_center):
		_last_center = center
		_still = 0
		return
	_still += 1
	if _still < 4:
		return
	# O canto vem da transformação da tela, que é o que foi desenhado.
	var canvas := root.get_canvas_transform()
	var corner := -canvas.origin / canvas.get_scale()
	var left := roundi(corner.x - _bounds.position.x)
	var up := roundi(_bounds.end.y - corner.y - VIEW.y)
	root.get_texture().get_image().save_png("%s/%s_%d_%d.png" % [_out, _names[_index], left, up])
	_next()


var _last_center: Vector2 = Vector2.INF
var _still: int = 0


func _next() -> void:
	_index += 1
	if _index >= _spots.size():
		quit()
		return
	_probe.global_position = _spots[_index]
	_wait = SETTLE
	_still = 0
