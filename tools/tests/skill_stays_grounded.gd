extends SceneTree
## Confere que as habilidades não tiram o corpo do chão: com uma plataforma
## atravessável logo acima da cabeça, cada uma das 4 (A S D F) termina com os
## pés no mesmo chão onde começou. O salto da Pira da Vila (F) é só de
## desenho ([member Hero.lift]): ele tem que subir na tela e voltar a zero.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/skill_stays_grounded.gd

const PLATFORM_LAYER := 32

var _hero: Node
var _frame: int = 0
var _index: int = 0
var _casting: bool = false
var _start_y: float = 0.0
var _top_lift: float = 0.0
var _lowest_body: float = 0.0
var _failed: bool = false


func _initialize() -> void:
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FALHA ") + what)
	_failed = _failed or not ok


func _state() -> String:
	return String(_hero.state_machine.get_current_state_name())


## Plataforma de mão única a [param above] px acima dos pés do herói.
func _platform_over(above: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = PLATFORM_LAYER
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(400, 8)
	shape.shape = rect
	shape.one_way_collision = true
	body.add_child(shape)
	_hero.get_parent().add_child(body)
	body.global_position = (_hero as Node2D).global_position + Vector2(0, -above)


func _on_physics_frame() -> void:
	if _hero == null:
		_hero = get_first_node_in_group(&"hero")
		if _hero != null:
			_hero.feedback.muted = true
		return
	_frame += 1
	if _frame == 20:
		_platform_over(60.0)
	if _frame < 40:
		return
	var hero := _hero as Node2D
	if not _casting:
		if _state() != "Idle":
			return
		if _index >= 4:
			print("FALHOU" if _failed else "TUDO CERTO")
			quit(1 if _failed else 0)
			return
		var skill: Variant = _hero.skill_at(_index)
		_hero.state_machine.transition_to(&"Skill", {"skill": skill})
		_casting = true
		_start_y = hero.global_position.y
		_top_lift = 0.0
		_lowest_body = _start_y
		return
	if _state() == "Skill":
		_top_lift = maxf(_top_lift, _hero.lift)
		_lowest_body = minf(_lowest_body, hero.global_position.y)
		return
	# Acabou: espera assentar.
	_check(absf(hero.global_position.y - _start_y) < 1.0,
			"habilidade %d: termina no mesmo chão (%.1f -> %.1f)" % [_index + 1, _start_y, hero.global_position.y])
	_check(_start_y - _lowest_body < 2.0,
			"habilidade %d: o corpo não sobe (subiu %.1f px)" % [_index + 1, _start_y - _lowest_body])
	_check(_hero.lift == 0.0, "habilidade %d: desenho volta ao chão" % (_index + 1))
	if _index == 3:
		_check(_top_lift > 50.0, "habilidade 4: o salto aparece na tela (%.0f px)" % _top_lift)
	_casting = false
	_index += 1
