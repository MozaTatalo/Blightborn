extends SceneTree
## Confere a fase 2 do Carrasco (o Enforcar):
## 1. ao cair abaixo de metade da vida ele vira de fase (animação "rage",
##    sem apanhar nela) e o laço comum dá lugar ao Enforcar;
## 2. a corda pega o herói, arrasta até a frente e ele é erguido (estado
##    Hanged, desenho no alto), sem apanhar de mais nada e perdendo vida;
## 3. sozinho: 4 apertos de Z cortam a corda; ele cai de pé e o Carrasco
##    fica atordoado;
## 4. ninguém solta: o tranco derruba o herói com dano;
## 5. um companheiro bate na corda: 2 golpes soltam;
## 6. bater 80 no Carrasco o faz largar.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/executioner_noose.gd
## Com uma pasta depois de "--", grava capturas (xvfb-run, opengl3).

const AT := Vector2(520.0, 0.0)
const GAP := 210.0
## Cada rodada: o que fazer com o enforcado.
const ROUNDS: Array[StringName] = [&"cut", &"yank", &"ally", &"break"]

var _frame: int = 0
var _hero: Node2D
var _boss: Node2D
var _shots: String = ""
var _log: Array = []
var _checks: Array = []
var _round: int = -1
var _round_frame: int = 0
var _hanged_at: int = -1
var _health_hanged: int = 0
var _presses: int = 0
var _done_round: bool = false
var _free_state: StringName = &""
var _free_since: int = 0
var _boss_after: StringName = &""
var _health_drop: int = 0
var _lift_seen: float = 0.0
var _invulnerable_seen: bool = false
var _rope_seen: bool = false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_shots = args[0] if not args.is_empty() and not args[0].begins_with("--") else ""
	change_scene_to_file("res://src/world/rooms/room.tscn")
	physics_frame.connect(_on_physics_frame)


func _state(node: Node) -> StringName:
	return (node.get(&"state_machine") as Node).call(&"get_current_state_name")


func _on_physics_frame() -> void:
	_hero = get_first_node_in_group(&"hero")
	if _hero == null:
		return
	_frame += 1
	for node: Node in get_nodes_in_group(&"enemies"):
		if node != _boss and not node.is_queued_for_deletion():
			node.queue_free()
	if _frame == 120:
		_boss = load("res://src/actors/enemies/husk/executioner.tscn").instantiate()
		_boss.set(&"lurk_range", 0.0)
		_boss.position = AT
		_hero.get_parent().add_child(_boss)
		_boss.animation_requested.connect(func(animation: StringName) -> void: _log.append([_frame, animation]))
	if not is_instance_valid(_boss):
		return
	var health := _boss.get(&"health") as Node
	if _frame == 200:
		# Logo acima da metade; o próximo golpe vira a fase.
		health.set(&"current_health", int(health.get(&"max_health") * 0.52))
	if _frame == 230:
		health.call(&"take_damage", 20, _hero)
	if _frame == 250:
		_checks.append(["virou de fase abaixo da metade (rage)", _count(&"rage") == 1])
		_checks.append(["sem apanhar na virada", (_boss.get(&"hurtbox") as Node).get(&"invulnerable")])
	if _frame == 330:
		_next_round()
	if _round >= 0 and _round < ROUNDS.size() and not _paused:
		_play_round()
	if _shots != "" and _frame % 3 == 0 and _frame > 200 and _worth_shot():
		root.get_texture().get_image().save_png("%s/%04d.png" % [_shots, _frame / 3])
	if not _reported and (_frame >= 4800 or _round >= ROUNDS.size()):
		_report()


## Só os quadros que interessam: a virada, o laço, o enforcado e o depois.
func _worth_shot() -> bool:
	var anim: StringName = _boss.get(&"animation_now")
	return anim in [&"rage", &"spit_windup", &"spit_mid", &"hoist", &"hoist_hold", &"yank", &"stagger"] \
		or _state(_hero) in [&"Hanged", &"Hurt", &"Knockdown", &"Air"]


func _next_round() -> void:
	_round += 1
	_round_frame = 0
	_hanged_at = -1
	_presses = 0
	_done_round = false
	_free_state = &""
	_boss_after = &""
	if _round >= ROUNDS.size():
		return
	# Vida do herói cheia e o laço pronto.
	_hero.health.current_health = _hero.health.max_health
	var cooldowns := _boss.get(&"_cooldowns") as Dictionary
	for move: Resource in _boss.get(&"moves"):
		cooldowns[move.get(&"id")] = 0.0 if move.get(&"id") == &"noose" else 99.0


func _play_round() -> void:
	_round_frame += 1
	var kind := ROUNDS[_round]
	var hero_state := _state(_hero)
	var boss_health := _boss.get(&"health") as Node
	boss_health.set(&"current_health", maxi(int(boss_health.get(&"current_health")), int(boss_health.get(&"max_health") * 0.3)))
	if _hanged_at < 0:
		if hero_state == &"Hanged":
			_hanged_at = _round_frame
			_health_hanged = _hero.health.current_health
		elif hero_state in [&"Idle", &"Move"] and _boss.get(&"noose_victim") == null:
			# Parado a GAP px dele, esperando o laço.
			_hero.global_position = Vector2(_boss.global_position.x - GAP, _hero.global_position.y)
			_hero.velocity = Vector2.ZERO
		if _round_frame > 900:
			_checks.append(["%s: a corda pegou o herói" % kind, false])
			_next_round()
		return
	var since := _round_frame - _hanged_at
	if hero_state == &"Hanged":
		_lift_seen = maxf(_lift_seen, float(_hero.get(&"lift")))
		_invulnerable_seen = _invulnerable_seen or (_hero.get(&"hurtbox") as Node).get(&"invulnerable")
		_rope_seen = _rope_seen or _boss.has_node(^"NooseRope/RopeHurtbox")
		match kind:
			&"cut":
				if since > 25 and since % 20 == 0:
					_hero.call(&"take_requested_buttons")
					(_hero.get(&"input_buffer") as Node).call(&"press", &"attack")
					_presses += 1
			&"ally":
				if since == 40 or since == 70:
					_ally_hit()
			&"break":
				if since == 40:
					boss_health.call(&"take_damage", 90, _hero)
		return
	if _free_state == &"":
		_free_state = hero_state
		_free_since = since
		_health_drop = _health_hanged - _hero.health.current_health
		return
	if since < _free_since + 10:
		return
	_boss_after = _state(_boss)
	since = _free_since
	match kind:
		&"cut":
			_checks.append(["sozinho: 4 cortes no Z soltam (cortes=%d)" % _presses, _presses == 4])
			_checks.append(["sozinho: cai solto, de pé (estado %s)" % _free_state, _free_state == &"Air"])
			_checks.append(["corda cortada: Carrasco atordoado (%s)" % _boss_after, _boss_after == &"Stagger"])
			_checks.append(["pendurado perde vida (%d)" % _health_drop, _health_drop > 0])
		&"yank":
			_checks.append(["tranco depois de 3,5 s (%.1f s)" % (since / 60.0), since >= 205 and since <= 225])
			_checks.append(["tranco derruba (estado %s)" % _free_state, _free_state == &"Knockdown"])
			_checks.append(["tranco tira vida (%d)" % _health_drop, _health_drop >= 30])
		&"ally":
			_checks.append(["companheiro: 2 golpes na corda soltam (%d passos)" % since, since >= 70 and since < 80])
			_checks.append(["companheiro: cai solto (%s)" % _free_state, _free_state == &"Air"])
		&"break":
			_checks.append(["80 de dano no Carrasco: larga (%d passos)" % since, since >= 40 and since < 46])
			_checks.append(["largou: Carrasco atordoado (%s)" % _boss_after, _boss_after == &"Stagger"])
	_next_round_later()


func _next_round_later() -> void:
	_paused = true
	create_timer(4.0, true, true).timeout.connect(func() -> void:
		_paused = false
		_next_round())


var _paused: bool = false
var _reported: bool = false


## Um golpe de companheiro na corda: um Hitbox de outro herói encostando nela.
func _ally_hit() -> void:
	var rope := _boss.get_node_or_null(^"NooseRope/RopeHurtbox")
	if rope == null:
		return
	var hitbox: Node = load("res://src/components/hitbox.gd").new()
	var ally := Node2D.new()
	root.add_child(ally)
	ally.add_child(hitbox)
	hitbox.set(&"attacker", ally)
	rope.call(&"receive_hit", hitbox)
	ally.queue_free()


func _count(animation: StringName) -> int:
	return _log.filter(func(entry: Array) -> bool: return entry[1] == animation).size()


func _report() -> void:
	_reported = true
	_checks.append(["pendurado no alto (lift %.0f)" % _lift_seen, _lift_seen >= 20.0])
	_checks.append(["pendurado não apanha de mais nada", _invulnerable_seen])
	_checks.append(["a corda tem área que apanha", _rope_seen])
	_checks.append(["animações da corda (hoist/hold/yank)", _count(&"hoist") > 0 and _count(&"hoist_hold") > 0 and _count(&"yank") > 0])
	var ok := true
	for check: Array in _checks:
		print("%s %s" % ["ok   " if check[1] else "FALHA", check[0]])
		ok = ok and check[1]
	print("PASSOU" if ok else "FALHOU")
	quit(0 if ok else 1)
