extends SceneTree
## Confere o Modo Deus (ferramenta de teste do menu do Esc): ligado, o herói
## apanha (entra em dano ou derrubada), mas a vida não desce, e as quatro
## habilidades saem mesmo com a mana zerada sem gastar nada. Desligado, volta
## tudo ao normal.
##
## Uso: godot --headless --fixed-fps 60 -s tools/tests/god_mode.gd

var _hero: Node
var _frame: int = 0
var _failed: bool = false
var _foe: Node2D
var _hitbox: Node


func _initialize() -> void:
	change_scene_to_file("res://src/world/training/training.tscn")
	physics_frame.connect(_on_physics_frame)


func _check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FALHA ") + what)
	_failed = _failed or not ok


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
		_hero.feedback.muted = true
		return
	_frame += 1
	if _frame != 30:
		return
	var mana: Node = _hero.mana
	mana.infinite = false  # o Pátio de Treino já dá mana sem fim; aqui o teste é o Modo Deus.
	_hero.set_god_mode(true)
	var full: int = _hero.health.max_health
	_check(_hero.health.current_health == full, "ligar enche a vida")
	_check(_hit(full * 3, false), "golpe maior que a vida inteira acerta")
	_check(_hero.health.current_health == full and not _hero.health.is_dead, "vida intacta e vivo depois do golpe")
	_check(String(_hero.state_machine.get_current_state_name()) in ["Hurt", "Knockdown"],
		"ainda leva o tranco (%s)" % _hero.state_machine.get_current_state_name())
	mana.current = 0.0
	_check(mana.can_afford(100.0) and mana.try_spend(100.0) and mana.current == 0.0, "mana zerada paga qualquer habilidade sem gastar")
	_hero.set_god_mode(false)
	_hero.health.current_health = full
	_hero.hurtbox.set_invulnerable(&"mercy", false)
	_hit(10, false)
	# Menos que cheia, e não "cheia - 10": a defesa do nível da ficha desta
	# máquina tira um pouco do golpe.
	_check(_hero.health.current_health < full, "desligado: o golpe volta a tirar vida (%d/%d)" % [_hero.health.current_health, full])
	_check(not mana.can_afford(25.0), "desligado: sem mana não sai habilidade")
	print("FALHOU" if _failed else "TUDO CERTO")
	quit(1 if _failed else 0)
