class_name NetServer
extends Node
## O servidor do jogo: manda em tudo.
##
## Recebe dos clientes só a entrada de cada passo ([HeroInput]). Simula o
## herói oficial de cada jogador na sala em que ele está e manda retratos
## 20 vezes por segundo. Roda igual sem tela num VPS ou embutido no cliente.
##
## O Refúgio e as salas do mundo são salas do servidor ([ServerRoom]): os
## inimigos vivem aqui, e é aqui que se decide quem acertou quem
## (docs/04_Sistemas/Arquitetura Online.md).

## Folga na fila de entradas antes de começar a usá-las (absorve tremor da rede).
const INPUT_CUSHION := NetProtocol.INPUT_CUSHION
## Servidor só desta máquina: fecha sozinho depois deste tempo (s) sem ninguém.
const IDLE_QUIT := 20.0
## Acima disto a fila é cortada: mandar entradas a mais não acelera ninguém.
const INPUT_QUEUE_MAX := 8
## Passos seguidos em que a entrada atrasada é adivinhada (repete a anterior).
## Passou disso (cliente parado de vez), o herói só repete sem contar o passo.
const INPUT_GUESS_MAX := 4
const MAX_PACKET := 4096
## Quanto tempo (s) uma conexão pode ficar sem dizer quem é (o jogador está no navegador).
const LOGIN_PATIENCE := 360.0
## Tentativas de login por conexão.
const LOGIN_TRIES := 5
## Segundos que uma conexão nova tem para dizer "olá". Quem conecta e fica
## mudo só ocupa vaga.
const HELLO_PATIENCE := 10.0
## Conexões sem login ao mesmo tempo, no total e por endereço. O resto das
## [constant NetProtocol.MAX_PLAYERS] vagas fica para quem já entrou.
const WAITING_MAX := 24
const WAITING_PER_ADDRESS := 3
## Pedidos de conta: cada jogador junta até [constant ASK_BURST] e ganha
## [constant ASK_RATE] por segundo. Cada pedido reenvia a ficha inteira.
const ASK_BURST := 20.0
const ASK_RATE := 5.0
## Abaixo disto o servidor não está dando conta dos 60 passos por segundo.
const STEPS_LATE := 57.0
## De quantos em quantos passos o servidor repete a hora do mundo (20 s).
const CLOCK_EVERY := 60 * 20

## Só aceita conexão desta máquina (o endereço em que ouve). Vazio = de qualquer lugar.
var bind_ip: String = ""
## Fecha sozinho depois de [constant IDLE_QUIT] sem ninguém (servidor aberto pelo próprio jogo).
var quit_when_empty: bool = false
## Outro endereço para a API do Discord (testes).
var discord_api: String = ""

var tick: int = 0
## Média do custo de um passo do servidor (microssegundos).
var step_usec: float = 0.0

var _api := SceneMultiplayer.new()
var _players: Dictionary[int, ServerPlayer] = {}
## conexão -> id do jogador (só depois do aperto de mão).
var _peers: Dictionary[int, int] = {}
var _rooms: Dictionary[StringName, ServerRoom] = {}
var _next_id: int = 1
## sala -> quedas dela (ver [member ServerRoom.fallen]); dura mais que a sala.
var _fallen: Dictionary[StringName, Dictionary] = {}
var _local_only: bool = false
## Adianto (s) do relógio do mundo; só os testes mexem (debug_hour).
var _clock_offset: float = 0.0
var _accounts := ServerAccounts.new()
var _region := ServerRegion.new()
## Missões em andamento: nome da sala da missão -> missão.
var _missions: Dictionary[StringName, ServerMission] = {}
var _mission_serial: int = 0
## Os grupos sentados nas fogueiras das raids.
var _fires := ServerRaidFires.new()
## O último estado da região mandado aos jogadores (só manda quando muda).
var _region_sent: PackedByteArray = []
## Identidades conectadas agora (uma conta, uma conexão).
var _online: Dictionary[String, bool] = {}
var _idle: float = 0.0
var _auth := ServerAuth.new()
## Conexões que ainda não disseram quem são: conexão -> { since, tries, busy, key }.
var _pending: Dictionary[int, Dictionary] = {}
## Conexões que ainda nem disseram "olá": conexão -> quando chegou.
var _fresh: Dictionary[int, float] = {}
## Para o relatório: passos dados e a hora da última conta.
var _steps_seen: int = 0
var _steps_since: int = 0


## [param local_only]: servidor de desenvolvimento, só desta máquina. Além
## do login pelo Discord aceita a chave da máquina (robôs de teste), herda o
## progresso antigo e libera os atalhos do Pátio de Treino. O servidor de
## verdade só aceita Discord.
func start(port: int, local_only: bool) -> Error:
	_local_only = local_only
	_accounts.import_local_profile = local_only
	_region.load_saved()
	_region.event_ended.connect(_on_region_event_ended)
	_region.global_boss_fell.connect(_on_global_boss_fell)
	if discord_api != "":
		_auth.api = discord_api
	add_child(_auth)
	var peer := ENetMultiplayerPeer.new()
	if local_only:
		bind_ip = "127.0.0.1"
		quit_when_empty = true
	if bind_ip != "":
		peer.set_bind_ip(bind_ip)
	var error := peer.create_server(port, NetProtocol.MAX_PLAYERS)
	if error != OK:
		return error
	_api.root_path = get_path()
	# Sem repasse: por padrão a Godot avisa cada jogador das conexões dos
	# outros e deixa um mandar pacote direto para o outro por dentro do
	# servidor. Aqui todo pacote é entre o jogador e o servidor.
	_api.server_relay = false
	_api.multiplayer_peer = peer
	_api.peer_connected.connect(_on_peer_connected)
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
	_steps_seen += 1
	for player: ServerPlayer in _players.values():
		if player.room != null and is_instance_valid(player.hero) and player.hero.is_node_ready():
			_step_player(player, delta)
	if tick % NetProtocol.SNAPSHOT_EVERY == 0:
		for room: ServerRoom in _rooms.values():
			_send_snapshots(room)
	if tick % 15 == 0:
		_gather_missions()
		_check_finds()
		for player: ServerPlayer in _players.values():
			if player.profile_dirty:
				_send_profile(player)
	if tick % 60 == 0:
		_expire_ghosts()
		_expire_pending()
		_expire_missions()
		_tick_missions()
		# Fogueira com gente em volta não se desgasta (sugestão aceita pelo Italo).
		_region.works.held.clear()
		_bank_at_camps()
		if _camp_in_use():
			_region.works.held.append(WorkCatalog.FORWARD_FIRE)
		_region.advance(1.0)
		var packet := _region_packet()
		if packet != _region_sent:
			_region_sent = packet
			for player: ServerPlayer in _players.values():
				_send_packet(player.peer, packet)
	# A hora do mundo anda sozinha em cada jogo; isto só a mantém acertada.
	if tick % CLOCK_EVERY == 0:
		var clock := _clock_packet()
		for player: ServerPlayer in _players.values():
			_send_packet(player.peer, clock)
	if tick % 60 == 0 and _region.works.changed:
		_works_changed()
	if tick % 300 == 0:
		save_all()
	step_usec = lerpf(step_usec, float(Time.get_ticks_usec() - began), 0.05)
	if quit_when_empty:
		_idle = 0.0 if not _api.get_peers().is_empty() else _idle + delta
		if _idle > IDLE_QUIT:
			get_tree().quit()


# --- Conexões ----------------------------------------------------------------------

## Grava tudo o que mudou: contas (com o que cada um carrega na incursão),
## sessões de login e a região. Roda a cada 5 s e quando o servidor fecha.
func save_all() -> void:
	for player: ServerPlayer in _players.values():
		player.note_run()
	_accounts.flush()
	_auth.save()
	if _region.dirty or _region.works.dirty:
		_region.save()


## O servidor está fechando por conta própria (janela fechada, servidor local
## vazio): grava antes de sair. Um SIGTERM (systemd, kill) mata a Godot na
## hora, sem aviso; aí vale a gravação a cada 5 s (medido em 2026-12-11).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		if _api.multiplayer_peer != null:
			save_all()


## Chegou uma conexão. Ela ainda não é ninguém: tem [constant HELLO_PATIENCE]
## para dizer "olá", e quem não entrou não pode lotar o servidor.
func _on_peer_connected(peer: int) -> void:
	if _local_only:
		return
	var address := _address_of(peer)
	var same := 0
	for other: int in _fresh.keys() + _pending.keys():
		if _address_of(other) == address:
			same += 1
	if _fresh.size() + _pending.size() >= WAITING_MAX or same >= WAITING_PER_ADDRESS:
		(_api.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(peer)
		return
	_fresh[peer] = ServerRoom.now()


func _address_of(peer: int) -> String:
	var enet := _api.multiplayer_peer as ENetMultiplayerPeer
	var link := enet.get_peer(peer) if enet != null else null
	return link.get_remote_address() if link != null else ""


func _on_peer_disconnected(peer: int) -> void:
	_pending.erase(peer)
	_fresh.erase(peer)
	if not _peers.has(peer):
		return
	var player: ServerPlayer = _players[_peers[peer]]
	_peers.erase(peer)
	player.peer = 0
	# Caiu no meio do mundo: o herói fica na sala, parado e podendo apanhar,
	# por um tempo. Voltando a tempo, o jogador retoma de onde estava; fechar
	# o jogo não é um jeito de fugir da morte.
	if player.in_run and player.room != null:
		player.ghost_until = ServerRoom.now() + NetProtocol.RECONNECT_GRACE
		player.reset_inputs()
		return
	_drop(player)


## O jogador foi embora de vez: sai da sala, perde o que carregava e a conta é gravada.
func _drop(player: ServerPlayer) -> void:
	_leave_room(player)
	player.finish_run(false)
	_accounts.close(player.identity)
	_online.erase(player.identity)
	_players.erase(player.id)


## Quem caiu e não voltou a tempo vai embora de vez.
func _expire_ghosts() -> void:
	for player: ServerPlayer in _players.values():
		if player.peer == 0 and ServerRoom.now() >= player.ghost_until:
			_drop(player)


## O jogador desta identidade que caiu e ainda está sendo segurado, ou [code]null[/code].
func _ghost_of(identity: String) -> ServerPlayer:
	for player: ServerPlayer in _players.values():
		if player.peer == 0 and player.identity == identity:
			return player
	return null


func _on_packet(peer: int, packet: PackedByteArray) -> void:
	if packet.is_empty() or packet.size() > MAX_PACKET:
		return
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = packet
	var kind := buffer.get_u8()
	if kind == NetProtocol.HELLO:
		_on_hello(peer, buffer)
		return
	if kind == NetProtocol.LOGIN:
		_on_login(peer, buffer)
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
		NetProtocol.REQUEST:
			_on_request(player, buffer)


func _on_hello(peer: int, buffer: StreamPeerBuffer) -> void:
	# Um "olá" por conexão: repetir não zera as tentativas nem o prazo do login.
	if _peers.has(peer) or _pending.has(peer) or buffer.get_available_bytes() < 2:
		return
	_fresh.erase(peer)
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
	var hello: Dictionary = data
	var key := str(hello.get("key", ""))
	if key.length() < 16 or key.length() > 128:
		key = ""
	# Quem é: a sessão que o servidor deu depois de um login pelo Discord.
	var identity := _auth.identity_of(str(hello.get("session", "")))
	# Servidor de desenvolvimento: os robôs de teste entram pela chave da máquina.
	if identity == "" and _local_only and key != "" and bool(hello.get("device", false)):
		identity = "device:" + key
	if identity == "":
		_pending[peer] = {"since": ServerRoom.now(), "tries": 0, "busy": false, "key": key}
		_ask_login(peer, "")
		return
	_admit(peer, identity)


func _ask_login(peer: int, reason: String) -> void:
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(NetProtocol.AUTH_NEEDED)
	buffer.put_utf8_string(reason)
	_send(peer, buffer, true)


## O jogador voltou do navegador com o código do Discord: o servidor confere
## com o Discord de quem é e, dando certo, entrega uma sessão e deixa entrar.
func _on_login(peer: int, buffer: StreamPeerBuffer) -> void:
	if not _pending.has(peer) or _peers.has(peer):
		return
	var waiting := _pending[peer]
	if waiting["busy"]:
		return
	waiting["tries"] = int(waiting["tries"]) + 1
	if int(waiting["tries"]) > LOGIN_TRIES:
		_refuse(peer, "Tentativas demais. Abra o jogo de novo.")
		return
	var parsed: Variant = JSON.parse_string(buffer.get_utf8_string())
	if not parsed is Dictionary:
		return
	waiting["busy"] = true
	_auth.exchange(str((parsed as Dictionary).get("code", "")), str((parsed as Dictionary).get("verifier", "")),
		_on_login_checked.bind(peer))


func _on_login_checked(identity: String, reason: String, peer: int) -> void:
	# Pode ter ido embora enquanto o Discord respondia.
	if not _pending.has(peer):
		return
	_pending[peer]["busy"] = false
	if identity == "":
		_ask_login(peer, reason)
		return
	if _auth.is_banned(identity):
		_refuse(peer, "Esta conta está suspensa.")
		return
	# Servidor de desenvolvimento: o progresso que estava na chave da máquina
	# passa para a conta do Discord na primeira vez.
	var key := str(_pending[peer]["key"])
	if _local_only and key != "":
		_accounts.adopt("device:" + key, identity)
	var ok := StreamPeerBuffer.new()
	ok.put_u8(NetProtocol.AUTH_OK)
	ok.put_utf8_string(_auth.create_session(identity))
	_send(peer, ok, true)
	_admit(peer, identity)


## Recusa a conexão com um motivo e a derruba.
func _refuse(peer: int, reason: String) -> void:
	var reject := StreamPeerBuffer.new()
	reject.put_u8(NetProtocol.REJECT)
	reject.put_utf8_string(reason)
	_send(peer, reject, true)
	_pending.erase(peer)
	(_api.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(peer)


## Quem ficou tempo demais sem dizer quem é sai.
func _expire_pending() -> void:
	for peer: int in _fresh.keys():
		if ServerRoom.now() - _fresh[peer] > HELLO_PATIENCE:
			_fresh.erase(peer)
			(_api.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(peer)
	for peer: int in _pending.keys():
		if ServerRoom.now() - float(_pending[peer]["since"]) > LOGIN_PATIENCE:
			_refuse(peer, "O login demorou demais.")


## A conexão [param peer] é de [param identity]: entra no jogo.
func _admit(peer: int, identity: String) -> void:
	_pending.erase(peer)
	if _auth.is_banned(identity):
		_refuse(peer, "Esta conta está suspensa.")
		return
	var back := _ghost_of(identity)
	if back == null and not _local_only:
		# Uma conta, uma conexão: quem entra por último fica, a outra cai.
		back = _take_over(identity)
	if back != null:
		# Voltou a tempo: é o mesmo jogador, com o herói onde ficou.
		back.peer = peer
		back.ghost_until = 0.0
		back.resuming = true
		back.profile_dirty = true
		_peers[peer] = back.id
		_welcome(back)
		return
	var player := ServerPlayer.new()
	player.id = _next_id
	_next_id += 1
	player.peer = peer
	player.identity = identity
	# Servidor de desenvolvimento: segunda janela com a mesma conta vira outra
	# conta, para dar para testar dois jogadores num PC só.
	while _online.has(player.identity):
		player.identity += "+"
	_online[player.identity] = true
	player.account = _accounts.open(player.identity)
	# Sem apelido escolhido ainda, aparece com um provisório.
	player.nick = _clean_nick(str(player.account["nick"]), player.id)
	player.loadout = HeroLoadout.from_account(player.state())
	_players[player.id] = player
	_peers[peer] = player.id
	_welcome(player)


## A conta [param identity] já está conectada: derruba a conexão antiga. Se
## o herói estava no mundo, devolve o jogador para a conexão nova retomar;
## senão, tira-o de vez e devolve [code]null[/code].
func _take_over(identity: String) -> ServerPlayer:
	for player: ServerPlayer in _players.values():
		if player.identity != identity or player.peer == 0:
			continue
		var old := player.peer
		var reject := StreamPeerBuffer.new()
		reject.put_u8(NetProtocol.REJECT)
		reject.put_utf8_string("Sua conta entrou em outro lugar.")
		_send(old, reject, true)
		_peers.erase(old)
		player.peer = 0
		(_api.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(old)
		if player.in_run and player.room != null:
			player.reset_inputs()
			return player
		_drop(player)
		return null
	return null


func _welcome(player: ServerPlayer) -> void:
	var welcome := StreamPeerBuffer.new()
	welcome.put_u8(NetProtocol.WELCOME)
	welcome.put_u16(player.id)
	welcome.put_utf8_string(player.nick)
	welcome.put_u8(1 if str(player.account["nick"]) != "" else 0)
	# Sala em que o herói dele está esperando (vazio = nenhuma).
	welcome.put_utf8_string(String(player.room.room_id) if player.resuming and player.room != null else "")
	_send(player.peer, welcome, true)
	_send_profile(player)
	_send_packet(player.peer, _region_packet())
	_send_packet(player.peer, _clock_packet())
	_send_packet(player.peer, _board_packet())
	_send_packet(player.peer, _works_packet())


func _clean_nick(raw: String, id: int) -> String:
	var nick := raw.strip_edges().strip_escapes().left(NetProtocol.MAX_NICK)
	return nick if nick.length() >= 2 else "Viajante %d" % id


# --- Salas -------------------------------------------------------------------------

func _on_enter_room(player: ServerPlayer, buffer: StreamPeerBuffer) -> void:
	if buffer.get_available_bytes() < 2:
		return
	var serial := buffer.get_u8()
	var room_id := StringName(buffer.get_utf8_string())
	var exit_id := StringName(buffer.get_utf8_string())
	var resumed := player.resuming and player.room != null and player.room.room_id == room_id
	player.resuming = false
	if resumed:
		# Reconectou na mesma sala: o herói segue onde está, do jeito que está.
		player.room_serial = serial
		player.reset_inputs()
		_send_joined(player, player.room)
		return
	var called: ServerMission = _missions.get(player.pending_mission)
	var as_helper := player.pending_helper
	player.pending_mission = &""
	player.pending_helper = false
	var quest := player.mission
	if quest != null and not quest.done and room_id != WorldAtlas.REFUGE:
		# Em missão só se entra na sala em que o grupo está (quem leva o
		# grupo de uma para a outra é o servidor: [method _gather_missions]).
		if player.room != null and player.room.room_id != room_id:
			_leave_room(player)
		if room_id == quest.room.room_id and player.room != quest.room:
			_leave_room(player)
			_join_mission_room(player, quest, serial)
		elif player.room != quest.room:
			# Pediu uma sala que não é a do grupo (ele passou enquanto este viajava).
			_call_to_mission(player, quest, player.helper, true)
		return
	_leave_room(player)
	var from_fire := player.from_fire
	player.from_fire = false
	if called != null and called.open() and (not player.in_run or from_fire) and MissionRooms.has(room_id):
		_enter_mission(player, called, as_helper, serial, room_id)
		return
	if not _may_enter(player, room_id, exit_id):
		return
	if room_id == WorldAtlas.REFUGE:
		# Chegou andando e vivo: guarda o que trouxe. De outro jeito, perde.
		var walked_in := player.exit_taken != null and player.exit_taken.to_room == WorldAtlas.REFUGE \
			and not player.carry.is_empty()
		player.finish_run(walked_in)
		player.loadout = HeroLoadout.from_account(player.state())
	elif not player.in_run:
		player.begin_run(_bandages_for(false, player))
		player.loadout = HeroLoadout.from_account(player.state())
		player.loadout.supplies = player.run_supplies.duplicate()
	if room_id != WorldAtlas.REFUGE and player.state().explore(room_id):
		player.touch()
	if not _rooms.has(room_id):
		if not _fallen.has(room_id):
			_fallen[room_id] = {}
		var created := ServerRoom.new(room_id, _fallen[room_id])
		created.region = _region
		created.hero_fell.connect(_region.hero_fell)
		created.event.connect(_broadcast.bind(created))
		created.enemy_fell.connect(_reward.bind(created))
		created.feud_kill.connect(_region.feud_kill)
		add_child(created)
		_rooms[room_id] = created
	var room: ServerRoom = _rooms[room_id]
	player.room_serial = serial
	player.reset_inputs()
	room.add_player(player, exit_id)

	_send_joined(player, room)
	_announce(room, player)


func _send_joined(player: ServerPlayer, room: ServerRoom) -> void:
	var joined := StreamPeerBuffer.new()
	joined.put_u8(NetProtocol.ROOM_JOINED)
	joined.put_u8(player.room_serial)
	var others: Array[Dictionary] = []
	for other: ServerPlayer in room.players.values():
		if other != player:
			others.append(other.info())
	joined.put_utf8_string(JSON.stringify(others))
	joined.put_utf8_string(JSON.stringify(room.info()))
	_send(player.peer, joined, true)


## O jogador pode aparecer nesta sala? Ao Refúgio sempre se volta (é para
## onde vai quem morre). Às salas do mundo só se chega andando: pela
## passagem que liga a sala de onde ele acabou de sair a esta.
func _may_enter(player: ServerPlayer, room_id: StringName, exit_id: StringName) -> bool:
	if room_id == WorldAtlas.REFUGE:
		return true
	if room_id not in WorldAtlas.ROOMS:
		return false
	# A introdução começa sem passagem (o herói acorda na Pilha).
	if room_id == WorldAtlas.INTRO[0] and exit_id == &"":
		return true
	var taken := player.exit_taken
	if taken != null and not WorldKeys.has(player.state(), taken.requires):
		return false
	return taken != null and taken.to_room == room_id and taken.to_exit == exit_id


## Manda um acontecimento a todos da sala.
func _broadcast(packet: PackedByteArray, room: ServerRoom) -> void:
	for player: ServerPlayer in room.players.values():
		_send_packet(player.peer, packet)


## Avisa os outros da sala que [param player] chegou (ou trocou de ficha).
func _announce(room: ServerRoom, player: ServerPlayer) -> void:
	var message := StreamPeerBuffer.new()
	message.put_u8(NetProtocol.PLAYER_JOINED)
	message.put_utf8_string(JSON.stringify(player.info()))
	for other: ServerPlayer in room.players.values():
		if other != player:
			_send(other.peer, message, true)


func _leave_room(player: ServerPlayer) -> void:
	# Saiu da sala da fogueira: levanta do grupo em que estava.
	if _fires.leave(player.id):
		_board_changed()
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
	# A sala em que uma missão está agora fica: o grupo pode estar a caminho
	# dela. Quem a desfaz é [method _expire_missions].
	if room.quest != null:
		if room.players.is_empty() and (room.quest.room != room or not _missions.has(room.quest.key)):
			_rooms.erase(room.key)
			room.queue_free()
		_board_changed()
	elif room.players.is_empty():
		_rooms.erase(room.key)
		room.queue_free()


# --- Missões -----------------------------------------------------------------------

## Abre a raid [param data] (a primeira sala dela já de pé).
func _new_mission(data: MissionData) -> ServerMission:
	_mission_serial += 1
	var mission := ServerMission.new()
	mission.key = StringName("mission_%d" % _mission_serial)
	mission.data = data
	mission.created_at = ServerRoom.now()
	_open_stage(mission, 0)
	_missions[mission.key] = mission
	return mission


# --- Fogueiras das raids -----------------------------------------------------------

## Pedidos da fogueira: acender um grupo, sentar num, levantar e descer.
## Só vale para quem está vivo, na sala da fogueira daquela raid e fora de
## qualquer missão.
func _raid_request(player: ServerPlayer, ask: Dictionary) -> void:
	var what := str(ask.get("do", ""))
	if what == "raid_leave":
		if _fires.leave(player.id):
			_board_changed()
		return
	if player.room == null or player.mission != null or not is_instance_valid(player.hero) \
			or player.hero.health.is_dead:
		return
	match what:
		"raid_create":
			var data := MissionCatalog.find(StringName(str(ask.get("id", ""))))
			if _at_fire(player, data):
				_fires.create(data, player.id)
				_board_changed()
		"raid_join":
			var party := _fires.find(StringName(str(ask.get("key", "")))) if str(ask.get("key", "")) != "" \
				else _fires.first_open(player.room.room_id)
			if party != null and _at_fire(player, party.mission) and _fires.join(party.key, player.id):
				_board_changed()
		"raid_go":
			var party := _fires.party_of(player.id)
			if party != null and party.leader() == player.id and _at_fire(player, party.mission):
				_raid_go(party)


## [param player] está na fogueira da raid [param data] e já pode fazê-la
## (as raids vão em fila: cada uma pede a anterior cumprida).
func _at_fire(player: ServerPlayer, data: MissionData) -> bool:
	return data != null and data.fire_room != &"" and player.room.room_id == data.fire_room \
		and data.unlocked(player.state())


## O líder mandou descer: a raid nasce e quem ainda está sentado vai junto,
## com o que carrega (a fogueira não reabastece: isso é só no Refúgio).
func _raid_go(party: ServerRaidFires.Party) -> void:
	_fires.disband(party.key)
	var mission := _new_mission(party.mission)
	for member_id: int in party.members:
		var member: ServerPlayer = _players.get(member_id)
		if member == null or member.room == null or member.room.room_id != party.mission.fire_room:
			continue
		if not is_instance_valid(member.hero) or member.hero.health.is_dead:
			continue
		member.from_fire = true
		_call_to_mission(member, mission, false)
	_board_changed()


## Cria a sala de número [param stage] da missão e passa a missão para ela.
func _open_stage(mission: ServerMission, stage: int) -> void:
	var room := ServerRoom.new(mission.data.room_id(stage))
	room.key = StringName("%s/%d" % [mission.key, stage])
	room.mission = true
	room.quest = mission
	room.name = "Room_%s_%d" % [mission.key, stage]
	room.event.connect(_broadcast.bind(room))
	room.enemy_fell.connect(_mission_reward.bind(room))
	room.spawn_fell.connect(_mission_progress.bind(mission, room))
	add_child(room)
	_rooms[room.key] = room
	mission.room = room
	mission.stage = stage
	if room.ward != null:
		room.ward.fell.connect(_fail_mission.bind(mission))


## A cada poucos passos: nas salas já limpas, conta quem está na passagem
## da frente. Com todos os vivos do grupo nela, a sala seguinte nasce e
## todos são levados juntos. Quem caiu, ou perdeu a conexão, fica para trás.
func _gather_missions() -> void:
	for mission: ServerMission in _missions.values():
		if mission.done or mission.last_stage() or mission.room.layout == null or not mission.room.layout.gate_open:
			continue
		var count := mission.room.gate_count()
		if count != mission.at_gate:
			mission.at_gate = count
			_touch_mission(mission)
		if count.y > 0 and count.x >= count.y:
			_advance_mission(mission)


func _advance_mission(mission: ServerMission) -> void:
	var before := mission.room
	_open_stage(mission, mission.stage + 1)
	mission.at_gate = Vector2i.ZERO
	for player: ServerPlayer in before.players.values():
		if player.peer == 0 or not is_instance_valid(player.hero) or player.hero.health.is_dead:
			continue
		_call_to_mission(player, mission, player.helper, true)
	_board_changed()


## Teste ("debug_stage"): avança a missão sala a sala até a última.
func _advance_mission_to_last(mission: ServerMission) -> void:
	_open_stage(mission, mission.data.rooms - 1)
	mission.at_gate = Vector2i.ZERO
	for member: ServerPlayer in _players.values():
		if member.mission == mission and member.peer != 0:
			_call_to_mission(member, mission, member.helper, true)
	_board_changed()


## Diz ao jogo de [param player] para ir à sala em que a missão está; ele
## chega pelo pedido de entrada de sempre. [param moving]: ele já está na
## missão e só muda de sala (segue com a vida e as ataduras que tem).
func _call_to_mission(player: ServerPlayer, mission: ServerMission, helper: bool, moving: bool = false) -> void:
	if not moving:
		player.pending_mission = mission.key
		player.pending_helper = helper
	var go := StreamPeerBuffer.new()
	go.put_u8(NetProtocol.MISSION_GO)
	go.put_utf8_string(String(mission.data.id))
	go.put_utf8_string(String(mission.room.room_id))
	go.put_utf8_string(String(MissionRooms.ENTRY))
	go.put_u8(_bandages_for(helper))
	go.put_u8(1 if moving else 0)
	_send(player.peer, go, true)


## Ataduras de quem sai agora: as contadas da região (mais as dos panos
## achados), ou metade para quem responde a um Sinal de Socorro.
func _bandages_for(helper: bool, player: ServerPlayer = null) -> int:
	var carry := _region.bandage_carry() + (player.state().bandage_bonus() if player != null else 0)
	return ServerMission.helper_bandages(carry) if helper else carry


## Achados ([Finds]): quem passa por um que ainda não pegou, pega. Só no
## mundo aberto e vivo.
func _check_finds() -> void:
	for player: ServerPlayer in _players.values():
		if player.room == null or player.mission != null or player.room.layout == null \
				or player.room.layout.finds.is_empty() or not is_instance_valid(player.hero) \
				or player.hero.health.is_dead:
			continue
		var at := player.room.local_point(player.hero.global_position)
		for find: Dictionary in player.room.layout.finds:
			if player.state().has_found(find["id"]) or not Finds.reaches(at, find["at"]):
				continue
			player.state().mark_found(find["id"], find["kind"])
			if find["kind"] == Finds.ASH_POUCH:
				player.carried_ashes += Finds.ASHES
			player.touch()


## Chegou do Refúgio: começa a incursão e entra na sala em que a missão
## está. Se o grupo passou de sala enquanto ele vinha ([param asked] já não
## é a sala de agora), é chamado para a certa.
func _enter_mission(player: ServerPlayer, mission: ServerMission, helper: bool, serial: int, asked: StringName) -> void:
	# Da fogueira desce-se no meio da incursão, com o que se carrega; do
	# Refúgio (missão antiga, testes) começa-se uma nova.
	if not player.in_run:
		player.begin_run(_bandages_for(helper, player))
		player.loadout = HeroLoadout.from_account(player.state())
		player.loadout.supplies = player.run_supplies.duplicate()
		player.carry = {}
	player.mission = mission
	player.helper = helper
	if asked != mission.room.room_id:
		_call_to_mission(player, mission, helper, true)
		return
	_join_mission_room(player, mission, serial)


## Põe o herói na sala em que a missão está, pela chegada.
func _join_mission_room(player: ServerPlayer, mission: ServerMission, serial: int) -> void:
	player.room_serial = serial
	player.reset_inputs()
	mission.room.add_player(player, MissionRooms.ENTRY)
	_send_joined(player, mission.room)
	_announce(mission.room, player)
	# A defesa começa quando o primeiro do grupo pisa na última sala.
	if mission.last_stage() and mission.room.ward != null and mission.room.defence_clock < 0.0:
		mission.room.defence_clock = 0.0
	_touch_mission(mission)
	_board_changed()


## Um morador da missão caiu: experiência e cinzas como no mundo (a praga
## da região não muda: a missão é uma lembrança, não o mundo de agora).
func _mission_reward(xp: int, ashes: float, _is_boss: bool, _by: int, _faction: StringName, room: ServerRoom) -> void:
	for player: ServerPlayer in room.players.values():
		player.state().add_xp(player.loadout.hero_id, xp)
		var mult := 1.0
		if is_instance_valid(player.hero):
			mult += player.hero.stats.value(&"ash_mult")
		player.carried_ashes += ashes * mult
		player.touch()


## Um morador da sala [param room] caiu: confere se a passagem abre ou se
## a missão acabou.
func _mission_progress(_index: int, mission: ServerMission, room: ServerRoom) -> void:
	if mission.done or room != mission.room:
		return
	if mission.boss_down():
		_finish_mission(mission)
	elif mission.stage_cleared() and not mission.last_stage():
		room.open_gate()
	_touch_mission(mission)


## A cada segundo: o relógio das defesas em curso.
func _tick_missions() -> void:
	for mission: ServerMission in _missions.values():
		if mission.done or not mission.defending() or mission.room.defence_clock < 0.0:
			continue
		if mission.defence_held():
			mission.room.end_defence()
			_finish_mission(mission)
		else:
			_touch_mission(mission)


## Missão cumprida: quem está de pé guarda o que carrega, recebe o prêmio
## e é mandado de volta ao Refúgio.
func _finish_mission(mission: ServerMission) -> void:
	mission.done = true
	for player: ServerPlayer in mission.room.players.values():
		var alive := is_instance_valid(player.hero) and not player.hero.health.is_dead
		if alive:
			player.state().add_ashes(mission.data.ashes)
			player.state().add_xp(player.loadout.hero_id, mission.data.xp)
			player.state().complete_mission(mission.data.id)
			player.finish_run(true)
		_send_mission_end(player, mission, NetProtocol.MISSION_WON if alive else NetProtocol.MISSION_MISSED,
			mission.data.ashes if alive else 0)
	_board_changed()


## O que o grupo defendia caiu: a missão está perdida. Todos voltam ao
## Refúgio com as ataduras que sobraram, sem as cinzas de lá e sem prêmio.
func _fail_mission(mission: ServerMission) -> void:
	if mission.done:
		return
	mission.done = true
	mission.room.end_defence()
	for player: ServerPlayer in mission.room.players.values():
		if is_instance_valid(player.hero) and not player.hero.health.is_dead:
			player.carried_ashes = 0.0
			player.finish_run(true)
		_send_mission_end(player, mission, NetProtocol.MISSION_FAILED, 0)
	_board_changed()


func _send_mission_end(player: ServerPlayer, mission: ServerMission, outcome: int, ashes: int) -> void:
	var end := StreamPeerBuffer.new()
	end.put_u8(NetProtocol.MISSION_END)
	end.put_u8(outcome)
	end.put_utf8_string(String(mission.data.id))
	end.put_u16(ashes)
	_send(player.peer, end, true)


## Abandona a missão com vida: volta ao Refúgio com as ataduras que
## sobraram, mas sem as cinzas juntadas lá e sem prêmio. A missão segue
## para quem ficou.
func _leave_mission(player: ServerPlayer) -> void:
	var mission := player.mission
	if mission == null or mission.done or player.room == null or player.room.quest != mission:
		return
	if not is_instance_valid(player.hero) or player.hero.health.is_dead:
		return
	player.carried_ashes = 0.0
	player.finish_run(true)
	_send_mission_end(player, mission, NetProtocol.MISSION_ABANDONED, 0)


func _touch_mission(mission: ServerMission) -> void:
	for player: ServerPlayer in _players.values():
		if player.mission == mission:
			player.profile_dirty = true


## Quantos jogadores estão nesta missão (em qualquer sala dela) ou a caminho.
func _mission_members(mission: ServerMission) -> int:
	var count := 0
	for player: ServerPlayer in _players.values():
		if player.mission == mission or player.pending_mission == mission.key:
			count += 1
	return count


## Missão sem ninguém é desfeita: na hora se o grupo saiu dela (morreu,
## abandonou, cumpriu), e depois de [constant ServerMission.EMPTY_PATIENCE]
## se quem foi chamado nunca chegou (o jogo fechou no caminho).
func _expire_missions() -> void:
	for key: StringName in _missions.keys():
		var mission := _missions[key]
		var inside := 0
		for player: ServerPlayer in _players.values():
			if player.mission == mission:
				inside += 1
		if inside > 0:
			mission.empty_since = 0.0
			continue
		if mission.empty_since == 0.0:
			mission.empty_since = ServerRoom.now()
		var waiting := _mission_members(mission) > 0
		if waiting and ServerRoom.now() - mission.empty_since < ServerMission.EMPTY_PATIENCE:
			continue
		_missions.erase(key)
		for room_key: StringName in _rooms.keys():
			if _rooms[room_key].quest == mission and _rooms[room_key].players.is_empty():
				_rooms[room_key].queue_free()
				_rooms.erase(room_key)
		_board_changed()


## As fogueiras das raids: os grupos sentados, para quem está perto delas
## escolher onde sentar.
func _board_packet() -> PackedByteArray:
	var entries: Array[Dictionary] = []
	for party: ServerRaidFires.Party in _fires.all():
		var nicks: Array[String] = []
		for member_id: int in party.members:
			var member: ServerPlayer = _players.get(member_id)
			nicks.append(member.nick if member != null else "?")
		entries.append({"key": String(party.key), "mission": String(party.mission.id),
			"room": String(party.mission.fire_room), "leader": party.leader(), "members": party.members,
			"nicks": nicks})
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(NetProtocol.RAID_BOARD)
	buffer.put_utf8_string(JSON.stringify(entries))
	return buffer.data_array


func _board_changed() -> void:
	var packet := _board_packet()
	for player: ServerPlayer in _players.values():
		_send_packet(player.peer, packet)


# --- Obras -------------------------------------------------------------------------

## Doa cinzas guardadas a uma obra da região. Só do Refúgio.
func _give_to_work(player: ServerPlayer, work_id: StringName, amount: int) -> void:
	var wanted := mini(amount, player.state().ashes)
	var accepted := _region.works.give(work_id, wanted)
	if accepted > 0 and player.state().spend(accepted):
		player.state().give_to_works(accepted)
		_works_changed()


# --- Acampamento (fogueira no meio do mapa) -------------------------------------------

## O jogador está numa sala de acampamento do mundo (não em missão).
func _at_camp(player: ServerPlayer) -> bool:
	return player.room != null and player.room.layout != null and player.mission == null \
			and not player.room.layout.camp_fire.is_empty()


## Há alguém vivo em alguma sala de acampamento.
func _camp_in_use() -> bool:
	for player: ServerPlayer in _players.values():
		if player.peer != 0 and _at_camp(player):
			return true
	return false


## Quem está num acampamento de fogueira acesa guarda o que carrega, como
## quem chega ao Refúgio (decisão do Italo, 2026-12-09): as cinzas vão para
## a conta e deixam de se perder na morte. A incursão continua (as ataduras
## ficam com a pessoa).
func _bank_at_camps() -> void:
	if not _region.works.is_active(WorkCatalog.FORWARD_FIRE):
		return
	for player: ServerPlayer in _players.values():
		if player.peer == 0 or not _at_camp(player) or not player.in_run or floori(player.carried_ashes) <= 0:
			continue
		if not is_instance_valid(player.hero) or player.hero.health.is_dead:
			continue
		var kept := floori(player.carried_ashes)
		player.state().add_ashes(kept)
		player.carried_ashes -= kept
		player.touch()
		_send_profile(player)


## Pedidos de quem está junto da fogueira do acampamento. Juntar lenha
## (doar cinzas guardadas) vale sempre; o resto só com ela acesa: descansar
## cura a vida toda, as ataduras saem do estoque da própria pessoa até o
## limite de carga, e a ficha (herói, arma, árvore, equipamento) pode mudar
## como no Refúgio. As cinzas carregadas são guardadas só por estar ali
## ([method _bank_at_camps]). Não é ponto de renascer.
func _camp_request(player: ServerPlayer, ask: Dictionary, hero_id: StringName) -> void:
	var state := player.state()
	var what := str(ask.get("do", ""))
	if what == "work_give":
		_give_to_work(player, WorkCatalog.FORWARD_FIRE, int(ask.get("amount", 0)))
		return
	if not _region.works.is_active(WorkCatalog.FORWARD_FIRE):
		return
	var hero := player.hero
	var alive := is_instance_valid(hero) and not hero.health.is_dead
	match what:
		"camp_rest":
			if alive and hero.health.current_health < hero.health.max_health:
				player.room.rest_player(player)
		"camp_bandages":
			var room_left := maxi(_region.bandage_carry() - player.bandages, 0)
			if alive and player.in_run and room_left > 0:
				player.bandages += state.take_supply(SupplyCatalog.BANDAGE, room_left)
				player.touch()
		"hero":
			state.select_hero(hero_id)
		"class":
			state.select_class(hero_id, StringName(str(ask.get("class", ""))))
		"buy":
			state.buy(HeroRoster.find(hero_id).id, AccountState.find_node(hero_id, StringName(str(ask.get("node", "")))))
		"respec":
			state.respec(HeroRoster.find(hero_id).id)
		"equip":
			state.equip(HeroRoster.find(hero_id).id, StringName(str(ask.get("item", ""))))
		"unequip":
			state.unequip(HeroRoster.find(hero_id).id, clampi(int(ask.get("slot", 0)), 0, GearData.Slot.size() - 1))


func _works_packet() -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(NetProtocol.WORKS)
	buffer.put_utf8_string(JSON.stringify(_region.works.summary()))
	return buffer.data_array


func _works_changed() -> void:
	_region.works.changed = false
	var packet := _works_packet()
	for player: ServerPlayer in _players.values():
		_send_packet(player.peer, packet)


# --- Espólio da região limpa -------------------------------------------------------

## O espólio de [param player], como viaja: se já pode apoiar, se apoia,
## se a região está limpa agora e quantos minutos limpos faltam.
func _spoil_state(player: ServerPlayer) -> Dictionary:
	var state := player.state()
	var supporting := state.support_region == String(MissionCatalog.REGION)
	return {
		"eligible": state.cleared_missions(), "supporting": supporting,
		"clean": _region.band() == ServerRegion.Band.CONTAINED,
		"minutes": ceili(_region.spoil_left(state.spoil_mark) / 60.0) if supporting else 0,
	}


## Marca a região como a que o jogador apoia (só uma por vez, e só quem
## já cumpriu todas as missões dela). O relógio do espólio começa agora.
func _support_region(player: ServerPlayer, region_id: StringName) -> void:
	var state := player.state()
	if region_id != MissionCatalog.REGION or not state.cleared_missions() or state.support_region == String(region_id):
		return
	state.support_region = String(region_id)
	state.spoil_mark = _region.clean_seconds


## Recolhe o pacote, se está pronto. Só então o próximo começa a contar.
func _collect_spoil(player: ServerPlayer) -> void:
	var state := player.state()
	if state.support_region != String(MissionCatalog.REGION) or _region.spoil_left(state.spoil_mark) > 0.0:
		return
	state.add_ashes(ServerRegion.SPOIL_ASHES)
	state.return_supply(SupplyCatalog.BANDAGE, mini(ServerRegion.SPOIL_BANDAGES,
		SupplyCatalog.BANDAGE_STOCK - state.supply_count(SupplyCatalog.BANDAGE)))
	state.spoil_mark = _region.clean_seconds


# --- Conta -------------------------------------------------------------------------

## Um morador caiu: experiência na conta e cinzas na bolsa de quem está na sala.
func _reward(xp: int, ashes: float, is_boss: bool, by: int, faction: StringName, room: ServerRoom) -> void:
	_region.enemy_fell(is_boss, _players[by].identity if _players.has(by) else "", faction)
	if is_boss:
		_region.boss_fell(room.room_id, _players[by].nick if _players.has(by) else "")
	for player: ServerPlayer in room.players.values():
		player.state().add_xp(player.loadout.hero_id, xp)
		var mult := 1.0
		if is_instance_valid(player.hero):
			mult += player.hero.stats.value(&"ash_mult")
		player.carried_ashes += ashes * mult * _region.ash_factor()
		player.touch()


## Um evento de região acabou. Vencido, paga o prêmio a quem ajudou e está
## online: direto nas cinzas guardadas, que morte nenhuma leva.
func _on_region_event_ended(kind: ServerRegion.Event, won: bool, helpers: Dictionary) -> void:
	if not won:
		return
	for player: ServerPlayer in _players.values():
		if helpers.has(player.identity):
			player.state().add_ashes(_region.event_prize(kind))
			player.touch()


## O chefe global caiu: paga quem o feriu e está online, nas cinzas guardadas.
func _on_global_boss_fell(hitters: Dictionary, _by: String) -> void:
	for player: ServerPlayer in _players.values():
		if hitters.has(player.identity):
			player.state().add_ashes(ServerRegion.BOSS_ASHES)
			player.touch()


## Pedido do jogador sobre a própria conta. As regras são as do
## [AccountState]; pedido que não cabe é ignorado, e a resposta é sempre a
## conta como ficou. Só vale no Refúgio (é lá que ficam a santa e a Coletora).
func _on_request(player: ServerPlayer, buffer: StreamPeerBuffer) -> void:
	var parsed: Variant = JSON.parse_string(buffer.get_utf8_string())
	if not parsed is Dictionary:
		return
	var ask: Dictionary = parsed
	# Pedido demais de uma vez: ignora, mas manda a ficha de novo depois,
	# para a tela do jogador não ficar mostrando o que não aconteceu.
	if not player.may_ask(ServerRoom.now(), ASK_BURST, ASK_RATE):
		player.profile_dirty = true
		return
	var state := player.state()
	var hero_id := StringName(str(ask.get("hero", "")))
	if str(ask.get("do", "")).begins_with("raid_"):
		_raid_request(player, ask)
	if str(ask.get("do", "")) == "debug_warp" and _local_only:
		# Teste: deixa entrar direto numa sala do mundo, como se tivesse vindo andando.
		var warp := StringName(str(ask.get("room", "")))
		if warp in WorldAtlas.ROOMS:
			var layout := WorldAtlas.build(warp)
			_leave_room(player)
			player.exit_taken = RoomExit.new()
			player.exit_taken.to_room = warp
			player.exit_taken.to_exit = layout.exits.keys()[0]
	if str(ask.get("do", "")) == "debug_stage" and _local_only and player.mission != null:
		# Teste: o grupo pula direto para a última sala da missão (o chefe).
		# Com "boss_hp" (fração), o chefe começa com essa vida.
		var quest := player.mission
		if not quest.last_stage():
			_advance_mission_to_last(quest)
		var hp := float(ask.get("boss_hp", 0.0))
		if hp > 0.0 and quest.room != null:
			for enemy: Enemy in quest.room.enemies.values():
				if is_instance_valid(enemy) and (enemy.rage_move != null or enemy.lurk_range > 0.0):
					enemy.health.current_health = maxi(roundi(enemy.health.max_health * hp), 1)
	if str(ask.get("do", "")) == "debug_god" and _local_only:
		# Modo Deus (teste): vale em qualquer sala, mas só no servidor desta máquina.
		player.god_mode = bool(ask.get("on", false))
		if is_instance_valid(player.hero):
			player.hero.set_god_mode(player.god_mode)
	if str(ask.get("do", "")) == "debug_home" and _local_only:
		# Voltar ao Refúgio (teste): guarda o que carrega, como quem chega andando.
		# O cliente pede a sala do Refúgio logo depois.
		var alive := is_instance_valid(player.hero) and not player.hero.health.is_dead
		if alive and player.mission == null and player.in_run:
			player.finish_run(true)
		player.exit_taken = null
	if str(ask.get("do", "")) == "skip_intro" and player.room != null and player.room.layout != null \
			and player.room.layout.id in WorldAtlas.INTRO:
		# Pular a introdução (menu do Esc): vai direto ao Refúgio, como quem
		# chega andando pelo portão. O cliente pede a sala do Refúgio logo depois.
		if player.in_run:
			player.finish_run(true)
		player.exit_taken = null
	if str(ask.get("do", "")) == "mission_leave":
		_leave_mission(player)
	if _at_camp(player):
		_camp_request(player, ask, hero_id)
	# A ficha só muda no Refúgio. "Entre salas" (já saiu de uma, ainda não
	# entrou na outra) no meio de uma incursão não é o Refúgio.
	var at_refuge := player.room.layout == null if player.room != null else not player.in_run
	if at_refuge:
		match str(ask.get("do", "")):
			"region_support":
				_support_region(player, StringName(str(ask.get("id", ""))))
			"spoil_collect":
				_collect_spoil(player)
			"debug_clean":
				if _local_only:
					_region.clean_seconds += clampf(float(ask.get("seconds", 0.0)), 0.0, 1.0e6)
			"debug_missions":
				if _local_only:
					for mission: MissionData in MissionCatalog.all():
						state.complete_mission(mission.id)
			"work_give":
				_give_to_work(player, StringName(str(ask.get("id", ""))), int(ask.get("amount", 0)))
			"hero":
				state.select_hero(hero_id)
			"class":
				state.select_class(hero_id, StringName(str(ask.get("class", ""))))
			"buy":
				state.buy(HeroRoster.find(hero_id).id, AccountState.find_node(hero_id, StringName(str(ask.get("node", "")))))
			"respec":
				state.respec(HeroRoster.find(hero_id).id)
			"supply":
				state.buy_supply(SupplyCatalog.find(StringName(str(ask.get("id", "")))))
			# Trocar de equipamento só no Refúgio: o herói oficial é refeito logo abaixo.
			"equip":
				state.equip(HeroRoster.find(hero_id).id, StringName(str(ask.get("item", ""))))
			"unequip":
				state.unequip(HeroRoster.find(hero_id).id, clampi(int(ask.get("slot", 0)), 0, GearData.Slot.size() - 1))
			"debug_gear":
				if _local_only:
					for gear_id: StringName in GearCatalog.TEST_PIECES:
						state.add_gear(gear_id)
			"nick":
				var wanted := _clean_nick(str(ask.get("nick", "")), 0)
				if wanted != _clean_nick("", 0):
					player.nick = wanted
					player.account["nick"] = wanted
					if player.room != null:
						_announce(player.room, player)
			# Atalhos do Pátio de Treino: só no servidor da própria máquina.
			"debug_level":
				if _local_only:
					state.set_level(HeroRoster.find(hero_id).id, int(ask.get("level", 1)))
			"debug_ashes":
				if _local_only:
					state.add_ashes(clampi(int(ask.get("amount", 0)), 0, 100000))
			"debug_event":
				if _local_only:
					_region.start_event(clampi(int(ask.get("kind", 0)), 0, ServerRegion.Event.size() - 1) as ServerRegion.Event)
			"debug_hour":
				if _local_only:
					# Acerta o relógio do mundo para esta hora (0 a 24).
					var wanted_hour := clampf(float(ask.get("value", DayCycle.NOON)), 0.0, 24.0)
					_clock_offset += (wanted_hour - _world_hour()) / 24.0 * DayCycle.CYCLE_SECONDS
					for other: ServerPlayer in _players.values():
						_send_packet(other.peer, _clock_packet())
			"debug_boss":
				if _local_only:
					_region.wake_boss()
			"debug_plague":
				if _local_only:
					_region.change(clampf(float(ask.get("value", 50.0)), 0.0, 100.0) - _region.plague)
			"debug_reset":
				if _local_only:
					state.progress.erase(String(HeroRoster.find(hero_id).id))
	player.touch()
	_send_profile(player)
	# A ficha mudou (herói, classe, árvore): refaz o herói oficial no Refúgio.
	var fresh := HeroLoadout.from_account(state)
	var at_fire := _at_camp(player) and _region.works.is_active(WorkCatalog.FORWARD_FIRE)
	if JSON.stringify(fresh.to_dict()) != JSON.stringify(player.loadout.to_dict()) and (not player.in_run or at_fire):
		player.loadout = fresh
		if player.room != null:
			player.room.respawn_player(player)
			_announce(player.room, player)


## A hora do mundo agora (0 a 24). Sai do relógio da máquina do servidor:
## não precisa ser gravada e continua certa depois de um reinício.
func _world_hour() -> float:
	return DayCycle.hour_at(Time.get_unix_time_from_system(), _clock_offset)


func _clock_packet() -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(NetProtocol.CLOCK)
	buffer.put_float(_world_hour())
	return buffer.data_array


## O estado da região como viaja: praga, faixa, tipo de trava e quanto falta dela.
func _region_packet() -> PackedByteArray:
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(NetProtocol.REGION)
	buffer.put_u8(roundi(_region.plague))
	buffer.put_u8(_region.band())
	buffer.put_u8(_region.lock if _region.lock_left() > 0.0 else ServerRegion.Lock.NONE)
	# Em minutos: só muda o pacote (e só é reenviado) uma vez por minuto.
	buffer.put_u16(ceili(_region.lock_left() / 60.0))
	# O evento em curso (o relógio dele muda o pacote a cada segundo) e o último que acabou.
	buffer.put_u8(_region.event)
	buffer.put_u16(ceili(_region.event_left()))
	buffer.put_u16(mini(_region.event_progress, 65535))
	buffer.put_u16(_region.event_goal())
	buffer.put_u8(_region.last_event)
	buffer.put_u8(1 if _region.last_event_won else 0)
	# O chefe global: desperto e quanto de vida lhe resta (%).
	buffer.put_u8(1 if _region.boss_awake else 0)
	buffer.put_u8(ceili(100.0 * _region.boss_health / ServerRegion.BOSS_HEALTH) if _region.boss_awake else 0)
	return buffer.data_array


func _send_profile(player: ServerPlayer) -> void:
	player.profile_dirty = false
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(NetProtocol.PROFILE)
	var profile := player.profile_dict()
	profile["spoil"] = _spoil_state(player)
	buffer.put_utf8_string(JSON.stringify(profile))
	_send(player.peer, buffer, true)


# --- Entrada e simulação -----------------------------------------------------------

func _on_input(player: ServerPlayer, buffer: StreamPeerBuffer) -> void:
	if buffer.get_available_bytes() < 10:
		return
	var serial := buffer.get_u8()
	var echo := buffer.get_u32()
	var newest := buffer.get_u32()
	var count := mini(buffer.get_u8(), NetProtocol.INPUT_REDUNDANCY)
	if serial != player.room_serial or buffer.get_available_bytes() < count * 4:
		return
	# O cliente devolve o último passo do servidor que viu: mede a ida e volta.
	player.rtt_ticks = lerpf(player.rtt_ticks, clampf(float(tick - echo), 0.0, 60.0), 0.1)
	for index: int in count:
		var client_tick := newest - (count - 1 - index)
		var packed := buffer.get_u32()
		if client_tick >= player.next_tick and not player.inputs.has(client_tick):
			player.inputs[client_tick] = packed


## Um passo do herói oficial. O servidor usa exatamente uma entrada por
## passo, na ordem; entrada que falta repete a anterior, entrada demais é
## descartada. É o que impede "acelerar o tempo" mandando pacotes a mais.
func _step_player(player: ServerPlayer, delta: float) -> void:
	# Sem conexão (segurado na sala): o herói fica parado, mas o tempo dele corre.
	if player.peer == 0:
		player.hero.tick(HeroInput.new(), delta)
		return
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
		player.guessed = 0
	elif player.guessed < INPUT_GUESS_MAX:
		# A entrada deste passo atrasou: repete a anterior, mas CONTA o passo
		# (o cliente também já deu este passo). Se ela chegar depois, é
		# descartada. Sem contar, o herói oficial dava um passo a mais e o
		# cliente era corrigido para frente e para trás (tranquinho).
		player.ack = player.next_tick
		player.next_tick += 1
		player.guessed += 1
	var input := HeroInput.unpack(player.last_input)
	if input.held(HeroInput.ITEM) and not player.item_held:
		player.room.use_bandage(player)
	player.item_held = input.held(HeroInput.ITEM)
	player.hero.tick(input, delta)


# --- Retratos ----------------------------------------------------------------------

func _send_snapshots(room: ServerRoom) -> void:
	# Os inimigos são os mesmos para todos da sala: monta uma vez só.
	var enemy_part := StreamPeerBuffer.new()
	enemy_part.put_u8(room.enemies.size())
	for index: int in room.enemies:
		var enemy := room.enemies[index]
		var animation: Vector2i = room.enemy_animation.get(index, Vector2i.ZERO)
		enemy_part.put_u8(index)
		enemy_part.put_16(clampi(roundi(enemy.global_position.x * NetProtocol.POSITION_SCALE), -32768, 32767))
		enemy_part.put_16(clampi(roundi(enemy.global_position.y * NetProtocol.POSITION_SCALE), -32768, 32767))
		enemy_part.put_u8(animation.x)
		enemy_part.put_u8(animation.y)
		enemy_part.put_u8((1 if enemy.facing.x > 0.0 else 0) | (2 if enemy.alerted else 0))
		enemy_part.put_u16(enemy.health.current_health)
		enemy_part.put_u8(clampi(roundi(enemy.windup_progress * 255.0), 0, 255))
		enemy_part.put_8(clampi(roundi(enemy.spit_aim.x / NetProtocol.SPIT_AIM_STEP), -127, 127))
		enemy_part.put_8(clampi(roundi(enemy.spit_aim.y / NetProtocol.SPIT_AIM_STEP), -127, 127))
	var enemies := enemy_part.data_array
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
		# Recurso próprio (Brasa do Aurélio): quem soma é o servidor, como a mana.
		buffer.put_u8(roundi(hero.signature.charge * 50.0))
		# Os outros vão resumidos: posição, animação e lado.
		var others := room.players.size() - 1
		buffer.put_u8(others)
		for other: ServerPlayer in room.players.values():
			if other == player:
				continue
			var at := other.hero.drawn_position() if is_instance_valid(other.hero) else Vector2.ZERO
			buffer.put_u16(other.id)
			buffer.put_16(clampi(roundi(at.x * NetProtocol.POSITION_SCALE), -32768, 32767))
			buffer.put_16(clampi(roundi(at.y * NetProtocol.POSITION_SCALE), -32768, 32767))
			buffer.put_u16(other.animation)
			buffer.put_u8(other.animation_serial)
			buffer.put_u8(_flags(other.hero) if is_instance_valid(other.hero) else 0)
		buffer.put_data(enemies)
		_send(player.peer, buffer, false)


func _flags(hero: Hero) -> int:
	return (1 if hero.facing.x > 0.0 else 0) | (2 if hero.grounded else 0) | (4 if hero.blade_ablaze() else 0)


## Pacote pronto, confiável. Jogador sem conexão (segurado na sala) não recebe nada.
func _send_packet(peer: int, packet: PackedByteArray) -> void:
	if peer > 0:
		_api.send_bytes(packet, peer, MultiplayerPeer.TRANSFER_MODE_RELIABLE, 0)


func _send(peer: int, buffer: StreamPeerBuffer, reliable: bool) -> void:
	# Conexão 0 seria "para todos": jogador segurado na sala não tem conexão.
	if peer <= 0:
		return
	var mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	_api.send_bytes(buffer.data_array, peer, mode, 0)


## Uma linha de saúde do servidor, impressa a cada 10 s. "passos/s" é o
## ritmo de verdade do servidor inteiro (salas, inimigos, física); o "custo"
## é só a parte desta classe (rede e retratos).
func report() -> String:
	var now := Time.get_ticks_msec()
	var rate := 60.0
	if _steps_since > 0 and now > _steps_since:
		rate = _steps_seen * 1000.0 / float(now - _steps_since)
	_steps_seen = 0
	_steps_since = now
	var line := "passo %d | jogadores %d | salas %d | sem login %d | %.1f passos/s | custo da rede %.3f ms" % [
		tick, _players.size(), _rooms.size(), _fresh.size() + _pending.size(), rate, step_usec / 1000.0]
	return line + (" | ATRASADO" if rate < STEPS_LATE else "")
