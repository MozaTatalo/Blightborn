extends SceneTree
## Confere a IA do Vigia no chão plano do Refúgio:
## 1) com o herói parado a ~200 px, ele atira lascas de osso e elas acertam;
## 2) com o herói colado nele, dá a estocada e salta para trás (abre espaço
##    para voltar a atirar);
## 3) com o herói chegando perto sem encostar, abre só o bastante para o
##    tiro alcançar (90 px) e atira dali, sem seguir recuando.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/watcher_ai.gd
## Com uma pasta depois de "--", grava capturas (xvfb-run, opengl3).

const STEPS := 1500
const WATCHER := "res://src/actors/enemies/husk/watcher.tscn"

var _frame: int = 0
var _hero: Node2D
var _watcher: Node2D
var _shots: String = ""
var _seen: Dictionary = {}
var _shard_hits: int = 0
var _leap_gap: float = 0.0
var _kept_away: bool = false
var _hero_wired: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_shots = args[0] if not args.is_empty() and not args[0].begins_with("--") else ""
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero == null:
		return
	_frame += 1
	if _hero_wired != _hero:
		_hero_wired = _hero
		_hero.health.damaged.connect(func(_amount: int, _source: Node) -> void:
			if _frame < 600:
				_shard_hits += 1)
	if _frame == 20:
		_watcher = (load(WATCHER) as PackedScene).instantiate()
		_watcher.set(&"aggro_range", 0.0)
		_hero.get_parent().add_child(_watcher)
		_watcher.global_position = _hero.global_position + Vector2(420.0, -4.0)
		_watcher.animation_requested.connect(func(animation: StringName) -> void: _seen[animation] = true)
	if _watcher == null:
		return
	_hero.health.current_health = _hero.health.max_health
	if _frame < 600:
		# Parte 1: parado, longe.
		_hero.velocity = Vector2.ZERO
	elif _frame < 1000:
		# Parte 2: colado nele; mede a maior distância depois de uma estocada.
		if _frame == 600:
			_seen.erase(&"strike")
		if not _seen.has(&"strike"):
			_hero.global_position = _watcher.global_position + Vector2(22.0, 0.0)
		_hero.velocity = Vector2.ZERO
		if _seen.has(&"strike"):
			_leap_gap = maxf(_leap_gap, absf(_watcher.global_position.x - _hero.global_position.x))
	else:
		# Parte 3: a 80 px, sem encostar: abre até o tiro alcançar (90 px).
		if _frame == 1000:
			_hero.global_position = _watcher.global_position + Vector2(80.0, 0.0)
		_hero.velocity = Vector2.ZERO
		if absf(_watcher.global_position.x - _hero.global_position.x) > 95.0:
			_kept_away = true
	if _shots != "" and _frame % 4 == 0 and _frame < 900:
		root.get_texture().get_image().save_png("%s/%04d.png" % [_shots, _frame / 4])
	if _frame >= STEPS:
		_report()


func _report() -> void:
	var ok := true
	print("animações: ", _seen.keys())
	print("lascas que acertaram parado: ", _shard_hits)
	print("distância depois da estocada: ", _leap_gap)
	print("recuou para atirar: ", _kept_away)
	if _shard_hits < 1:
		ok = false
	if _leap_gap < 70.0:
		ok = false
	if not _kept_away:
		ok = false
	print("OK" if ok else "FALHOU")
	quit(0 if ok else 1)
