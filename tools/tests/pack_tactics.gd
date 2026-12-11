extends SceneTree
## Confere a cabeça da praga em bando ([EnemyBrain], briga de perto):
## 1) três Carcaças do mesmo lado do herói parado: a de trás dá a volta (uma
##    de cada vez, nunca o bando todo) e o herói fica com bicho dos dois lados;
## 2) o herói usa a atadura: quem tem fúria garantida fica em fúria, quem
##    tem chance zero não;
## 3) herói caído: a Carcaça espera, não começa golpe.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/pack_tactics.gd

const HUSK := "res://src/actors/enemies/husk/husk.tscn"
const MENDED := &"mended_at"

var _frame: int = 0
var _hero: Node2D
var _floor_y: float = 0.0
var _pack: Array[Node2D] = []
var _surrounded: bool = false
var _most_posted: int = 0
var _eager_sure: bool = false
var _eager_never: bool = false
var _waited: bool = false
var _struck_downed: bool = false
var _down_frames: int = 0
var _around_frames: int = 0
var _down_total: int = 0


func _initialize() -> void:
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _spawn(offset: float, frenzy: float = -1.0) -> Node2D:
	var husk: Node2D = (load(HUSK) as PackedScene).instantiate()
	husk.set(&"aggro_range", 0.0)
	husk.set(&"spawn_time", 0.05)
	if frenzy >= 0.0:
		var temper: Resource = (husk.get(&"temper") as Resource).duplicate()
		temper.set(&"heal_frenzy", frenzy)
		temper.set(&"flanks", false)
		husk.set(&"temper", temper)
	_hero.get_parent().add_child(husk)
	husk.global_position = Vector2(_hero.global_position.x + offset, _floor_y - 4.0)
	_pack.append(husk)
	return husk


func _clear() -> void:
	for husk: Node2D in _pack:
		if is_instance_valid(husk):
			husk.queue_free()
	_pack.clear()


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero == null:
		return
	_frame += 1
	_hero.health.current_health = _hero.health.max_health
	if _frame == 20:
		_floor_y = _hero.global_position.y
		for node: Node in _hero.get_parent().get_children():
			if node.has_method(&"pick_move"):
				node.queue_free()
	if _frame == 30:
		for offset: float in [110.0, 150.0, 190.0]:
			_spawn(offset)
	if _frame > 30 and _frame < 700:
		# Parte 1: parado; conta quem está de cada lado.
		_hero.velocity = Vector2.ZERO
		var left := 0
		var right := 0
		for husk: Node2D in _pack:
			if husk.global_position.x < _hero.global_position.x - 15.0:
				left += 1
			elif husk.global_position.x > _hero.global_position.x + 15.0:
				right += 1
		var posted := 0
		for husk: Node2D in _pack:
			if (husk.call(&"mind").get(&"post") as float) != 0.0:
				posted += 1
		_most_posted = maxi(_most_posted, posted)
		if left >= 1 and right >= 1:
			_surrounded = true
			_around_frames += 1
	if _frame == 700:
		_clear()
		_spawn(180.0, 1.0)
		_spawn(-180.0, 0.0)
	if _frame == 760:
		_hero.set_meta(MENDED, _frame)
	if _frame > 760 and _frame < 900:
		if _pack[0].call(&"mind").call(&"eager"):
			_eager_sure = true
		if _pack[1].call(&"mind").call(&"eager"):
			_eager_never = true
	if _frame == 900:
		_clear()
		_spawn(170.0, 0.0)
		_pack[0].animation_requested.connect(func(animation: StringName) -> void:
			if animation.ends_with("windup") and _down_frames > 20:
				_struck_downed = true)
	if _frame >= 950 and _frame < 1100:
		var machine: Node = _hero.get(&"state_machine")
		if _frame == 950:
			machine.call(&"transition_to", &"Knockdown", {})
		var state: StringName = machine.call(&"get_current_state_name")
		if state == &"Knockdown" or state == &"GetUp":
			_down_frames += 1
			_down_total += 1
			if _pack[0].call(&"mind").call(&"waiting_downed"):
				_waited = true
		else:
			_down_frames = 0
	if _frame >= 1100:
		_report()


func _report() -> void:
	print("1) cercado pelos dois lados: ", _surrounded, " | fração do tempo cercado: ", float(_around_frames) / 670.0,
			" | máximo dando a volta juntas: ", _most_posted)
	print("2) fúria garantida: ", _eager_sure, " | fúria com chance zero: ", _eager_never)
	print("3) esperou o herói caído: ", _waited, " | começou golpe com ele caído: ", _struck_downed, " | quadros caído: ", _down_total)
	var ok := _surrounded and _most_posted >= 1 and _most_posted < 3 and _eager_sure and not _eager_never \
			and _waited and not _struck_downed
	print("OK" if ok else "FALHOU")
	quit(0 if ok else 1)
