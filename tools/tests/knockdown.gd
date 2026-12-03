extends SceneTree
## Confere o derrubado no Pátio de Treino:
## 1. golpe comum no chão só dá o tranco (Hurt);
## 2. golpe que derruba no chão: Knockdown -> GetUp -> de pé, sem apanhar no caminho;
## 3. qualquer golpe no ar derruba.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/knockdown.gd
##      (com uma pasta depois de `--` e tela, grava quadros da queda)

var _hero: Node
var _frame: int = 0
var _step: int = 0
var _wait: int = 0
var _seen: Array[String] = []
var _failed: bool = false
var _foe: Node2D
var _hitbox: Node
var _shots: String = ""
var _shot: int = 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_shots = args[0] if not args.is_empty() else ""
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FALHA ") + what)
	_failed = _failed or not ok


func _state() -> String:
	return String(_hero.state_machine.get_current_state_name())


## Um golpe de [param damage] vindo da direita do herói.
func _hit(damage: int, knocks_down: bool) -> bool:
	_foe.global_position = (_hero as Node2D).global_position + Vector2(30, 0)
	_hitbox.damage = damage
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
		# Sem pausa de impacto: ela usa o relógio real e bagunça a conta de quadros.
		_hero.feedback.muted = _shots == ""
		return
	_frame += 1
	if _frame < 30:
		return
	if _seen.is_empty() or _seen[-1] != _state():
		_seen.append(_state())
	if _shots != "" and _step >= 2 and _step <= 4 and _frame % 2 == 0:
		root.get_texture().get_image().save_png("%s/%03d.png" % [_shots, _shot])
		_shot += 1
	_wait -= 1
	if _wait > 0:
		return
	match _step:
		0:
			_seen.clear()
			_check(_hit(3, false), "golpe comum no chão vale")
			_check(_state() == "Hurt", "golpe comum no chão só dá o tranco (%s)" % _state())
			_wait = 90
		1:
			_seen.clear()
			_check(_hit(3, true), "golpe que derruba vale")
			_check(_state() == "Knockdown", "golpe que derruba no chão derruba (%s)" % _state())
			_check(_hero.facing.x > 0.0, "cai de frente para quem bateu")
			_wait = 20
		2:
			_check(not _hit(3, true) and not _hit(3, false), "caído não apanha")
			_check(_hero.is_down(), "segue derrubado depois dos golpes (%s)" % _state())
			_wait = 40
		3:
			_check(_state() == "GetUp", "depois de caído, levanta (%s)" % _state())
			_check(not _hit(3, false), "levantando não apanha")
			_wait = 60
		4:
			_check(",".join(_seen) == "Knockdown,GetUp,Idle", "ordem: Knockdown, GetUp, Idle (%s)" % str(_seen))
			_wait = 40
		5:
			Input.action_press(&"jump")
			_wait = 12
		6:
			Input.action_release(&"jump")
			_check(_state() == "Air", "pulou (%s)" % _state())
			_check(_hit(3, false), "golpe comum no ar vale")
			_check(_state() == "Knockdown", "golpe comum no ar derruba (%s)" % _state())
			_wait = 150
		7:
			_check(_state() == "Idle", "ficou de pé no fim (%s)" % _state())
			print("FALHOU" if _failed else "TUDO CERTO")
			quit(1 if _failed else 0)
	_step += 1
