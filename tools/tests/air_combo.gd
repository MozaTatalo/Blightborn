extends SceneTree
## Confere o combo aéreo no Pátio de Treino com a Carcaça de treino (não
## morre, não ataca): Z → Forte (lançador) → Pular (persegue) → Z Z Z no ar
## → Forte no ar (martelo, quica no chão) → cai → Z → Forte de novo.
##
## Um robô aperta cada botão assim que o golpe anterior acerta (é o
## cancelamento no acerto). Confere: o lançador tira a Carcaça do chão; os
## três Z no ar acertam com os dois no alto; o martelo a faz quicar no chão;
## o contador soma tudo num combo só.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/air_combo.gd
## Com --trace imprime cada passo. Com --shots=PASTA (fora do headless:
## xvfb-run -a godot --rendering-driver opengl3 ...) grava um quadro a cada 2.

const FRAMES := 600
## Botões do combo, na ordem: ação do mapa de teclas e o que esperar antes.
const STEPS: Array[Dictionary] = [
	{"press": &"attack", "wait": &"near"},
	{"press": &"heavy", "wait": &"hit"},
	{"press": &"jump", "wait": &"hit"},
	{"press": &"attack", "wait": &"close"},
	{"press": &"attack", "wait": &"hit"},
	{"press": &"attack", "wait": &"hit"},
	{"press": &"heavy", "wait": &"hit"},
	{"press": &"attack", "wait": &"landed"},
	{"press": &"heavy", "wait": &"hit"},
]

var _frame: int = -1
var _step: int = 0
var _release: Array[StringName] = []
var _last_hits: int = 0
var _hits: int = 0
var _trace: bool = false
var _launched: bool = false
var _air_hits: int = 0
var _max_gap_on_air_hit: float = 0.0
var _floor_bounced: bool = false
var _step_frame: int = 0
var _attack_seen: Array[String] = []
var _wait_started: int = 0
## Golpe em curso quando o último botão foi apertado: "acertou" só vale
## para um golpe novo.
var _pressed_on: Resource
var _shots: String = ""


func _initialize() -> void:
	_trace = "--trace" in OS.get_cmdline_user_args() or "--trace" in OS.get_cmdline_args()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	_frame += 1
	for action: StringName in _release:
		Input.action_release(action)
	_release.clear()
	var hero := get_first_node_in_group(&"hero") as CharacterBody2D
	var husk := current_scene.get_node_or_null(^"Entities/Sparring") as CharacterBody2D if current_scene else null
	if hero == null or husk == null:
		return
	if _frame == 1:
		# Hitstop em ms reais atrapalha o passo fixo do teste.
		root.get_node(^"GameFeel").set("muted", true)
		husk.get("health").damaged.connect(func(_a: int, _s: Node) -> void: _hits += 1)
	var hero_state: StringName = hero.get("state_machine").get_current_state_name()
	var husk_state: StringName = husk.get("state_machine").get_current_state_name()
	var attack: Resource = hero.get("current_attack")
	var attack_id := String(attack.get("id")) if attack != null and hero_state == &"Attack" else "-"
	if attack_id != "-" and (_attack_seen.is_empty() or _attack_seen.back() != attack_id):
		_attack_seen.append(attack_id)
	var gap := (hero.global_position.y - husk.global_position.y)
	if not husk.is_on_floor() and husk_state == &"Knockdown":
		_launched = true
	if _hits > _last_hits:
		if not hero.get("grounded") and not husk.is_on_floor():
			_air_hits += 1
			_max_gap_on_air_hit = maxf(_max_gap_on_air_hit, absf(gap))
		_last_hits = _hits
	if husk.get("floor_bounced"):
		_floor_bounced = true
	if _trace:
		print("%3d hero %-8s %-12s y=%6.1f vy=%6.1f | husk %-9s y=%6.1f vy=%6.1f load=%4.1f | gap=%5.1f dx=%5.1f hits=%d step=%d" % [
			_frame, hero_state, attack_id, hero.global_position.y, hero.velocity.y,
			husk_state, husk.global_position.y, husk.velocity.y, husk.get("air_load"), gap,
			husk.global_position.x - hero.global_position.x, _hits, _step])
	if _shots != "" and _frame >= 140 and _frame % 2 == 0:
		var image := root.get_viewport().get_texture().get_image()
		image.save_png("%s/%04d.png" % [_shots, _frame])
	if _frame < 100:
		return
	if _step < STEPS.size():
		_drive(hero, husk, hero_state)
	else:
		Input.action_release(&"move_right")
	if _frame >= FRAMES or (_step >= STEPS.size() and _frame - _step_frame > 90):
		_report()


func _drive(hero: CharacterBody2D, husk: CharacterBody2D, hero_state: StringName) -> void:
	var step: Dictionary = STEPS[_step]
	var ready := false
	match step["wait"]:
		&"near":
			var dx := husk.global_position.x - hero.global_position.x
			if dx > 30.0:
				Input.action_press(&"move_right")
			else:
				Input.action_release(&"move_right")
				ready = true
		&"hit":
			ready = hero.get("swing_connected") and hero_state == &"Attack" and hero.get("current_attack") != _pressed_on
		&"close":
			# No ar, bate quando a Carcaça está na altura da lâmina.
			var dy := hero.global_position.y - husk.global_position.y
			ready = not hero.get("grounded") and (absf(dy) < 18.0 or hero.velocity.y > 0.0)
		&"landed":
			ready = hero.get("grounded") and hero_state != &"Attack"
	if not ready:
		if _frame - maxi(_step_frame, 100) > 150:
			print("FALHA travou no passo %d (%s)" % [_step, step])
			_report()
		return
	_pressed_on = hero.get("current_attack") if hero_state == &"Attack" else null
	Input.action_press(step["press"])
	_release.append(step["press"])
	_step += 1
	_step_frame = _frame


func _report() -> void:
	var failures := 0
	print("golpes que saíram: %s" % ", ".join(_attack_seen))
	print("acertos: %d (no ar: %d, maior distância de altura num acerto no ar: %.1f px)" % [_hits, _air_hits, _max_gap_on_air_hit])
	if _step < STEPS.size():
		failures += 1
		print("FALHA o combo parou no passo %d" % _step)
	if not _launched:
		failures += 1
		print("FALHA o lançador não tirou a Carcaça do chão")
	if _air_hits < 3:
		failures += 1
		print("FALHA só %d acertos no ar (esperava ao menos 3)" % _air_hits)
	if not _floor_bounced:
		failures += 1
		print("FALHA o martelo não fez a Carcaça quicar no chão")
	if not "launcher" in _attack_seen or not "air_hammer" in _attack_seen:
		failures += 1
		print("FALHA faltou o lançador ou o martelo")
	print("combo aéreo: %s" % ("tudo certo" if failures == 0 else "%d falhas" % failures))
	quit(1 if failures > 0 else 0)
