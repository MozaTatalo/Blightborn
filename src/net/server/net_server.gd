class_name NetServer
extends Node
## O servidor do jogo: manda em tudo.
##
## Recebe dos clientes só a entrada de cada passo ([HeroInput]). Simula o
## herói oficial de cada jogador na sala em que ele está e manda retratos
## 20 vezes por segundo. Roda igual sem tela num VPS ou embutido no cliente.
##
## Etapa 2: só o Refúgio é uma sala do servidor. As salas do mundo, com
## inimigos, entram na etapa 3 (docs/04_Sistemas/Arquitetura Online.md).

## Salas que o servidor sabe abrir.
const ROOMS: Array[StringName] = [&"refuge"]
## Folga na fila de entradas antes de começar a usá-las (absorve tremor da rede).
const INPUT_CUSHION := 2
## Acima disto a fila é cortada: mandar entradas a mais não acelera ninguém.
const INPUT_QUEUE_MAX := 8
const MAX_PACKET := 4096

var tick: int = 0
## Média do custo de um passo do servidor (microssegundos).
var step_usec: float = 0.0

var _api := SceneMultiplayer.new()
var _players: Dictionary[int, ServerPlayer] = {}
## conexão -> id do jogador (só depois do aperto de mão).
var _peers: Dictionary[int, int] = {}
var _rooms: Dictionary[StringName, ServerRoom] = {}
var _next_id: int = 1


## [param local_only]: só aceita conexão da própria máquina (servidor embutido).
func start(port: int, local_only: bool) -> Error:
	var peer := ENetMultiplayerPeer.new()
	if local_only:
		peer.set_bind_ip("127.0.0.1")
	var error := peer.create_server(port, NetProtocol.MAX_PLAYERS)
	if error != OK:
		return error
	_api.root_path = get_path()
	_api.multiplayer_peer = peer
	_api.peer_disconnected.connect(_on_peer_disconnected)
	_api.peer_packet.connect(_on_packet)
	return OK


func player_count() -> int:
	return _players.size()


func _physics_process(delta: float) -> void:
	if _api.multiplayer_peer == null:
		return
	_api.poll()
	var began := Time.get_ticks_usec()
	tick += 1
	for player: ServerPlayer in _players.values():
		if player.room != null and is_instance_valid(player.hero) and player.hero.is_node_ready():
			_step_player(player, delta)
	if tick % NetProtocol.SNAPSHOT_EVERY == 0:
		for room: ServerRoom in _rooms.values():
			_send_snapshots(room)
	step_usec = lerpf(step_usec, float(Time.get_ticks_usec() - began), 0.05)


# --- Conexões ----------------------------------------------------------------------

func _on_peer_disconnected(peer: int) -> void:
	if not _peers.has(peer):
		return
	var player: ServerPlayer = _players[_peers[peer]]
	_leave_room(player)
	_players.erase(player.id)
	_peers.erase(peer)


func _on_packet(peer: int, packet: PackedByteArray) -> void:
	if packet.is_empty() or packet.size() > MAX_PACKET:
		return
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = packet
	var kind := buffer.get_u8()
	if kind == NetProtocol.HELLO:
		_on_hello(peer, buffer)
		return
	if not _peers.has(peer):
		return
	var player: ServerPlayer = _players[_peers[peer]]
	match kind:
		NetProtocol.INPUT:
			_on_input(player, buffer)
		NetProtocol.ENTER_ROOM:
			_on_enter_room(player, buffer)
		NetProtocol.LEAVE_ROOM:
			_leave_room(player)
		NetProtocol.LOADOUT:
			_on_loadout(player, buffer)


func _on_hello(peer: int, buffer: StreamPeerBuffer) -> void:
	if _peers.has(peer) or buffer.get_available_bytes() < 2:
		return
	var version := buffer.get_u16()
	if version != NetProtocol.VERSION:
		var reject := StreamPeerBuffer.new()
		reject.put_u8(NetProtocol.REJECT)
		reject.put_utf8_string("Versão diferente da do servidor. Atualize o jogo.")
		_send(peer, reject, true)
		return
	var data: Variant = JSON.parse_string(buffer.get_utf8_string())
	if not data is Dictionary:
		return
	var player := ServerPlayer.new()
	player.id = _next_id
	_next_id += 1
	player.peer = peer
	player.nick = _clean_nick(str((data as Dictionary).get("nick", "")), player.id)
	var loadout: Variant = (data as Dictionary).get("loadout")
	if loadout is Dictionary:
		player.loadout = HeroLoadout.from_dict(loadout)
	_players[player.id] = player
	_peers[peer] = player.id
	var welcome := StreamPeerBuffer.new()
	welcome.put_u8(NetProtocol.WELCOME)
	welcome.put_u16(player.id)
	welcome.put_utf8_string(player.nick)
	_send(peer, welcome, true)


func _clean_nick(raw: String, id: int) -> String:
	var nick := raw.strip_edges().strip_escapes().left(NetProtocol.MAX_NICK)
	return nick if nick.length() >= 2 else "Viajante %d" % id


# --- Salas -------------------------------------------------------------------------

func _on_enter_room(player: ServerPlayer, buffer: StreamPeerBuffer) -> void:
	if buffer.get_available_bytes() < 2:
		return
	var serial := buffer.get_u8()
	var arrival := buffer.get_u8()
	var room_id := StringName(buffer.get_utf8_string())
	if room_id not in ROOMS:
		return
	_leave_room(player)
	if not _rooms.has(room_id):
		var created := ServerRoom.new(room_id)
		add_child(created)
		_rooms[room_id] = created
	var room: ServerRoom = _rooms[room_id]
	player.room_serial = serial
	player.reset_inputs()
	room.add_player(player, arrival)

	var joined := StreamPeerBuffer.new()
	joined.put_u8(NetProtocol.ROOM_JOINED)
	joined.put_u8(serial)
	var others: Array[Dictionary] = []
	for other: ServerPlayer in room.players.values():
		if other != player:
			others.append(other.info())
	joined.put_utf8_string(JSON.stringify(others))
	_send(player.peer, joined, true)
	_announce(room, player)


## Avisa os outros da sala que [param player] chegou (ou trocou de ficha).
func _announce(room: ServerRoom, player: ServerPlayer) -> void:
	var message := StreamPeerBuffer.new()
	message.put_u8(NetProtocol.PLAYER_JOINED)
	message.put_utf8_string(JSON.stringify(player.info()))
	for other: ServerPlayer in room.players.values():
		if other != player:
			_send(other.peer, message, true)


func _leave_room(player: ServerPlayer) -> void:
	var room := player.room
	if room == null:
		return
	room.remove_player(player)
	var message := StreamPeerBuffer.new()
	message.put_u8(NetProtocol.PLAYER_LEFT)
	message.put_u16(player.id)
	for other: ServerPlayer in room.players.values():
		_send(other.peer, message, true)
	# Sala vazia sai da memória; o que precisa durar mora no estado da região.
	if room.players.is_empty():
		_rooms.erase(room.room_id)
		room.queue_free()


func _on_loadout(player: ServerPlayer, buffer: StreamPeerBuffer) -> void:
	var data: Variant = JSON.parse_string(buffer.get_utf8_string())
	if not data is Dictionary:
		return
	player.loadout = HeroLoadout.from_dict(data)
	if player.room != null:
		player.room.respawn_player(player)
		_announce(player.room, player)


# --- Entrada e simulação -----------------------------------------------------------

func _on_input(player: ServerPlayer, buffer: StreamPeerBuffer) -> void:
	if buffer.get_available_bytes() < 10:
		return
	var serial := buffer.get_u8()
	var echo := buffer.get_u32()
	var newest := buffer.get_u32()
	var count := mini(buffer.get_u8(), NetProtocol.INPUT_REDUNDANCY)
	if serial != player.room_serial or buffer.get_available_bytes() < count * 3:
		return
	# O cliente devolve o último passo do servidor que viu: mede a ida e volta.
	player.rtt_ticks = lerpf(player.rtt_ticks, clampf(float(tick - echo), 0.0, 60.0), 0.1)
	for index: int in count:
		var client_tick := newest - (count - 1 - index)
		var packed := buffer.get_u8() << 16 | buffer.get_u16()
		if client_tick >= player.next_tick and not player.inputs.has(client_tick):
			player.inputs[client_tick] = packed


## Um passo do herói oficial. O servidor usa exatamente uma entrada por
## passo, na ordem; entrada que falta repete a anterior, entrada demais é
## descartada. É o que impede "acelerar o tempo" mandando pacotes a mais.
func _step_player(player: ServerPlayer, delta: float) -> void:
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
		player.last_input = player.inputs[player.next_tick]
		player.inputs.erase(player.next_tick)
		player.ack = player.next_tick
		player.next_tick += 1
	player.hero.tick(HeroInput.unpack(player.last_input), delta)


# --- Retratos ----------------------------------------------------------------------

func _send_snapshots(room: ServerRoom) -> void:
	for player: ServerPlayer in room.players.values():
		if not is_instance_valid(player.hero) or not player.hero.is_node_ready():
			continue
		var hero := player.hero
		var buffer := StreamPeerBuffer.new()
		buffer.put_u8(NetProtocol.SNAPSHOT)
		buffer.put_u8(player.room_serial)
		buffer.put_u32(tick)
		buffer.put_u32(player.ack)
		# O próprio herói vai inteiro: é com isto que o cliente confere a predição.
		buffer.put_float(hero.global_position.x)
		buffer.put_float(hero.global_position.y)
		buffer.put_float(hero.velocity.x)
		buffer.put_float(hero.velocity.y)
		buffer.put_u8(maxi(NetProtocol.HERO_STATES.find(hero.state_machine.get_current_state_name()), 0))
		buffer.put_u8(_flags(hero))
		buffer.put_u16(hero.health.current_health)
		buffer.put_u16(roundi(hero.mana.current * 10.0))
		# Os outros vão resumidos: posição, animação e lado.
		var others := room.players.size() - 1
		buffer.put_u8(others)
		for other: ServerPlayer in room.players.values():
			if other == player:
				continue
			var at := other.hero.global_position if is_instance_valid(other.hero) else Vector2.ZERO
			buffer.put_u16(other.id)
			buffer.put_16(clampi(roundi(at.x * NetProtocol.POSITION_SCALE), -32768, 32767))
			buffer.put_16(clampi(roundi(at.y * NetProtocol.POSITION_SCALE), -32768, 32767))
			buffer.put_u16(other.animation)
			buffer.put_u8(other.animation_serial)
			buffer.put_u8(_flags(other.hero) if is_instance_valid(other.hero) else 0)
		_send(player.peer, buffer, false)


func _flags(hero: Hero) -> int:
	return (1 if hero.facing.x > 0.0 else 0) | (2 if hero.grounded else 0)


func _send(peer: int, buffer: StreamPeerBuffer, reliable: bool) -> void:
	var mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	_api.send_bytes(buffer.data_array, peer, mode, 0)


func report() -> String:
	return "passo %d | jogadores %d | salas %d | custo do passo %.3f ms" % [tick, _players.size(), _rooms.size(), step_usec / 1000.0]
