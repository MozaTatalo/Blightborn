extends SceneTree
## Confere a regra "apertou a habilidade e valeu, nada para":
## 1. golpe e aperto no mesmo quadro (o golpe é julgado antes): a habilidade
##    sai, a vida volta e nada interrompe;
## 2. o mesmo com golpe que derruba;
## 3. aperto alguns passos depois do golpe (atraso de rede) ainda vale;
## 4. aperto bem depois do golpe não vale: o tranco é de verdade.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/skill_rescue.gd

var _hero: Node
var _frame: int = 0
var _step: int = 0
var _wait: int = 0
var _failed: bool = false
var _foe: Node2D
var _hitbox: Node
var _health: int = 0


func _initialize() -> void:
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FALHA ") + what)
	_failed = _failed or not ok


func _state() -> String:
	return String(_hero.state_machine.get_current_state_name())


func _hit(knocks_down: bool) -> bool:
	_foe.global_position = (_hero as Node2D).global_position + Vector2(30, 0)
	_hitbox.damage = 3
	_hitbox.knockdown = knocks_down
	return _hero.hurtbox.receive_hit(_hitbox)


func _press(index: int, down: bool) -> void:
	var action: StringName = _hero.SKILL_ACTIONS[index]
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _on_physics_frame() -> void:
	if _hero == null:
		_hero = get_first_node_in_group(&"hero")
		if _hero == null:
			return
		_foe = Node2D.new()
		_hero.get_parent().add_child(_foe)
		_hitbox = (load("res://src/components/hitbox.gd") as GDScript).new()
		_foe.add_child(_hitbox)
		_hitbox.attacker = _foe
		_hero.feedback.muted = true
		return
	_frame += 1
	if _frame < 30:
		return
	_wait -= 1
	if _wait > 0:
		return
	match _step:
		0:
			_health = _hero.health.current_health
			_check(_hit(false) and _state() == "Hurt", "golpe valeu antes do aperto (%s)" % _state())
			_press(0, true)
			_wait = 3
		1:
			_press(0, false)
			_check(_state() == "Skill", "mesmo quadro: a habilidade saiu (%s)" % _state())
			_check(_hero.health.current_health == _health, "mesmo quadro: a vida voltou")
			_check(not _hit(false) and not _hit(true), "e nada mais acerta")
			_wait = 150
		2:
			_health = _hero.health.current_health
			_check(_hit(true) and _state() == "Knockdown", "golpe que derruba valeu antes do aperto (%s)" % _state())
			_press(1, true)
			_wait = 3
		3:
			_press(1, false)
			_check(_state() == "Skill", "derrubado no mesmo quadro: a habilidade saiu (%s)" % _state())
			_check(_hero.health.current_health == _health, "derrubado no mesmo quadro: a vida voltou")
			_wait = 240
		4:
			_health = _hero.health.current_health
			_check(_hit(false) and _state() == "Hurt", "golpe valeu (%s)" % _state())
			_wait = 7
		5:
			_press(2, true)
			_wait = 3
		6:
			_press(2, false)
			_check(_state() == "Skill", "aperto 6 passos depois (rede): a habilidade saiu (%s)" % _state())
			_check(_hero.health.current_health == _health, "aperto 6 passos depois: a vida voltou")
			_wait = 400
		7:
			_health = _hero.health.current_health
			_check(_hit(false) and _state() == "Hurt", "golpe valeu (%s)" % _state())
			_wait = 13
		8:
			_press(0, true)
			_wait = 2
		9:
			_press(0, false)
			_check(_state() == "Hurt", "aperto 12 passos depois: o tranco continua (%s)" % _state())
			_check(_hero.health.current_health == _health - 3, "aperto atrasado: o dano fica")
			print("FALHOU" if _failed else "TUDO CERTO")
			quit(1 if _failed else 0)
	_step += 1
