extends SceneTree
## Confere os golpes direcionais do combo no Pátio de Treino: dois toques
## numa seta de lado no meio do combo emendam o golpe para o lado (virando);
## Z segurando a seta para cima/baixo emenda o corte que sobe e o fecho para
## baixo (no chão e mergulhando do ar). No chão eles não abrem combo; no ar
## ↓+Z abre. A seta ↑ fora do combo pula.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/combo_directional.gd
## Com uma pasta depois de "--", grava um quadro da tela a cada 2 passos
## (rodar com xvfb-run e --rendering-driver opengl3, sem --fixed-fps).

const Z := &"attack"
const L := &"move_left"
const R := &"move_right"
const U := &"move_up"
const D := &"move_down"

## [quadro, ação] ou [quadro, ação, passos segurando]: sem duração é um
## toque curto (aperta e solta 2 passos depois).
const TAPS: Array = [
	# 1) Z, dois toques para trás, Z segue o combo; ↑+Z sobe e ↓+Z (já no ar) mergulha.
	[60, Z], [63, L], [68, L], [92, Z], [104, U, 16], [106, Z], [122, D, 18], [126, Z],
	# 2) Z Z Z e ↓+Z no chão; dois toques de lado depois dele não emendam.
	[260, Z], [275, Z], [305, Z], [318, D, 12], [320, Z], [360, R], [365, R],
	# 3) Z e para a frente; outro lado no mesmo combo não vale.
	[460, Z], [463, R], [468, R], [480, L], [485, L],
	# 4) No ar: pulo e ↓+Z abre direto o golpe para baixo do ar (lâmina embaixo).
	[600, &"jump"], [610, D, 14], [612, Z],
	# 5) A seta ↑ sozinha pula; no chão ↓+Z sem combo é só o primeiro golpe.
	[720, U, 4], [800, D, 10], [802, Z],
]
## Golpes na ordem em que devem sair: [id, lado para onde olha].
const EXPECTED: Array = [
	[&"slash_1", 1], [&"side_cut", -1], [&"slash_2", -1], [&"rising_cut", -1], [&"dive_strike", -1],
	[&"slash_1", -1], [&"slash_2", -1], [&"heavy", -1], [&"grave_stab", -1],
	[&"slash_1", -1], [&"side_cut", 1],
	[&"dive_strike", 1],
	[&"slash_1", 1],
]
const FRAMES := 860

var _frame: int = -1
var _hero: Node
var _seen: Array = []
var _releases: Dictionary = {}
var _left_ground_rising: bool = false
var _plunged_from_air: bool = false
var _jumped_on_up: bool = false
var _shots: String = ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_shots = args[0] if not args.is_empty() else ""
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	# O herói pode ser trocado quando a sala entra no ar: acompanha o atual.
	var current := get_first_node_in_group(&"hero")
	if current == null:
		return
	if current != _hero:
		_hero = current
		# Os golpes direcionais se desbloqueiam na árvore: o teste libera todos.
		_hero.set(&"moves_free", true)
		_hero.attack_started.connect(_on_attack)
	_frame += 1
	for action: StringName in _releases.get(_frame, []):
		_send(action, false)
	for tap: Array in TAPS:
		if tap[0] != _frame:
			continue
		var hold: int = tap[2] if tap.size() > 2 else 2
		# A seta ↑ também é tecla de pulo: aperta as duas ações, como o teclado.
		var actions: Array = [tap[1], &"jump"] if tap[1] == U else [tap[1]]
		for action: StringName in actions:
			_send(action, true)
		_releases[_frame + hold] = _releases.get(_frame + hold, []) + actions
	var attack: Resource = _hero.current_attack
	var attacking: bool = _hero.state_machine.get_current_state_name() == &"Attack"
	if attacking and attack != null and attack.id == &"rising_cut" and not _hero.grounded:
		_left_ground_rising = true
	if attacking and attack != null and attack.id in [&"grave_stab", &"dive_strike"] and not _hero.grounded:
		_plunged_from_air = true
	if _frame >= 720 and _frame < 780 and not _hero.grounded:
		_jumped_on_up = true
	if _shots != "" and _frame % 2 == 0:
		root.get_texture().get_image().save_png("%s/%04d.png" % [_shots, _frame / 2])
	if _frame >= FRAMES:
		_report()


func _send(action: StringName, pressed: bool) -> void:
	# Direto no estado da ação: evento na fila só vale no próximo quadro de
	# tela, e um toque de 2 passos se perderia quando a tela anda devagar.
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _on_attack(attack: Resource) -> void:
	_seen.append([attack.id, int(_hero.facing.x)])
	print("quadro %d: %s olhando %d" % [_frame, attack.id, int(_hero.facing.x)])


func _report() -> void:
	var failures := 0
	if _seen != EXPECTED:
		failures += 1
		print("FALHA golpes: %s\n  esperado: %s" % [_seen, EXPECTED])
	if not _left_ground_rising:
		failures += 1
		print("FALHA o corte que sobe não tirou os pés do chão")
	if not _plunged_from_air:
		failures += 1
		print("FALHA o fecho para baixo não mergulhou do ar")
	if not _jumped_on_up:
		failures += 1
		print("FALHA a seta para cima sozinha não pulou")
	if _hero.state_machine.get_current_state_name() != &"Idle":
		failures += 1
		print("FALHA terminou em %s" % _hero.state_machine.get_current_state_name())
	print("golpes direcionais: %s" % ("tudo certo" if failures == 0 else "%d falhas" % failures))
	quit(1 if failures > 0 else 0)
