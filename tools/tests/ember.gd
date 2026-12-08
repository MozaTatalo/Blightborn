extends SceneTree
## Confere a Brasa do Aurélio (assinatura: Z segurado) no Pátio de Treino:
## 1) Z Z Z no boneco aquece a Brasa (golpe comum e fecho);
## 2) as brasas enchem uma de cada vez; cheia, segurar Z queima: Atiçar 1, 2 e 3,
##    e o dano sobe 10% por brasa queimada;
## 3) com as 3 queimadas, o F sai como Pira da Vila despertada e consome o bônus;
## 4) sem brasa, segurar Z não solta nada.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/ember.gd

const Z := &"attack"
const F := &"skill_4"
## [quadro, ação, passos segurando]
const PRESSES: Array = [
	[60, Z, 2], [80, Z, 2], [104, Z, 2], [128, Z, 2], [150, Z, 2],
	[300, Z, 40], [420, Z, 40], [540, Z, 40],
	[700, F, 2],
	[1000, Z, 40],
]
const FRAMES := 1100

var _frame: int = -1
var _hero: Node
var _dummy: Node2D
var _releases: Dictionary = {}
var _skills: Array = []
var _heat_after_combo: float = -1.0
var _overfilled: bool = false
var _mult_after_three: float = 0.0
var _burned_after_f: int = -1


func _initialize() -> void:
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	var current := get_first_node_in_group(&"hero")
	if current == null:
		return
	if current != _hero:
		_hero = current
		if _hero != null and not _hero.get(&"moves_free"):
			# As 3 casas da Brasa vêm da árvore: o teste libera todas.
			_hero.set(&"moves_free", true)
		_hero.signature_started.connect(func(skill: Object) -> void: _skills.append(skill.get("id")))
		_hero.skill_started.connect(func(skill: Object) -> void: _skills.append(skill.get("id")))
	if _dummy == null:
		for node: Node in current_scene.find_children("*", "Node2D", true, false):
			if node.get_script() != null and node.get_script().get_global_name() == &"TrainingDummy":
				_dummy = node
	_frame += 1
	# A pausa do acerto conta em milissegundos de verdade: sem tela, com
	# --fixed-fps, ela duraria dezenas de passos. Desliga.
	root.get_node("GameFeel").set("muted", true)
	if _frame == 50 and _dummy != null:
		_hero.global_position = _dummy.global_position + Vector2(-30.0, 0.0)
		_hero.set_facing(Vector2.RIGHT)
	if _frame == 250:
		_heat_after_combo = _hero.signature.charge
	# Uma casa de cada vez: enche a casa da vez antes de cada Z segurado e
	# confere que a próxima não começa a encher antes da queima.
	if _frame in [290, 410, 530]:
		_hero.signature.set_charge(1.0)
		_hero.signature.heat(true)
		if _hero.signature.charge > 1.0:
			_overfilled = true
		_hero.mana.current = _hero.mana.max_mana
	if _frame == 690:
		_mult_after_three = _hero.signature.damage_mult()
		_hero.mana.current = _hero.mana.max_mana
	if _frame == 990:
		_burned_after_f = _hero.signature.burned
		_hero.signature.set_charge(0.0)
	for action: StringName in _releases.get(_frame, []):
		Input.action_release(action)
	for press: Array in PRESSES:
		if press[0] == _frame:
			Input.action_press(press[1])
			_releases[_frame + int(press[2])] = _releases.get(_frame + int(press[2]), []) + [press[1]]
	if _frame >= FRAMES:
		_report()


func _report() -> void:
	var failures := 0
	print("brasa depois do Z Z Z: %.2f | golpes: %s" % [_heat_after_combo, _skills])
	if _overfilled:
		failures += 1
		print("FALHA a casa seguinte encheu antes da queima")
	if _heat_after_combo < 0.5:
		failures += 1
		print("FALHA o combo no boneco aqueceu pouco (%.2f)" % _heat_after_combo)
	var expected := [&"stoke_1", &"stoke_2", &"stoke_3", &"village_pyre_awakened"]
	if _skills != expected:
		failures += 1
		print("FALHA saiu %s, esperado %s" % [_skills, expected])
	if not is_equal_approx(_mult_after_three, 1.3):
		failures += 1
		print("FALHA bônus com 3 queimadas = %.2f" % _mult_after_three)
	if _burned_after_f != 0:
		failures += 1
		print("FALHA o F despertado não consumiu o bônus (%d)" % _burned_after_f)
	print("brasa: %s" % ("tudo certo" if failures == 0 else "%d falhas" % failures))
	quit(1 if failures > 0 else 0)
