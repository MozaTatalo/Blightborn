extends SceneTree
## Confere a cabeça dos inimigos ([EnemyBrain]) com o Vigia:
## 1) herói parado a 150 px (dentro do alcance): ele segura o lugar, não anda;
## 2) herói vindo devagar para cima dele: recua um pouco, cansa, planta o pé
##    e briga (não recua o tempo todo);
## 3) em cima de uma laje, com o herói colado e a beirada atrás: não cai nem
##    salta para fora;
## 4) herói no chão, fora de alcance: segura o alto enquanto tem paciência e
##    só depois desce atrás.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/enemy_brain.gd
## Com uma pasta depois de "--", grava capturas (xvfb-run, opengl3).

const WATCHER := "res://src/actors/enemies/husk/watcher.tscn"
const RETREAT := 2
const SLAB_WIDTH := 240.0
const SLAB_RISE := 110.0

var _frame: int = 0
var _hero: Node2D
var _watcher: Node2D
var _floor_y: float = 0.0
var _slab_x: float = 0.0
var _hold_from: float = 0.0
var _hold_drift: float = 0.0
var _chase_frames: int = 0
var _retreat_frames: int = 0
var _fought: bool = false
var _fell_cornered: bool = false
var _left_early: bool = false
var _left_late: bool = false
var _creep_x: float = 0.0
var _shots: String = ""
var _walked_in_place: bool = false
var _in_place_frames: int = 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_shots = args[0] if not args.is_empty() and not args[0].begins_with("--") else ""
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _spawn(at: Vector2) -> void:
	if is_instance_valid(_watcher):
		_watcher.queue_free()
	_watcher = (load(WATCHER) as PackedScene).instantiate()
	_watcher.set(&"aggro_range", 0.0)
	_watcher.set(&"spawn_time", 0.05)
	_hero.get_parent().add_child(_watcher)
	_watcher.global_position = at
	_watcher.animation_requested.connect(func(animation: StringName) -> void:
		if animation == &"strike" and _frame >= 260 and _frame < 860:
			_fought = true)


func _state() -> StringName:
	return _watcher.get(&"state_machine").call(&"get_current_state_name")


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero == null:
		return
	_frame += 1
	_hero.health.current_health = _hero.health.max_health
	if _frame == 20:
		_floor_y = _hero.global_position.y
		# Sala só para o teste: tira os moradores.
		for node: Node in _hero.get_parent().get_children():
			if node.has_method(&"pick_move"):
				node.queue_free()
		_spawn(_hero.global_position + Vector2(150.0, -4.0))
	if _watcher == null:
		return
	var gap := _watcher.global_position.x - _hero.global_position.x
	if _frame < 260:
		# Parte 1: parado, no alcance.
		_hero.velocity = Vector2.ZERO
		if _frame == 110:
			_hold_from = _watcher.global_position.x
		elif _frame > 110:
			_hold_drift = maxf(_hold_drift, absf(_watcher.global_position.x - _hold_from))
			# Parado segurando o lugar não pode estar com a animação de andar.
			# (Ao voltar de um tiro a pose de andar dura um instante: só conta
			# se passar de um terço de segundo.)
			if _frame > 130 and _state() == &"Chase" and _watcher.get(&"animation_now") == &"chase":
				_in_place_frames += 1
				if _in_place_frames > 20:
					_walked_in_place = true
			else:
				_in_place_frames = 0
	elif _frame < 860:
		# Parte 2: herói chega devagar (36 px/s), sem passar de 30 px.
		if _frame == 260:
			_creep_x = _hero.global_position.x
		if absf(gap) > 30.0:
			_creep_x += signf(gap) * 0.6
		_hero.global_position = Vector2(_creep_x, _floor_y)
		_hero.velocity = Vector2.ZERO
		if _state() == &"Chase":
			_chase_frames += 1
			if (_watcher.call(&"mind").get(&"stance") as int) == RETREAT:
				_retreat_frames += 1
	elif _frame < 1160:
		# Parte 3: os dois na laje, herói colado, beirada atrás do Vigia.
		if _frame == 860:
			_slab_x = _hero.global_position.x + 400.0
			var slab := StaticBody2D.new()
			var shape := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			box.size = Vector2(SLAB_WIDTH, 12.0)
			shape.shape = box
			slab.add_child(shape)
			_hero.get_parent().add_child(slab)
			slab.global_position = Vector2(_slab_x + SLAB_WIDTH * 0.5, _floor_y - SLAB_RISE + 6.0)
			_spawn(Vector2(_slab_x + SLAB_WIDTH - 40.0, _floor_y - SLAB_RISE - 4.0))
		_hero.global_position = Vector2(_slab_x + SLAB_WIDTH - 110.0, _floor_y - SLAB_RISE)
		_hero.velocity = Vector2.ZERO
		if _frame > 880 and _watcher.global_position.y > _floor_y - SLAB_RISE * 0.5:
			_fell_cornered = true
	else:
		# Parte 4: herói no chão, 330 px além da beirada (fora do tiro).
		if _frame == 1160:
			_spawn(Vector2(_slab_x + SLAB_WIDTH - 40.0, _floor_y - SLAB_RISE - 4.0))
		_hero.global_position = Vector2(_slab_x + SLAB_WIDTH + 330.0, _floor_y)
		_hero.velocity = Vector2.ZERO
		var down: bool = _watcher.global_position.y > _floor_y - SLAB_RISE * 0.5
		if down and _frame < 1160 + 180:
			_left_early = true
		if down:
			_left_late = true
	if _shots != "" and _frame % 4 == 0 and _frame >= 260:
		root.get_texture().get_image().save_png("%s/%04d.png" % [_shots, _frame / 4])
	if _frame >= 1160 + 900:
		_report()


func _report() -> void:
	# Dos 600 quadros da parte 2 (10 s), em quantos estava recuando.
	var share := float(_retreat_frames) / 600.0
	print("1) andou parado no alcance (px): ", _hold_drift, " | animação de andar sem sair do lugar: ", _walked_in_place)
	print("2) fração do tempo recuando: ", share, " | brigou: ", _fought)
	print("3) caiu da laje encurralado: ", _fell_cornered)
	print("4) largou o alto cedo: ", _left_early, " | desceu depois: ", _left_late)
	var ok := _hold_drift <= 8.0 and not _walked_in_place and share < 0.5 and _fought \
			and not _fell_cornered and not _left_early and _left_late
	print("OK" if ok else "FALHOU")
	quit(0 if ok else 1)
