class_name RemoteEnemies
extends Node
## Os inimigos da sala, que vivem no servidor.
##
## Aqui eles são bonecos ([method Enemy.make_puppet]): o servidor diz onde
## estão, que animação tocam, quanta vida têm e quanto falta para o golpe.
## São desenhados um pouco no passado, entre dois retratos, junto com os
## outros jogadores. Quem instancia é o [RoomPopulation] da cena.
##
## O som de cada inimigo sai da troca de animação: o aviso rosna, o golpe
## zune, a morte geme. Assim não há pacote só para som.

const KEPT_SNAPSHOTS := 40

## número do morador -> { enemy: Enemy, animation: int, serial: int }
var _puppets: Dictionary[int, Dictionary] = {}
## Retratos recebidos, o mais antigo primeiro: { tick, enemies }.
var _snapshots: Array[Dictionary] = []
var _population: RoomPopulation
var _room_id: StringName = &""


## O servidor confirmou a entrada do herói na sala [param room_id].
## [param boss_left]: segundos até o chefe dela se erguer (0 = de pé).
func attach(hero: Hero, room_id: StringName, boss_left: float) -> void:
	clear()
	_room_id = room_id
	_population = hero.get_tree().get_first_node_in_group(RoomPopulation.GROUP) as RoomPopulation
	if _population != null:
		_population.go_online(boss_left)


func clear() -> void:
	for puppet: Dictionary in _puppets.values():
		if is_instance_valid(puppet["enemy"]):
			(puppet["enemy"] as Node).queue_free()
	_puppets.clear()
	_snapshots.clear()
	_population = null


func count() -> int:
	return _puppets.size()


## O inimigo vivo mais perto de [param at], ou [code]null[/code].
func nearest(at: Vector2) -> Enemy:
	var best: Enemy = null
	for id: int in _puppets:
		var enemy := _enemy_of(id)
		if enemy == null or enemy.health.current_health <= 0:
			continue
		if best == null or at.distance_squared_to(enemy.global_position) < at.distance_squared_to(best.global_position):
			best = enemy
	return best


## O mais forte da sala (o chefe, para os robôs de teste).
func strongest() -> Enemy:
	var best: Enemy = null
	for id: int in _puppets:
		var enemy := _enemy_of(id)
		if enemy == null or enemy.health.current_health <= 0:
			continue
		if best == null or enemy.health.max_health > best.health.max_health:
			best = enemy
	return best


## Guarda um retrato. [param enemies]: número ->
## { pos, animation, serial, flags, health, windup, aim }.
func push(tick: int, enemies: Dictionary) -> void:
	_snapshots.append({"tick": tick, "enemies": enemies})
	if _snapshots.size() > KEPT_SNAPSHOTS:
		_snapshots.pop_front()


## Desenha todo mundo como estava no passo [param render_tick] do servidor.
func render(render_tick: float) -> void:
	if _snapshots.is_empty() or not is_instance_valid(_population):
		return
	var older: Dictionary = _snapshots[0]
	var newer: Dictionary = _snapshots[_snapshots.size() - 1]
	for index: int in range(_snapshots.size() - 1, -1, -1):
		if float(_snapshots[index]["tick"]) <= render_tick:
			older = _snapshots[index]
			newer = _snapshots[mini(index + 1, _snapshots.size() - 1)]
			break
	var span := float(newer["tick"]) - float(older["tick"])
	var weight := 0.0 if span <= 0.0 else clampf((render_tick - float(older["tick"])) / span, 0.0, 1.0)
	var present: Dictionary = older["enemies"]
	# Quem sumiu do retrato já acabou de morrer no servidor.
	for id: int in _puppets.keys():
		if not present.has(id):
			_remove(id)
	for id: int in present:
		if not _puppets.has(id):
			var created := _population.spawn_puppet(id)
			if created == null:
				continue
			_puppets[id] = {"enemy": created, "animation": -1, "serial": -1}
		var puppet: Dictionary = _puppets[id]
		var enemy: Enemy = puppet["enemy"]
		if not is_instance_valid(enemy) or not enemy.is_node_ready():
			continue
		var from: Dictionary = present[id]
		var to: Dictionary = newer["enemies"].get(id, from)
		enemy.global_position = (from["pos"] as Vector2).lerp(to["pos"], weight)
		enemy.set_facing(Vector2.RIGHT if int(from["flags"]) & 1 else Vector2.LEFT)
		enemy.alerted = int(from["flags"]) & 2 != 0
		enemy.health.current_health = int(from["health"])
		enemy.spit_aim = from.get("aim", Vector2.ZERO)
		# O aviso do golpe volta a zero quando o golpe sai: não interpola a queda.
		enemy.windup_progress = lerpf(from["windup"], to["windup"], weight) if float(to["windup"]) >= float(from["windup"]) else float(from["windup"])
		if int(from["animation"]) != int(puppet["animation"]) or int(from["serial"]) != int(puppet["serial"]):
			var first := int(puppet["serial"]) < 0
			var previous: StringName = NetProtocol.ENEMY_ANIMATIONS[clampi(int(puppet["animation"]), 0, NetProtocol.ENEMY_ANIMATIONS.size() - 1)]
			puppet["animation"] = from["animation"]
			puppet["serial"] = from["serial"]
			_play(enemy, NetProtocol.ENEMY_ANIMATIONS[clampi(int(from["animation"]), 0, NetProtocol.ENEMY_ANIMATIONS.size() - 1)], first, previous)


## Um inimigo apanhou (o servidor avisou): faíscas, sangue e o número.
func show_hit(id: int, amount: int, flags: int) -> void:
	var enemy := _enemy_of(id)
	if enemy == null:
		return
	if flags & (NetProtocol.HIT_BLEED | NetProtocol.HIT_BURN):
		var kind := &"burn" if flags & NetProtocol.HIT_BURN else &"bleed"
		if kind == &"burn":
			# Cada pulso de queimadura mantém o corpo em chamas até o próximo.
			BurningFx.kindle(enemy, Affliction.TICK + 0.25)
		enemy.show_hit(amount, Vector2.ZERO, false, Affliction.KINDS[kind]["color"])
		return
	if flags & NetProtocol.HIT_IGNITE:
		# Acende já no acerto; cada pulso que chega mantém aceso até o próximo
		# (serve para a queimadura longa e para a chamuscada curta).
		BurningFx.kindle(enemy, Affliction.TICK + 0.5)
	var direction := Vector2.RIGHT if flags & NetProtocol.HIT_RIGHT else Vector2.LEFT
	enemy.show_hit(amount, direction, flags & NetProtocol.HIT_HEAVY != 0, Color(0, 0, 0, 0),
		(flags >> NetProtocol.HIT_CRIT_SHIFT) & 3)
	(enemy.get_node(^"Visual") as SheetVisual).flash()


## Um inimigo caiu: a recompensa e o registro são do [RoomPopulation].
func show_death(id: int) -> void:
	var enemy := _enemy_of(id)
	if enemy != null:
		Vfx.stain(enemy.global_position, randf_range(6.0, 9.0), enemy.blood_color)
	if is_instance_valid(_population):
		_population.puppet_died(id)


func _play(enemy: Enemy, animation: StringName, first: bool, previous: StringName = &"") -> void:
	enemy.play_animation(animation)
	enemy.hurtbox.set_invulnerable(&"puppet", animation == &"spawn" or animation == &"dead" or animation == &"lurk"
		or animation == &"entrance" or animation == &"drag")
	# Quem já estava na sala quando o herói chegou não anuncia nada.
	if first and animation != &"spawn":
		return
	# O cuspe: a gota aqui é só desenho; o dano vem do servidor.
	if enemy.echo_cast(animation, previous):
		pass
	elif animation == AcidSpit.ANIMATION:
		if enemy.shoots_shards():
			BoneShard.spawn(enemy, enemy.spit_aim, 0, 0.0, true)
		else:
			AcidSpit.spawn(enemy, enemy.spit_aim, 0, 0.0, true)
	EnemySounds.play(enemy, animation)
	if animation == &"spawn":
		Vfx.dust(enemy.global_position, 8)


func _remove(id: int) -> void:
	var enemy: Node = _puppets[id]["enemy"]
	if is_instance_valid(enemy):
		enemy.queue_free()
	_puppets.erase(id)


func _enemy_of(id: int) -> Enemy:
	if not _puppets.has(id):
		return null
	var enemy: Enemy = _puppets[id]["enemy"]
	return enemy if is_instance_valid(enemy) and enemy.is_node_ready() else null
