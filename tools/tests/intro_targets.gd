extends SceneTree
## Confere a introdução sem servidor:
## 1) o alvo amarrado da Estrada apanha o combo (Z Z Z) e aquece a Brasa;
## 2) o herói nasce com 1 casa de assinatura; na introdução a vida para em 1 (ninguém morre aprendendo);
## 3) o guia está na sala e começa a falar quando o herói chega perto.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/intro_targets.gd

const PRESSES: Array[int] = [60, 80, 104]
const FRAMES := 260

var _frame: int = -1
var _hero: Node2D
var _dummy: Node2D
var _guide: Node2D
var _releases: Dictionary = {}
## Acertos do alvo logo depois do combo (o boneco zera a conta 1,6 s depois).
var _hits: int = 0


func _initialize() -> void:
	root.get_node(^"WorldState").set(&"room_id", &"intro_road")
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero") as Node2D
	if _hero == null:
		return
	if _dummy == null:
		for node: Node in current_scene.find_children("*", "Node2D", true, false):
			var script: Script = node.get_script()
			if script == null:
				continue
			if script.get_global_name() == &"TrainingDummy" and _dummy == null:
				_dummy = node
			elif script.get_global_name() == &"IntroGuide":
				_guide = node
	_frame += 1
	root.get_node("GameFeel").set("muted", true)
	if _frame == 40 and _dummy != null:
		_hero.global_position = _dummy.global_position + Vector2(-30.0, 0.0)
		_hero.call(&"set_facing", Vector2.RIGHT)
	if _frame in PRESSES:
		Input.action_press(&"attack")
		_releases[_frame + 2] = true
	if _releases.has(_frame):
		Input.action_release(&"attack")
	if _frame == 140 and _dummy != null:
		_hits = _dummy.get(&"_hits")
	if _frame == FRAMES:
		_finish()


func _finish() -> void:
	var ok := true
	var charge: float = _hero.get(&"signature").get(&"charge")
	var hits := _hits
	print("alvo: %d acertos, brasa %.2f" % [hits, charge])
	if _dummy == null or hits < 2 or charge <= 0.0:
		ok = false
		print("FALHOU: o alvo não apanhou ou não aqueceu a Brasa")
	# Sem nó na árvore, a assinatura tem 1 casa só (as outras 2 vêm da árvore).
	var slots: int = _hero.get(&"signature").call(&"max_charge")
	print("casas da assinatura: %d" % slots)
	if slots != 1:
		ok = false
		print("FALHOU: o herói devia nascer com 1 casa")
	var health: Node = _hero.get(&"health")
	health.call(&"take_damage", 99999)
	print("vida depois de 99999 de dano: %d" % health.get(&"current_health"))
	if health.get(&"current_health") != 1:
		ok = false
		print("FALHOU: a vida devia parar em 1 na introdução")
	if _guide == null:
		ok = false
		print("FALHOU: sem guia na Estrada")
	else:
		# Leva o herói até o guia e confere que ele fala.
		_hero.global_position = _guide.global_position + Vector2(60, 0)
		_guide.call(&"_process", 0.1)
		print("guia: fala %d de %d" % [_guide.get(&"_line"), (_guide.get(&"lines") as PackedStringArray).size()])
		if int(_guide.get(&"_line")) < 0:
			ok = false
			print("FALHOU: o guia não falou")
	print("OK" if ok else "FALHOU")
	quit(0 if ok else 1)
