class_name GameServer
extends Node
## Servidor que manda em tudo.
##
## Recebe dos clientes só botões apertados. Simula todos os heróis e
## inimigos, decide cada acerto e manda retratos da sala 20 vezes por
## segundo. Roda igual sem tela num VPS ou embutido no cliente para teste.

const ENEMY_COUNT := 30
const HERO_SPAWN := Vector2(100.0, Level.FLOOR)
## Folga na fila de entradas antes de começar a usá-las (absorve tremor da rede).
const INPUT_CUSHION := 2
## Acima disto a fila é cortada: mandar entradas a mais não acelera ninguém.
const INPUT_QUEUE_MAX := 8

var tick: int = 0
## Compensação de atraso da esquiva ligada (o cliente de teste pode desligar para comparar).
var compensation: bool = true
## Quantos inimigos podem atacar o mesmo herói ao mesmo tempo (os outros esperam a vez).
var max_attackers: int = 2
## Média do custo de um passo do servidor (microssegundos).
var step_usec: float = 0.0

var _api := SceneMultiplayer.new()
var _players: Dictionary[int, ServerPlayer] = {}
## conexão -> id do herói.
var _peers: Dictionary[int, int] = {}
var _enemies: Array[EnemyState] = []
## Golpes inimigos esperando a hora de serem julgados (ver _queue_enemy_hit).
var _pending: Array[Dictionary] = []
var _next_id: int = 1
var _bot_target: int = 0
var _rng := RandomNumberGenerator.new()
var _bytes_last_second: int = 0


## [param local_only]: só aceita conexão da própria máquina (servidor embutido no cliente).
func start(port: int, bots: int, local_only: bool = false) -> Error:
	var peer := ENetMultiplayerPeer.new()
	if local_only:
		peer.set_bind_ip("127.0.0.1")
	var error := peer.create_server(port, 64)
	if error != OK:
		return error
	_api.root_path = get_path()
	_api.multiplayer_peer = peer
	_api.peer_connected.connect(_on_peer_connected)
	_api.peer_disconnected.connect(_on_peer_disconnected)
	_api.peer_packet.connect(_on_packet)
	_bot_target = bots
	_spawn_enemies()
	return OK


func _physics_process(_delta: float) -> void:
	if _api.multiplayer_peer == null:
		return
	_api.poll()
	var began := Time.get_ticks_usec()
	tick += 1
	_sync_bots()
	for player: ServerPlayer in _players.values():
		_step_player(player)
	for player: ServerPlayer in _players.values():
		_resolve_hero_attack(player)
	for enemy: EnemyState in _enemies:
		_step_enemy(enemy)
	_resolve_enemy_hits()
	if tick % Protocol.SNAPSHOT_EVERY == 0:
		_send_snapshots()
	step_usec = lerpf(step_usec, float(Time.get_ticks_usec() - began), 0.05)
	if tick % Protocol.TICK_RATE == 0:
		_send_stats()


# --- Conexões ----------------------------------------------------------------------

func _on_peer_connected(peer: int) -> void:
	var player := _add_player(peer)
	_peers[peer] = player.id
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(Protocol.WELCOME)
	buffer.put_u16(player.id)
	_send(peer, buffer, true)


func _on_peer_disconnected(peer: int) -> void:
	if _peers.has(peer):
		_players.erase(_peers[peer])
		_peers.erase(peer)


func _add_player(peer: int) -> ServerPlayer:
	var player := ServerPlayer.new()
	player.id = _next_id
	_next_id += 1
	player.peer = peer
	player.state.pos = HERO_SPAWN
	if peer == 0:
		player.state.pos.x = _rng.randf_range(40.0, Level.WIDTH - 40.0)
	_players[player.id] = player
	return player


func _on_packet(peer: int, packet: PackedByteArray) -> void:
	if not _peers.has(peer) or packet.size() < 1 or packet.size() > 64:
		return
	var player: ServerPlayer = _players[_peers[peer]]
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = packet
	match buffer.get_u8():
		Protocol.INPUT:
			_read_input(player, buffer)
		Protocol.CONFIG:
			# Só existe no protótipo: o cliente de teste regula o servidor.
			if buffer.get_available_bytes() >= 2:
				_bot_target = clampi(buffer.get_u8(), 0, 63)
				compensation = buffer.get_u8() == 1


func _read_input(player: ServerPlayer, buffer: StreamPeerBuffer) -> void:
	if buffer.get_available_bytes() < 9:
		return
	var echo := buffer.get_u32()
	var newest := buffer.get_u32()
	var count := mini(buffer.get_u8(), Protocol.INPUT_REDUNDANCY)
	if buffer.get_available_bytes() < count:
		return
	# O cliente devolve o último passo do servidor que viu: mede a ida e volta.
	var sample := clampf(float(tick - echo), 0.0, 60.0)
	player.rtt_ticks = lerpf(player.rtt_ticks, sample, 0.1)
	for index: int in count:
		var client_tick := newest - (count - 1 - index)
		var buttons := buffer.get_u8() & 31
		if client_tick >= player.next_tick and not player.inputs.has(client_tick):
			player.inputs[client_tick] = buttons


# --- Heróis ------------------------------------------------------------------------

## Um passo do herói. O servidor usa exatamente uma entrada por passo, na
## ordem; entrada que falta repete a anterior, entrada demais é descartada.
func _step_player(player: ServerPlayer) -> void:
	var buttons := player.last_buttons
	if player.peer == 0:
		buttons = _bot_buttons(player)
	else:
		if player.next_tick < 0:
			if player.inputs.size() < INPUT_CUSHION:
				return
			player.next_tick = player.inputs.keys().min()
		while player.inputs.size() > INPUT_QUEUE_MAX:
			player.inputs.erase(player.inputs.keys().min())
		if not player.inputs.has(player.next_tick) and not player.inputs.is_empty():
			var oldest: int = player.inputs.keys().min()
			if oldest > player.next_tick:
				player.next_tick = oldest
		if player.inputs.has(player.next_tick):
			buttons = player.inputs[player.next_tick]
			player.inputs.erase(player.next_tick)
			player.ack = player.next_tick
			player.next_tick += 1
	player.last_buttons = buttons
	var state := player.state
	if state.state != HeroState.ATTACK:
		player.struck.clear()
	HeroSim.step(state, buttons)
	if state.state == HeroState.DEAD and state.timer >= 120:
		player.state = HeroState.new()
		player.state.pos = HERO_SPAWN
		player.state.prev_buttons = buttons
		player.hit_by.clear()
		player.dodged.clear()


func _resolve_hero_attack(player: ServerPlayer) -> void:
	var state := player.state
	if not HeroSim.attack_active(state):
		return
	var near := minf(state.pos.x, state.pos.x + state.facing * HeroSim.ATTACK_REACH) - 8.0
	var far := maxf(state.pos.x, state.pos.x + state.facing * HeroSim.ATTACK_REACH) + 8.0
	for enemy: EnemyState in _enemies:
		if enemy.state == EnemyState.DEAD or player.struck.has(enemy.id):
			continue
		if enemy.pos.x < near or enemy.pos.x > far or absf(enemy.pos.y - state.pos.y) > 34.0:
			continue
		player.struck[enemy.id] = true
		enemy.hp -= HeroSim.ATTACK_DAMAGE
		if enemy.hp <= 0:
			enemy.enter(EnemyState.DEAD)
		elif enemy.state != EnemyState.WINDUP and enemy.state != EnemyState.ACTIVE:
			# Postura: depois de começar o golpe, o inimigo não é interrompido.
			enemy.pos.x = clampf(enemy.pos.x + state.facing * 6.0, enemy.min_x, enemy.max_x)
			enemy.enter(EnemyState.STAGGER)
		if player.peer != 0:
			_send_event(player.peer, Protocol.EVENT_ENEMY_DAMAGED, enemy.id, HeroSim.ATTACK_DAMAGE)


# --- Heróis falsos -----------------------------------------------------------------

func _sync_bots() -> void:
	var bots: Array[ServerPlayer] = []
	for player: ServerPlayer in _players.values():
		if player.peer == 0:
			bots.append(player)
	while bots.size() < _bot_target:
		bots.append(_add_player(0))
	while bots.size() > _bot_target:
		_players.erase(bots.pop_back().id)


func _bot_buttons(player: ServerPlayer) -> int:
	player.bot_wait -= 1
	if player.bot_wait <= 0:
		player.bot_wait = _rng.randi_range(30, 110)
		player.bot_dir = _rng.randi_range(-1, 1)
	var buttons := 0
	if player.bot_dir < 0:
		buttons |= HeroSim.LEFT
	elif player.bot_dir > 0:
		buttons |= HeroSim.RIGHT
	if _rng.randf() < 0.02:
		buttons |= HeroSim.JUMP
	if _rng.randf() < 0.01:
		buttons |= HeroSim.DODGE
	if _rng.randf() < 0.06:
		buttons |= HeroSim.ATTACK
	return buttons


# --- Inimigos ----------------------------------------------------------------------

func _spawn_enemies() -> void:
	# Dois terços no chão, o resto espalhado pelas plataformas.
	for index: int in ENEMY_COUNT:
		var enemy := EnemyState.new()
		enemy.id = index + 1
		if index % 3 == 2:
			var platform: Vector3 = Level.PLATFORMS[(index / 3) % Level.PLATFORMS.size()]
			enemy.min_x = platform.x + 6.0
			enemy.max_x = platform.y - 6.0
			enemy.pos = Vector2(_rng.randf_range(enemy.min_x, enemy.max_x), platform.z)
		else:
			enemy.min_x = Level.WALL + 6.0
			enemy.max_x = Level.WIDTH - Level.WALL - 6.0
			enemy.pos = Vector2(_rng.randf_range(220.0, enemy.max_x), Level.FLOOR)
		enemy.home_x = enemy.pos.x
		enemy.facing = -1 if _rng.randf() < 0.5 else 1
		_enemies.append(enemy)


func _step_enemy(enemy: EnemyState) -> void:
	enemy.timer += 1
	match enemy.state:
		EnemyState.DEAD:
			if enemy.timer >= EnemyState.RESPAWN_TICKS:
				enemy.hp = EnemyState.MAX_HP
				enemy.pos.x = enemy.home_x
				enemy.target = -1
				enemy.enter(EnemyState.ROAM)
		EnemyState.STAGGER:
			if enemy.timer >= EnemyState.STAGGER_TICKS:
				enemy.enter(EnemyState.CHASE)
		EnemyState.ROAM:
			_walk(enemy, EnemyState.ROAM_SPEED)
			if absf(enemy.pos.x - enemy.home_x) > 40.0:
				enemy.facing = 1 if enemy.pos.x < enemy.home_x else -1
			# Não precisa procurar alvo todo passo: 6 vezes por segundo sobra.
			if (tick + enemy.id) % 10 == 0:
				enemy.target = _find_target(enemy)
				if enemy.target >= 0:
					enemy.enter(EnemyState.CHASE)
		EnemyState.CHASE:
			var hero := _target_state(enemy)
			if hero == null or absf(hero.pos.x - enemy.pos.x) > EnemyState.AGGRO_X * 2.4 or absf(hero.pos.y - enemy.pos.y) > EnemyState.AGGRO_Y * 2.4:
				enemy.target = -1
				enemy.enter(EnemyState.ROAM)
				return
			var gap := hero.pos.x - enemy.pos.x
			if gap != 0.0:
				enemy.facing = 1 if gap > 0.0 else -1
			if absf(gap) > EnemyState.ATTACK_RANGE:
				_walk(enemy, EnemyState.SPEED)
			elif absf(hero.pos.y - enemy.pos.y) <= EnemyState.HEIGHT_TOLERANCE and _attackers_on(enemy.target) < max_attackers:
				enemy.attack_id += 1
				enemy.enter(EnemyState.WINDUP)
		EnemyState.WINDUP:
			if enemy.timer >= EnemyState.WINDUP_TICKS:
				enemy.enter(EnemyState.ACTIVE)
		EnemyState.ACTIVE:
			_walk(enemy, EnemyState.LUNGE)
			_queue_enemy_hit(enemy)
			if enemy.timer >= EnemyState.ACTIVE_TICKS:
				enemy.enter(EnemyState.RECOVER)
		EnemyState.RECOVER:
			if enemy.timer >= EnemyState.RECOVER_TICKS:
				enemy.enter(EnemyState.CHASE)


func _walk(enemy: EnemyState, speed: float) -> void:
	enemy.pos.x += enemy.facing * speed * HeroSim.DT
	if enemy.pos.x <= enemy.min_x or enemy.pos.x >= enemy.max_x:
		enemy.pos.x = clampf(enemy.pos.x, enemy.min_x, enemy.max_x)
		if enemy.state == EnemyState.ROAM:
			enemy.facing = -enemy.facing


## Herói vivo mais perto dentro da vista do inimigo, ou -1.
func _find_target(enemy: EnemyState) -> int:
	var best := -1
	var best_gap := EnemyState.AGGRO_X
	for player: ServerPlayer in _players.values():
		var state := player.state
		if state.state == HeroState.DEAD or absf(state.pos.y - enemy.pos.y) > EnemyState.AGGRO_Y:
			continue
		var gap := absf(state.pos.x - enemy.pos.x)
		if gap <= best_gap:
			best_gap = gap
			best = player.id
	return best


func _target_state(enemy: EnemyState) -> HeroState:
	var player: ServerPlayer = _players.get(enemy.target)
	if player == null or player.state.state == HeroState.DEAD:
		return null
	return player.state


func _attackers_on(hero_id: int) -> int:
	var count := 0
	for enemy: EnemyState in _enemies:
		if enemy.target == hero_id and (enemy.state == EnemyState.WINDUP or enemy.state == EnemyState.ACTIVE):
			count += 1
	return count


# --- Golpes inimigos e compensação de atraso -----------------------------------------

## Guarda o golpe deste passo para ser julgado contra cada herói por perto.
##
## O jogador vê o inimigo atrasado (rede + interpolação) e a esquiva dele
## ainda viaja até aqui. Então o golpe do passo T só é julgado contra aquele
## herói no passo T + atraso dele (com teto): é nesse passo que o servidor
## tem o herói como o jogador o via quando o golpe apareceu na tela.
func _queue_enemy_hit(enemy: EnemyState) -> void:
	var near := minf(enemy.pos.x, enemy.pos.x + enemy.facing * EnemyState.REACH)
	var far := maxf(enemy.pos.x, enemy.pos.x + enemy.facing * EnemyState.REACH)
	var key := enemy.id * 100000 + enemy.attack_id
	for player: ServerPlayer in _players.values():
		if player.hit_by.has(key) or absf(player.state.pos.x - enemy.pos.x) > 120.0:
			continue
		var wait := 0
		if compensation and player.peer != 0:
			wait = clampi(roundi(player.rtt_ticks) + Protocol.INTERP_TICKS, 0, Protocol.MAX_COMPENSATION)
		_pending.append({
			"at": tick + wait, "hero": player.id, "key": key,
			"near": near - 6.0, "far": far + 6.0, "y": enemy.pos.y, "dir": enemy.facing,
		})


func _resolve_enemy_hits() -> void:
	var later: Array[Dictionary] = []
	for hit: Dictionary in _pending:
		if int(hit["at"]) > tick:
			later.append(hit)
			continue
		var player: ServerPlayer = _players.get(int(hit["hero"]))
		var key := int(hit["key"])
		if player == null or player.hit_by.has(key):
			continue
		var state := player.state
		if state.pos.x < float(hit["near"]) or state.pos.x > float(hit["far"]) or absf(state.pos.y - float(hit["y"])) > 30.0:
			continue
		if state.invulnerable():
			if state.state == HeroState.DODGE and not player.dodged.has(key):
				player.dodged[key] = true
				if player.peer != 0:
					_send_event(player.peer, Protocol.EVENT_DODGED, player.id, 0)
			continue
		player.hit_by[key] = true
		HeroSim.hurt(state, EnemyState.DAMAGE, int(hit["dir"]))
		if player.peer != 0:
			_send_event(player.peer, Protocol.EVENT_HURT, player.id, EnemyState.DAMAGE)
		if player.hit_by.size() > 64:
			player.hit_by.clear()
			player.dodged.clear()
	_pending = later


# --- Envio -------------------------------------------------------------------------

func _send_snapshots() -> void:
	# A parte comum (todos os heróis e inimigos) é montada uma vez só.
	var shared := StreamPeerBuffer.new()
	shared.put_u8(_players.size())
	for player: ServerPlayer in _players.values():
		var state := player.state
		shared.put_u16(player.id)
		shared.put_16(roundi(state.pos.x * Protocol.POSITION_SCALE))
		shared.put_16(roundi(state.pos.y * Protocol.POSITION_SCALE))
		shared.put_u8(state.state | (8 if state.facing > 0 else 0) | (16 if state.on_floor else 0))
		shared.put_u8(state.hp)
		shared.put_u8(state.timer)
	shared.put_u8(_enemies.size())
	for enemy: EnemyState in _enemies:
		shared.put_u8(enemy.id)
		shared.put_16(roundi(enemy.pos.x * Protocol.POSITION_SCALE))
		shared.put_16(roundi(enemy.pos.y * Protocol.POSITION_SCALE))
		shared.put_u8(enemy.state | (8 if enemy.facing > 0 else 0))
		shared.put_u8(maxi(enemy.hp, 0))
		shared.put_u8(mini(enemy.timer, 255))
	for peer: int in _peers:
		var player: ServerPlayer = _players[_peers[peer]]
		var buffer := StreamPeerBuffer.new()
		buffer.put_u8(Protocol.SNAPSHOT)
		buffer.put_u32(tick)
		buffer.put_u32(player.ack)
		player.state.write(buffer)
		buffer.put_data(shared.data_array)
		_send(peer, buffer, false)


func _send_event(peer: int, kind: int, subject: int, value: int) -> void:
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(Protocol.EVENT)
	buffer.put_u8(kind)
	buffer.put_u16(subject)
	buffer.put_u8(value)
	_send(peer, buffer, true)


func _send_stats() -> void:
	var real := maxi(_peers.size(), 1)
	var per_client := _bytes_last_second / real
	_bytes_last_second = 0
	for peer: int in _peers:
		var player: ServerPlayer = _players[_peers[peer]]
		var buffer := StreamPeerBuffer.new()
		buffer.put_u8(Protocol.STATS)
		buffer.put_u32(roundi(step_usec))
		buffer.put_u32(per_client)
		buffer.put_u8(_players.size())
		buffer.put_u8(clampi(roundi(player.rtt_ticks * 1000.0 / Protocol.TICK_RATE), 0, 255))
		_send(peer, buffer, true)


func _send(peer: int, buffer: StreamPeerBuffer, reliable: bool) -> void:
	var mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	_api.send_bytes(buffer.data_array, peer, mode, 0)
	_bytes_last_second += buffer.data_array.size() + Protocol.PACKET_OVERHEAD


## Resumo para o modo sem tela.
func report() -> String:
	return "passo %d | herois %d | custo do passo %.3f ms" % [tick, _players.size(), step_usec / 1000.0]
