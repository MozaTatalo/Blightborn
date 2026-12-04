extends SceneTree
## Confere que o herói é invulnerável durante qualquer habilidade (A S D F):
## para cada uma das 4, golpes comuns e golpes que derrubam não valem do
## primeiro ao último quadro, a vida não cai e ela não é interrompida; assim
## que acaba, ele volta a apanhar.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/skill_invulnerable.gd

var _hero: Node
var _frame: int = 0
var _index: int = 0
var _casting: bool = false
var _hits_tried: int = 0
var _health_before: int = 0
var _failed: bool = false
var _foe: Node2D
var _hitbox: Node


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
	if not _casting:
		if _state() != "Idle" or _hero.is_in_mercy():
			return
		if _index >= 4:
			print("FALHOU" if _failed else "TUDO CERTO")
			quit(1 if _failed else 0)
			return
		var skill: Variant = _hero.skill_at(_index)
		_hero.state_machine.transition_to(&"Skill", {"skill": skill})
		_check(_state() == "Skill", "habilidade %d (%s) começou" % [_index + 1, skill.title])
		_casting = true
		_hits_tried = 0
		_health_before = _hero.health.current_health
		return
	if _state() == "Skill":
		_hits_tried += 1
		if _hit(_hits_tried % 2 == 0):
			_check(false, "habilidade %d: apanhou no quadro %d" % [_index + 1, _hits_tried])
		return
	# A habilidade acabou.
	_check(_hits_tried > 5 and _state() != "Hurt" and _state() != "Knockdown",
			"habilidade %d: %d golpes, nenhum valeu nem interrompeu (%s)" % [_index + 1, _hits_tried, _state()])
	_check(_hero.health.current_health == _health_before, "habilidade %d: vida intacta" % (_index + 1))
	_check(_hit(false), "habilidade %d: depois que acaba, volta a apanhar" % (_index + 1))
	_casting = false
	_index += 1
