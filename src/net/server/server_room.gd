class_name ServerRoom
extends SubViewport
## Uma sala viva no servidor: o chão e as paredes (só a colisão importa),
## os heróis oficiais de quem está nela e os inimigos de verdade.
##
## Cada sala tem o próprio mundo de física ([member Viewport.world_2d]):
## salas diferentes nunca se esbarram. Nada aqui é desenhado.
##
## Quem mora na sala vem do [RoomLayout]. Inimigo comum que cai volta
## depois de [constant COMMON_RESPAWN]; o chefe, depois de
## [constant BOSS_RESPAWN]. As quedas ficam guardadas no [NetServer], então
## sair e entrar de novo não traz ninguém de volta antes da hora.

## Algo aconteceu que todos na sala precisam saber (pacote pronto).
signal event(packet: PackedByteArray)
## Um morador caiu: quem está na sala ganha a experiência e as cinzas.
signal enemy_fell(xp: int, ashes: float, is_boss: bool, by: int, faction: StringName)
## Um morador caiu pela mão de outra facção, sem herói no meio.
signal feud_kill(victim_faction: StringName)
## Um herói morreu nesta sala.
signal hero_fell
## Um morador caiu, seja quem for que o derrubou (as missões contam por aqui).
signal spawn_fell(index: int)

const HERO_SCENE := preload("res://src/actors/heroes/hero.tscn")
## Onde aparece quem chega do mundo ao Refúgio, medido da ponta direita para dentro (px).
const ARRIVE_INSET := 30.0
const COMMON_RESPAWN := 120.0
const BOSS_RESPAWN := 300.0
## Bando inteiro caído: volta todo junto este tempo (s) depois do último cair.
## Variável de ambiente que deixa as salas sem ninguém (testes de
## movimento, como tools/tests/ladder_climb.gd).
const CALM := "BLIGHTBORN_CALM"
const PACK_RESPAWN := 50.0
## Até que distância (px) de uma passagem a saída ainda conta como por ela.
const EXIT_SLACK := 72.0
## Na Invasão os Saqueadores voltam neste múltiplo do tempo comum.
const INVASION_RESPAWN := 0.35
## Diferença de altura (px) em que os moradores de uma missão notam o grupo.
const MISSION_AGGRO_HEIGHT := 200.0
const ASHES_PER_KILL := 1.0
const ASHES_PER_BOSS := 30.0

var room_id: StringName
## Nome com que o [NetServer] guarda esta sala (o da planta, ou o da missão).
var key: StringName
## Sala de missão: só do grupo, passagens fechadas, e quem cai não volta.
var mission: bool = false
## A missão de que esta sala faz parte (vazio = sala do mundo).
var quest: ServerMission
## Final de defesa: o que o grupo guarda (vazio = não há) e há quanto tempo
## (s) a defesa corre (negativo = ainda não começou).
var ward: MissionWard
var defence_clock: float = -1.0
var players: Dictionary[int, ServerPlayer] = {}
## Planta da sala (vazio no Refúgio).
var layout: RoomLayout
## Moradores de pé (ou tombando): número do morador na planta -> inimigo.
var enemies: Dictionary[int, Enemy] = {}
## número do morador -> [animação, contador]: o que os bonecos devem tocar.
var enemy_animation: Dictionary[int, Vector2i] = {}
## Quedas desta sala (do [NetServer]): número do morador -> hora (s) em que caiu.
var fallen: Dictionary = {}
## O estado da região (do [NetServer]): a praga muda em quanto tempo os moradores voltam.
var region: ServerRegion

var _map: Node2D
var _refuge: ArenaMap
var _entities: Node2D
var _check_left: float = 0.0


## Teste: tira da sala todos os moradores de pé, sem prêmio e sem mexer na
## praga (contam como caídos agora e voltam no tempo de sempre). Em missão
## eles morrem de verdade, para a grade abrir e a raid andar.
func debug_clear() -> void:
	for index: int in enemies.keys():
		var enemy: Enemy = enemies[index]
		if not is_instance_valid(enemy) or enemy.health.is_dead:
			continue
		if mission:
			enemy.health.take_damage(enemy.health.current_health + 99999, null)
			continue
		if not layout.spawns[index].global_boss:
			fallen[index] = now()
		enemies.erase(index)
		enemy_animation.erase(index)
		enemy.queue_free()


## Teste: põe de pé agora todos os moradores da sala que estão caídos.
func debug_summon() -> void:
	if layout == null:
		return
	fallen.clear()
	_populate()


func _init(id: StringName, room_fallen: Dictionary = {}) -> void:
	room_id = id
	key = id
	fallen = room_fallen
	name = "Room_%s" % id
	world_2d = World2D.new()
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	size = Vector2i(2, 2)
	disable_3d = true


func _ready() -> void:
	if room_id == WorldAtlas.REFUGE:
		_refuge = ArenaMap.new()
		_refuge.layout_id = room_id
		_refuge.layout_seed = 2203
		_map = _refuge
		add_child(_map)
		_map.remove_from_group(&"arena_map")
	else:
		var map := RoomMap.new()
		map.room_id = room_id
		map.collision_only = true
		map.sealed = mission
		_map = map
		add_child(_map)
		layout = map.layout
	_entities = Node2D.new()
	add_child(_entities)
	if layout != null and layout.has_ward():
		ward = MissionWard.new()
		ward.position = _map.to_global(layout.ward_at)
		_entities.add_child(ward)
	_populate()


static func now() -> float:
	return Time.get_ticks_msec() / 1000.0


## O que quem entra precisa saber da sala além de quem está nela.
func info() -> Dictionary:
	var data := {"boss_left": boss_respawn_left()}
	if layout != null and layout.gate_open:
		data["gate"] = true
	if region != null and region.tombs.has(String(room_id)):
		data["boss_by"] = str(region.tombs[String(room_id)].get("by", ""))
	return data


## Segundos até o chefe desta sala se erguer (0 = de pé ou não há chefe).
func boss_respawn_left() -> float:
	if layout == null:
		return 0.0
	for index: int in layout.spawns.size():
		if layout.spawns[index].is_boss and not layout.spawns[index].global_boss and fallen.has(index):
			return maxf(float(fallen[index]) + BOSS_RESPAWN - now(), 0.0)
	return 0.0


func _physics_process(delta: float) -> void:
	if defence_clock >= 0.0:
		defence_clock += delta
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = 1.0
		_populate()
		_count_spare_dead()


# --- Moradores -------------------------------------------------------------------

## Põe de pé quem deveria estar: quem nunca caiu e quem já cumpriu a espera.
func _populate() -> void:
	if layout == null or OS.has_environment(CALM):
		return
	_release_packs()
	for index: int in layout.spawns.size():
		var spawn := layout.spawns[index]
		if spawn.global_boss:
			_populate_global_boss(index, spawn)
			continue
		if spawn.summon and not spawn.hanged:
			continue
		if enemies.has(index):
			continue
		# Onda de defesa: só chega na hora dela.
		if spawn.wave_at >= 0.0 and (defence_clock < 0.0 or defence_clock < spawn.wave_at):
			continue
		var raider := spawn.kind == RoomSpawn.RAIDER
		if raider and not _raiders_stand(spawn):
			continue
		if fallen.has(index):
			# De bando: só volta com o bando inteiro (ver _release_packs).
			if mission or spawn.pack != &"":
				continue
			var wait := BOSS_RESPAWN if spawn.is_boss else COMMON_RESPAWN * (region.respawn_factor() if region != null else 1.0)
			if raider and region.event == ServerRegion.Event.INVASION:
				wait = COMMON_RESPAWN * INVASION_RESPAWN
			if now() < float(fallen[index]) + wait:
				continue
			fallen.erase(index)
		_spawn_enemy(index, spawn)




## Bando sem ninguém de pé volta inteiro [constant PACK_RESPAWN] depois de o
## último cair: apaga as quedas dele, e o resto de [method _populate] põe
## todos de pé de uma vez. Bando com alguém de pé segue a regra comum (cada
## um volta sozinho, mais devagar): limpar o bando até o fim compensa.
func _release_packs() -> void:
	if mission:
		return
	var last_fall: Dictionary[StringName, float] = {}
	var standing: Dictionary[StringName, bool] = {}
	for index: int in layout.spawns.size():
		var pack := layout.spawns[index].pack
		if pack == &"":
			continue
		if enemies.has(index):
			standing[pack] = true
		elif fallen.has(index):
			last_fall[pack] = maxf(float(last_fall.get(pack, 0.0)), float(fallen[index]))
	var wait := PACK_RESPAWN * (region.respawn_factor() if region != null else 1.0)
	for index: int in layout.spawns.size():
		var pack := layout.spawns[index].pack
		if pack == &"" or standing.has(pack) or not fallen.has(index):
			continue
		if now() >= float(last_fall[pack]) + wait:
			fallen.erase(index)


## O chefe global só fica de pé enquanto a região diz que ele despertou, e
## com a vida que a região guarda: é uma só, para todos e entre visitas.
func _populate_global_boss(index: int, spawn: RoomSpawn) -> void:
	var awake := region != null and not mission and region.boss_awake
	var standing: Enemy = enemies.get(index)
	if not awake:
		# Foi embora (o tempo dele acabou) com gente na sala: some.
		if is_instance_valid(standing) and not standing.health.is_dead:
			standing.queue_free()
		return
	if standing != null:
		return
	_spawn_enemy(index, spawn)
	var boss: Enemy = enemies.get(index)
	if boss != null:
		boss.health.max_health = ServerRegion.BOSS_HEALTH
		boss.health.current_health = clampi(region.boss_health, 1, ServerRegion.BOSS_HEALTH)


## Os Saqueadores só aparecem no mundo (não em missão), enquanto a praga
## não tomou a região; na Invasão vêm todos, inclusive os de reforço.
func _raiders_stand(spawn: RoomSpawn) -> bool:
	if region == null or mission:
		return false
	if region.event == ServerRegion.Event.INVASION:
		return true
	return not spawn.invasion_only and region.band() != ServerRegion.Band.TAKEN


func _spawn_enemy(index: int, spawn: RoomSpawn, thrower: Enemy = null) -> void:
	var scene: PackedScene = RoomPopulation.SCENES.get(spawn.kind)
	if scene == null:
		return
	var enemy := scene.instantiate() as Enemy
	enemy.name = "Enemy_%d" % index
	enemy.roam_radius = spawn.roam
	enemy.position = _map.to_global(spawn.at)
	if thrower != null:
		# Arremessado pelo chefe: sai da mão dele, já voando.
		enemy.position = thrower.cast_point
		enemy.thrown_in = ThrownBody.release_velocity(thrower)
		enemy.thrown_by = thrower
	enemy.hanged = spawn.hanged and thrower == null
	enemy.drop_range = spawn.drop_range if enemy.hanged else 0.0
	enemy.fall_floor = _map.to_global(Vector2(0.0, RoomLayout.DEPTH)).y
	if mission and enemy.aggro_range > 0.0:
		# Em missão é preciso derrubar todos: quem está no alto também nota
		# o grupo e desce, em vez de ficar esperando lá em cima.
		enemy.aggro_height = maxf(enemy.aggro_height, MISSION_AGGRO_HEIGHT)
	enemy.get_node(^"Visual").process_mode = Node.PROCESS_MODE_DISABLED
	enemy.animation_requested.connect(_on_enemy_animation.bind(index))
	enemies[index] = enemy
	enemy_animation[index] = Vector2i(NetProtocol.ENEMY_ANIMATIONS.find(&"spawn"), randi() % 256)
	_entities.add_child(enemy)
	enemy.health.damaged.connect(_on_enemy_damaged.bind(index, enemy))
	enemy.died.connect(_on_enemy_died.bind(index))
	enemy.tree_exiting.connect(_on_enemy_gone.bind(index, enemy))
	enemy.special_cast.connect(_on_special_cast.bind(enemy))


## Golpe especial de chefe que mexe na sala: "levantar os mortos" põe de pé,
## em volta da cova, os mortos guardados que não estão de pé.
func _on_special_cast(special: StringName, caster: Enemy) -> void:
	if special == &"thrown_body" or special == &"exhume":
		_raise_thrown(caster)
		return
	if special != &"raise_dead":
		return
	var raised := 0
	for index: int in layout.spawns.size():
		var spawn := layout.spawns[index]
		if spawn.hanged:
			# Condenado: a Sentença solta os que ainda pendem; os que o
			# grupo matou na corda não voltam.
			var doomed: Enemy = enemies.get(index)
			if doomed != null and is_instance_valid(doomed):
				doomed.cut_down()
			continue
		if not spawn.summon or spawn.thrown or enemies.has(index):
			continue
		fallen.erase(index)
		_spawn_enemy(index, spawn)
		raised += 1
		if raised >= RoomSpawn.SUMMON_BATCH:
			break


## Diz a cada morador quantos mortos guardados ainda estão na terra: chefe
## que arranca um para arremessar não tenta com a sala cheia.
func _count_spare_dead() -> void:
	if layout == null:
		return
	var spare := 0
	for index: int in layout.spawns.size():
		var kept := layout.spawns[index]
		var doomed: Enemy = enemies.get(index)
		if kept.hanged:
			if doomed != null and is_instance_valid(doomed) and doomed.is_hanging():
				spare += 1
		elif kept.summon and not enemies.has(index):
			spare += 1
	for enemy: Enemy in enemies.values():
		if is_instance_valid(enemy):
			enemy.spare_dead = spare


## O morto que o chefe arremessa (na entrada ou no golpe Desenterrar) entra
## na sala voando da mão dele: o guardado para isso ([member
## RoomSpawn.thrown]) ou, com ele de pé, outro morto guardado.
func _raise_thrown(thrower: Enemy) -> void:
	var pick := -1
	for index: int in layout.spawns.size():
		var spawn := layout.spawns[index]
		if not spawn.summon or enemies.has(index):
			continue
		if spawn.thrown:
			pick = index
			break
		if pick < 0:
			pick = index
	if pick < 0:
		return
	fallen.erase(pick)
	_spawn_enemy(pick, layout.spawns[pick], thrower)
	_count_spare_dead()


func _on_enemy_animation(animation: StringName, index: int) -> void:
	var current: Vector2i = enemy_animation.get(index, Vector2i.ZERO)
	enemy_animation[index] = Vector2i(maxi(NetProtocol.ENEMY_ANIMATIONS.find(animation), 0), (current.y + 1) % 256)


func _on_enemy_damaged(amount: int, source: Node, index: int, enemy: Enemy) -> void:
	var flags := 0
	if source is Affliction:
		flags |= NetProtocol.HIT_BURN if Affliction.is_fire((source as Affliction).kind) else NetProtocol.HIT_BLEED
	else:
		if enemy.last_hit_heavy:
			flags |= NetProtocol.HIT_HEAVY
		if enemy.last_hit_direction.x >= 0.0:
			flags |= NetProtocol.HIT_RIGHT
		flags |= clampi(enemy.last_hit_crit, 0, 3) << NetProtocol.HIT_CRIT_SHIFT
		var hitbox := enemy.last_hit_source_hitbox
		if is_instance_valid(hitbox) and Affliction.is_fire(hitbox.affliction):
			flags |= NetProtocol.HIT_IGNITE
	var buffer := _event(NetProtocol.EV_ENEMY_HIT)
	buffer.put_u8(index)
	buffer.put_u16(mini(amount, 65535))
	buffer.put_u8(flags)
	buffer.put_u16(_player_id_of(source))
	event.emit(buffer.data_array)
	if layout.spawns[index].global_boss and region != null:
		var hitter: ServerPlayer = players.get(_player_id_of(source))
		region.boss_hit(hitter.identity if hitter != null else "", amount, enemy.health.current_health)


func _on_enemy_died(enemy: Enemy, index: int) -> void:
	if layout.spawns[index].global_boss:
		if region != null:
			var slayer: ServerPlayer = players.get(_player_id_of(enemy.last_attacker))
			region.boss_killed(slayer.nick if slayer != null else "")
	else:
		fallen[index] = now()
	spawn_fell.emit(index)
	var buffer := _event(NetProtocol.EV_ENEMY_DIED)
	buffer.put_u8(index)
	buffer.put_u16(enemy.xp_reward)
	buffer.put_u16(_player_id_of(enemy.last_attacker))
	event.emit(buffer.data_array)
	var is_boss := layout.spawns[index].is_boss
	# Sem herói no golpe ninguém leva nada: foi briga de facções.
	if not is_instance_valid(enemy.last_attacker):
		feud_kill.emit(enemy.faction)
		return
	enemy_fell.emit(enemy.xp_reward, ASHES_PER_BOSS if is_boss else ASHES_PER_KILL, is_boss,
		_player_id_of(enemy.last_attacker), enemy.faction)


## O jogador apertou o botão da atadura: cura, se houver uma e fizer falta.
func use_bandage(player: ServerPlayer) -> void:
	var hero := player.hero
	if layout == null or player.bandages <= 0 or not is_instance_valid(hero) or hero.health.is_dead:
		return
	if hero.health.current_health >= hero.health.max_health:
		return
	player.bandages -= 1
	player.touch()
	hero.health.heal(SupplyCatalog.BANDAGE_HEAL)
	# Os bichos por perto percebem ([EnemyBrain]: fúria por chance).
	hero.set_meta(Enemy.MENDED_META, Engine.get_physics_frames())
	var buffer := _event(NetProtocol.EV_HEAL)
	buffer.put_u16(player.id)
	buffer.put_u16(SupplyCatalog.BANDAGE_HEAL)
	event.emit(buffer.data_array)


## Descansou na fogueira do acampamento: a vida volta inteira.
func rest_player(player: ServerPlayer) -> void:
	var hero := player.hero
	if not is_instance_valid(hero) or hero.health.is_dead:
		return
	var missing := hero.health.max_health - hero.health.current_health
	hero.health.heal(missing)
	var buffer := _event(NetProtocol.EV_HEAL)
	buffer.put_u16(player.id)
	buffer.put_u16(mini(missing, 65535))
	event.emit(buffer.data_array)


func _on_enemy_gone(index: int, enemy: Enemy) -> void:
	if enemies.get(index) == enemy:
		enemies.erase(index)
		enemy_animation.erase(index)


func _player_id_of(node: Node) -> int:
	return int(node.get_meta(&"player_id", 0)) if is_instance_valid(node) else 0


func _event(kind: int) -> StreamPeerBuffer:
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(NetProtocol.EVENT)
	buffer.put_u8(kind)
	return buffer


# --- Missão -----------------------------------------------------------------------

## Moradores comuns desta sala (os que precisam cair para a passagem abrir)
## e quantos deles já caíram.
func stage_total() -> int:
	var count := 0
	for spawn: RoomSpawn in layout.spawns:
		if spawn.kind != RoomSpawn.RAIDER and not spawn.global_boss and not spawn.summon:
			count += 1
	return count


func stage_fallen() -> int:
	var count := 0
	for index: int in fallen:
		if not layout.spawns[index].summon:
			count += 1
	return count


## A sala foi limpa: a passagem da frente abre para todos que estão nela.
func open_gate() -> void:
	if layout == null or layout.gate_open or layout.gate_exit() == null:
		return
	(_map as RoomMap).open_gate()
	event.emit(_event(NetProtocol.EV_GATE).data_array)


## Quem do grupo pode seguir viagem (vivo e conectado) e quantos deles já
## estão na passagem da frente: [na porta, total].
func gate_count() -> Vector2i:
	var count := Vector2i.ZERO
	for player: ServerPlayer in players.values():
		if player.peer == 0 or not is_instance_valid(player.hero) or player.hero.health.is_dead:
			continue
		count.y += 1
		if layout.at_gate(_map.to_local(player.hero.global_position)):
			count.x += 1
	return count


## O final de defesa acabou: quem ainda está de pé cai com a pira.
func end_defence() -> void:
	defence_clock = -1.0
	for enemy: Enemy in enemies.values():
		if is_instance_valid(enemy) and not enemy.health.is_dead:
			enemy.health.take_damage(enemy.health.current_health)


# --- Jogadores -------------------------------------------------------------------

## Põe o herói de [param player] na sala, chegando pela passagem [param exit_id].
func add_player(player: ServerPlayer, exit_id: StringName) -> void:
	players[player.id] = player
	player.room = self
	var at := Vector2.ZERO
	var side := 1.0
	if _refuge != null:
		at = _refuge.to_global(Vector2(_refuge.layout.hero_start, 0.0))
		if exit_id == WorldAtlas.REFUGE_EXIT:
			at = _refuge.to_global(Vector2(_refuge.layout.length - ARRIVE_INSET, 0.0))
			side = -1.0
	else:
		var entry: RoomExit = layout.exits.get(exit_id)
		if entry == null and layout.start != Vector2.INF:
			# Sala de começo (a introdução): nasce-se no ponto dela.
			at = _map.to_global(layout.start)
		else:
			if entry == null:
				entry = layout.exits.values()[0]
			at = _map.to_global(layout.arrival_point(entry))
			side = entry.arrive_facing
	_spawn_hero(player, at, side)


func remove_player(player: ServerPlayer) -> void:
	players.erase(player.id)
	player.room = null
	player.exit_taken = null
	if is_instance_valid(player.hero):
		player.exit_taken = _exit_near(player.hero.global_position)
		if layout != null and not player.hero.health.is_dead:
			player.carry = {"health": player.hero.health.current_health, "mana": player.hero.mana.current}
		else:
			player.carry = {}
		player.hero.queue_free()
	player.hero = null


## A ficha do jogador mudou (classe, árvore): refaz o herói no mesmo lugar.
## Fora do Refúgio (fogueira do acampamento) ele segue com a vida que falta
## e a mana de agora: trocar de build não cura, nem desfaz o descanso.
func respawn_player(player: ServerPlayer) -> void:
	var old := player.hero if is_instance_valid(player.hero) else null
	var at := old.global_position if old != null else Vector2.ZERO
	var side := old.facing.x if old != null else 1.0
	var keeps := old != null and layout != null
	# Caído não se levanta trocando de build.
	if keeps and old.health.is_dead:
		return
	var missing := old.health.max_health - old.health.current_health if keeps else 0
	var mana := old.mana.current if keeps else 0.0
	if old != null:
		old.queue_free()
	_spawn_hero(player, at, side)
	if keeps:
		player.hero.health.current_health = maxi(player.hero.health.max_health - missing, 1)
		player.hero.mana.current = clampf(mana, 0.0, player.hero.mana.max_mana)


## Passagem pela qual quem está em [param at] saiu (ou está saindo) da sala.
func _exit_near(at: Vector2) -> RoomExit:
	if _refuge != null:
		var edge := _refuge.to_global(Vector2(_refuge.layout.length, 0.0)).x
		return WorldAtlas.refuge_exit() if at.x > edge - EXIT_SLACK * 2.0 else null
	var point := _map.to_local(at)
	for offset: Vector2 in [Vector2.ZERO, Vector2(-EXIT_SLACK, 0), Vector2(EXIT_SLACK, 0), Vector2(0, -EXIT_SLACK), Vector2(0, EXIT_SLACK)]:
		var exit := layout.exit_crossed(point + offset)
		if exit != null:
			return exit
	return null


func _spawn_hero(player: ServerPlayer, at: Vector2, side: float) -> void:
	var hero := HERO_SCENE.instantiate() as Hero
	hero.loadout = player.loadout
	hero.local_control = false
	hero.set_meta(&"player_id", player.id)
	# O servidor não desenha nem faz barulho.
	hero.get_node(^"Visual").process_mode = Node.PROCESS_MODE_DISABLED
	hero.animation_requested.connect(_on_animation.bind(player))
	_entities.add_child(hero)
	hero.feedback.muted = true
	hero.global_position = at
	hero.set_facing(Vector2(side, 0.0))
	if layout == null:
		# No Refúgio a mana não acaba e não há em quem bater.
		hero.mana.infinite = true
		hero.spawns_strikes = false
		player.carry = {}
	else:
		if not player.carry.is_empty():
			hero.health.current_health = clampi(int(player.carry["health"]), 1, hero.health.max_health)
			hero.mana.current = clampf(float(player.carry["mana"]), 0.0, hero.mana.max_mana)
		hero.hurtbox.judge_delay = _judge_delay.bind(player)
		hero.health.damaged.connect(_on_hero_damaged.bind(player))
		hero.perfect_dodge.connect(_on_perfect_dodge.bind(player))
		hero.died.connect(func() -> void: hero_fell.emit())
		hero.strike_released.connect(_on_strike.bind(player))
	hero.set_god_mode(player.god_mode)
	hero.set_unseen(player.unseen)
	# Na introdução ninguém morre: a vida para em 1.
	hero.health.floor_one = layout != null and layout.id in WorldAtlas.INTRO
	player.hero = hero
	player.animation = NetProtocol.animation_index(&"idle")
	player.animation_serial += 1


## Quantos passos esperar para julgar um golpe neste jogador: a ida e volta
## dele, mais o atraso com que ele vê os inimigos, mais a folga da fila.
func _judge_delay(player: ServerPlayer) -> int:
	return clampi(roundi(player.rtt_ticks) + NetProtocol.INTERP_TICKS + NetProtocol.INPUT_CUSHION, 0,
		NetProtocol.MAX_JUDGE_DELAY)


func _on_animation(animation: StringName, player: ServerPlayer) -> void:
	player.animation = NetProtocol.animation_index(animation)
	player.animation_serial = (player.animation_serial + 1) % 256


func _on_hero_damaged(amount: int, source: Node, player: ServerPlayer) -> void:
	var side := 0
	if source is Node2D and is_instance_valid(player.hero):
		side = int(signf(player.hero.global_position.x - (source as Node2D).global_position.x))
	var buffer := _event(NetProtocol.EV_HERO_HIT)
	buffer.put_u16(player.id)
	buffer.put_u16(mini(amount, 65535))
	buffer.put_8(side)
	event.emit(buffer.data_array)


func _on_perfect_dodge(player: ServerPlayer) -> void:
	var buffer := _event(NetProtocol.EV_PERFECT_DODGE)
	buffer.put_u16(player.id)
	event.emit(buffer.data_array)


func _on_strike(strike: SkillStrike, player: ServerPlayer) -> void:
	var index := NetProtocol.strikes_of(player.hero.hero_class).find(strike)
	if index < 0:
		return
	var buffer := _event(NetProtocol.EV_STRIKE)
	buffer.put_u16(player.id)
	buffer.put_u16(index)
	buffer.put_u8(1 if player.hero.facing.x > 0.0 else 0)
	event.emit(buffer.data_array)
