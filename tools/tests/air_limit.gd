extends SceneTree
## Confere o limite de golpes no ar (Enemy.air_limit): uma Carcaça lançada
## para o alto apanha golpes leves sem parar. Até o limite cada golpe a segura
## no ar; ao estourar ela despenca, os golpes seguintes não a erguem mais,
## levanta invulnerável e a conta zera.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/air_limit.gd

const FRAMES := 260

var _frame: int = -1
var _husk: CharacterBody2D
var _hitbox: Area2D
var _spent_at: int = -1
var _relaunched_after_spent: bool = false
var _invulnerable_getup: bool = false
var _reset_after_landing: bool = false
var _min_y_after_spent: float = INF
var _y_at_spent: float = 0.0


func _initialize() -> void:
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	_frame += 1
	var hero := get_first_node_in_group(&"hero") as Node2D
	if hero == null or _frame < 30:
		return
	if _husk == null:
		_husk = (load("res://src/actors/enemies/husk/husk.tscn") as PackedScene).instantiate()
		_husk.set("max_health", 9999)
		current_scene.add_child(_husk)
		_husk.global_position = hero.global_position + Vector2(120.0, -10.0)
		_husk.get_node("HealthComponent").set("max_health", 9999)
		_husk.get_node("HealthComponent").set("current_health", 9999)
		_hitbox = load("res://src/components/hitbox.gd").new()
		_hitbox.set("attacker", hero)
		hero.add_child(_hitbox)
		return
	var state: StringName = _husk.get("state_machine").get_current_state_name()
	# Lança uma vez e depois bate de leve a cada 3 passos, sem parar.
	if _frame == 40:
		_hit(true)
	elif _frame > 44 and _frame % 3 == 0:
		_hit(false)
	var spent: bool = _husk.get("air_spent")
	if spent and _spent_at < 0:
		_spent_at = _frame
		_y_at_spent = _husk.global_position.y
	if _spent_at >= 0 and spent:
		_min_y_after_spent = minf(_min_y_after_spent, _husk.global_position.y)
	if _spent_at >= 0 and state == &"Knockdown" and _husk.get("hurtbox").get("invulnerable"):
		_invulnerable_getup = true
	if _spent_at >= 0 and _husk.is_on_floor() and float(_husk.get("air_load")) == 0.0:
		_reset_after_landing = true
	if _frame >= FRAMES:
		_report()


func _hit(launch: bool) -> void:
	_hitbox.set("damage", 1)
	_hitbox.set("knockback", 20.0)
	_hitbox.set("heavy", false)
	_hitbox.set("knockdown", launch)
	_hitbox.set("launch", 420.0 if launch else 0.0)
	# Golpe leve que segura no ar: cada um lança um pouco (malabarismo).
	if not launch:
		_hitbox.set("knockdown", true)
		_hitbox.set("launch", 160.0)
	_hitbox.global_position = _husk.global_position
	_husk.get("hurtbox").call("receive_hit", _hitbox)


func _report() -> void:
	var failures := 0
	if _spent_at < 0:
		failures += 1
		print("FALHA o limite nunca estourou (conta %s)" % _husk.get("air_load"))
	else:
		print("estourou no quadro %d" % _spent_at)
	if _spent_at >= 0 and _min_y_after_spent < _y_at_spent - 2.0:
		failures += 1
		print("FALHA depois de estourar ainda foi erguido (%.1f -> %.1f)" % [_y_at_spent, _min_y_after_spent])
	if not _invulnerable_getup:
		failures += 1
		print("FALHA não levantou invulnerável")
	if not _reset_after_landing:
		failures += 1
		print("FALHA a conta não zerou ao cair")
	print("limite no ar: %s" % ("tudo certo" if failures == 0 else "%d falhas" % failures))
	quit(1 if failures > 0 else 0)
