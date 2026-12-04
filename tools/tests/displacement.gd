extends SceneTree
## Confere os deslocamentos de inimigo ([Displacement]) no Pátio de Treino:
## cada tipo num golpe solto (puxar, juntar, empurrar, quicar, erguer,
## segurar no ar, cravar, prender), o peso (o Colosso não sai do lugar) e o
## arrasto de verdade: a Sete Covas do Aurélio leva a Carcaça junto.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/displacement.gd

const HUSK := "res://src/actors/enemies/husk/husk.tscn"
const COLOSSUS := "res://src/actors/enemies/husk/husk_colossus.tscn"

var _hero: Node2D
var _frame: int = 0
var _step: int = 0
var _wait: int = 0
var _failed: bool = false
var _foe: Node2D
var _hitbox: Node
var _husk: Node2D
var _big: Node2D
var _kit: GDScript
var _mark: Vector2
var _top: float = 0.0
var _far: float = 0.0
var _held_seen: bool = false


func _initialize() -> void:
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FALHA ") + what)
	_failed = _failed or not ok


func _state(of: Node) -> String:
	return String(of.state_machine.get_current_state_name())


func _spawn(path: String, offset: float) -> Node2D:
	var body := (load(path) as PackedScene).instantiate() as Node2D
	_hero.get_parent().add_child(body)
	body.global_position = _hero.global_position + Vector2(offset, 0.0)
	return body


## Põe a Carcaça a [param offset] do herói, parada e de pé.
func _reset(offset: float) -> void:
	_husk.global_position = _hero.global_position + Vector2(offset, 0.0)
	_husk.velocity = Vector2.ZERO
	_husk.state_machine.transition_to(&"Idle")
	_mark = _husk.global_position
	_top = _mark.y
	_far = 0.0
	_held_seen = false


## Golpe solto com o deslocamento [param move], vindo de [param from_offset] do alvo.
func _hit(target: Node2D, move: Variant, from_offset: float = -30.0) -> void:
	_foe.global_position = target.global_position + Vector2(from_offset, 0.0)
	_hitbox.global_position = _foe.global_position
	_hitbox.damage = 1
	_hitbox.knockback = 100.0
	_hitbox.displace = move
	target.hurtbox.receive_hit(_hitbox)


func _kind(strike_maker: StringName, args: Array = []) -> Variant:
	var strike: Variant = _kit.call(&"front", 1, 0.0, 10.0)
	return _kit.callv(strike_maker, [strike] + args).displace


func _on_physics_frame() -> void:
	if _hero == null:
		_hero = get_first_node_in_group(&"hero") as Node2D
		if _hero == null:
			return
		_kit = load("res://src/actors/heroes/data/skill_kit.gd")
		_foe = Node2D.new()
		_hero.get_parent().add_child(_foe)
		_hitbox = (load("res://src/components/hitbox.gd") as GDScript).new()
		_foe.add_child(_hitbox)
		_hitbox.attacker = _foe
		_hero.feedback.muted = true
		_hero.hurtbox.set_invulnerable(&"test", true)
		_husk = _spawn(HUSK, 120.0)
		_big = _spawn(COLOSSUS, -260.0)
		_husk.health.max_health = 100000
		_husk.health.current_health = 100000
		_wait = 120
		return
	_frame += 1
	if _husk != null:
		_top = minf(_top, _husk.global_position.y)
		_far = maxf(_far, absf(_husk.global_position.x - _mark.x))
		_held_seen = _held_seen or _state(_husk) == "Held"
	_wait -= 1
	if _wait > 0:
		return
	match _step:
		0:
			_reset(120.0)
			_hit(_husk, _kind(&"pull"), -120.0)
			_check(_state(_husk) == "Held", "puxar: o corpo fica nas mãos do golpe (%s)" % _state(_husk))
			_wait = 30
		1:
			var gap := absf(_husk.global_position.x - _foe.global_position.x)
			_check(gap < 30.0, "puxar: veio para a frente de quem bateu (ficou a %.0f px)" % gap)
			_reset(120.0)
			_hit(_husk, _kind(&"gather"), -70.0)
			_wait = 20
		2:
			var gap := absf(_husk.global_position.x - _foe.global_position.x)
			# Chega, é solta e já volta a andar: por isso a folga.
			_check(_held_seen and gap < 14.0, "juntar: foi para o centro do acerto (ficou a %.0f px)" % gap)
			_reset(60.0)
			_hit(_husk, _kind(&"push"))
			_check(_state(_husk) == "Knockdown", "empurrar: derruba (%s)" % _state(_husk))
			_wait = 90
		3:
			_check(_husk.global_position.x - _mark.x > 120.0, "empurrar: voou longe (%.0f px)" % (_husk.global_position.x - _mark.x))
			_reset(60.0)
			_hit(_husk, _kind(&"lift"))
			_wait = 30
		4:
			_check(_mark.y - _top > 40.0, "erguer: subiu (%.0f px)" % (_mark.y - _top))
			_check(not _husk.is_on_floor(), "erguer: ainda está no ar para emendar")
			_hit(_husk, _kind(&"hang", [0.5]))
			_mark = _husk.global_position
			_wait = 24
		5:
			_check(_state(_husk) == "Held" and _husk.global_position.distance_to(_mark) < 1.0,
				"segurar no ar: parado onde estava (%s, andou %.1f px)" % [_state(_husk), _husk.global_position.distance_to(_mark)])
			_hit(_husk, _kind(&"slam"))
			_wait = 8
		6:
			_check(_husk.is_on_floor() and _state(_husk) == "Knockdown", "cravar: bateu no chão e ficou caído (%s)" % _state(_husk))
			_wait = 100
		7:
			_reset(60.0)
			_hit(_husk, _kind(&"pin", [0.6]))
			_wait = 30
		8:
			_check(_state(_husk) == "Held" and _far < 1.0, "prender: não saiu do lugar (%s, %.1f px)" % [_state(_husk), _far])
			_wait = 20
		9:
			_check(_state(_husk) != "Held", "prender: soltou depois do tempo (%s)" % _state(_husk))
			var before := _big.global_position
			_hit(_big, _kind(&"push"))
			_check(_state(_big) != "Knockdown" and _state(_big) != "Held", "peso: o Colosso não é empurrado (%s)" % _state(_big))
			_hit(_big, _kind(&"pull"), -100.0)
			_check(_state(_big) != "Held", "peso: o Colosso não é puxado (%s)" % _state(_big))
			_big.queue_free()
			_big = null
			_wait = 30
		10:
			# O arrasto de verdade: Sete Covas com a Carcaça na frente.
			_hero.set_facing(Vector2.RIGHT)
			_reset(34.0)
			_mark = _hero.global_position
			_hero.state_machine.transition_to(&"Skill", {"skill": _hero.skill_at(2)})
			_wait = 50
		11:
			var walked: float = _hero.global_position.x - _mark.x
			var ahead: float = _husk.global_position.x - _hero.global_position.x
			_check(_held_seen, "Sete Covas: a Carcaça foi arrastada")
			_check(walked > 35.0, "Sete Covas: o herói avançou (%.0f px)" % walked)
			_check(ahead > 10.0 and ahead < 50.0, "Sete Covas: a Carcaça veio junto, na frente da lâmina (a %.0f px)" % ahead)
			_wait = 200
		12:
			_check(_state(_husk) != "Held", "Sete Covas: no fim ela é solta (%s)" % _state(_husk))
			print("FALHOU" if _failed else "TUDO CERTO")
			quit(1 if _failed else 0)
	_step += 1
