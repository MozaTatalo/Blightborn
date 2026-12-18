extends SceneTree
## Confere que a suprema (F) só sai com os pés no chão (pedido do Italo,
## 2026-12-09; desde o kit de combo de 2026-12-18 as peças A S D saem também
## no ar, ver combo_skills.gd): apertar no alto do pulo não solta nada (nem gasta recarga) e
## a casa avisa; apertar logo antes de pousar solta a habilidade no pouso.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/skill_ground_only.gd

var _hero: Node
var _frame: int = 0
var _phase: int = 0
var _start_y: float = 0.0
var _wait: int = 0
var _failed: bool = false


func _initialize() -> void:
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FALHA ") + what)
	_failed = _failed or not ok


func _state() -> String:
	return String(_hero.state_machine.get_current_state_name())


func _jump() -> void:
	_hero.input_buffer.press(&"jump")


func _finish() -> void:
	print("FALHOU" if _failed else "TUDO CERTO")
	quit(1 if _failed else 0)


func _on_physics_frame() -> void:
	if _hero == null:
		_hero = get_first_node_in_group(&"hero")
		if _hero != null:
			_hero.feedback.muted = true
		return
	_frame += 1
	if _frame > 900:
		_check(false, "tempo esgotado na fase %d" % _phase)
		_finish()
		return
	var hero := _hero as Node2D
	match _phase:
		0:
			if _frame >= 40 and _state() == "Idle":
				_start_y = hero.global_position.y
				_jump()
				_phase = 1
		1:
			# Subindo, bem longe do chão: aperta F.
			if _start_y - hero.global_position.y > 8.0:
				_hero.input_buffer.press(&"skill_4")
				_wait = 0
				_phase = 2
		2:
			if _state() == "Skill":
				_check(false, "no ar: a habilidade saiu")
				_finish()
				return
			_wait += 1
			if _wait == 2:
				_check(_hero.skill_denied_left(3) > 0.0, "no ar: a casa avisa que foi negada")
			# Espera o aperto vencer no buffer (0,2 s) e o pouso.
			if _wait >= 20 and _state() == "Idle":
				_check(_hero.skill_cooldown_left(3) <= 0.0, "no ar: não gastou a recarga")
				_jump()
				_phase = 3
		3:
			# Caindo, quase no chão: aperta de novo e tem de sair no pouso.
			if _hero.velocity.y > 0.0 and _start_y - hero.global_position.y < 6.0 and not _hero.grounded:
				_hero.input_buffer.press(&"skill_4")
				_wait = 20
				_phase = 4
		4:
			if _state() == "Skill":
				_check(_hero.grounded, "aperto antes do pouso: sai com os pés no chão")
				_finish()
				return
			_wait -= 1
			if _wait <= 0:
				_check(false, "aperto antes do pouso: não saiu no pouso (%s)" % _state())
				_finish()
