extends Node
## Autoload [code]Net[/code]: a ponta do cliente da rede.
##
## Conecta ao servidor (de fora, com [code]--connect=ENDEREÇO[/code], ou um
## servidor embutido só desta máquina) e, enquanto o herói está numa sala
## do servidor:
## - manda a entrada de cada passo, nunca posição nem dano;
## - PREVÊ o próprio herói na hora, com as mesmas regras do servidor;
## - CORRIGE quando o retrato oficial discorda: volta ao passo conferido,
##   aplica o que o servidor disse e refaz as entradas seguintes;
## - mostra os outros jogadores da sala ([RemoteHeroes]).
##
## Sem servidor ao alcance o jogo segue local, como sempre foi.
## Com [code]--server[/code] este nó vira só o servidor, sem cena de jogo.
##
## Ver docs/04_Sistemas/Arquitetura Online.md.

signal status_changed

enum Status { OFFLINE, CONNECTING, ONLINE }

## Quanto o servidor e a predição podem discordar (px) sem contar como erro.
const POSITION_TOLERANCE := 1.5
## Erro até este tamanho (px) é desfeito aos poucos na tela; acima, pula de vez.
const SMOOTH_LIMIT := 48.0
const CONNECT_TIMEOUT := 4.0
const HISTORY := 180
## Estados em que dá para pôr o herói à força quando o servidor discorda.
const FORCIBLE: Array[StringName] = [&"Idle", &"Move", &"Air", &"Hurt", &"Dead"]

var status: Status = Status.OFFLINE
var my_id: int = 0
var nick: String = ""
## Mensagem do servidor ao recusar a conexão (versão diferente).
var reject_reason: String = ""
## Correções feitas desde que o jogo abriu (para medir a predição).
var corrections: int = 0
var server: NetServer
## Teste: o herói anda sozinho em vez de ler o teclado.
var bot: bool = false

var _api := SceneMultiplayer.new()
var _connect_left: float = 0.0
var _remote := RemoteHeroes.new()

## Herói e sala em que o jogador está agora (vazio = fora das salas do servidor).
var _hero: Hero
var _room_id: StringName = &""
var _arrival: int = 0
var _room_serial: int = 0
## O servidor confirmou a entrada: a partir daqui o herói é dele.
var _joined: bool = false
var _tick: int = 0
## passo -> entrada empacotada / momento do herói depois dela.
var _inputs: Dictionary[int, int] = {}
var _moments: Dictionary[int, Dictionary] = {}
var _server_tick: int = 0
var _ticks_since_snapshot: int = 0
var _sent_loadout: String = ""
var _label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var options := _arguments()
	bot = options.has("net-bot")
	if options.has("net-probe"):
		var probe: Node = (load("res://tools/tests/net_probe.gd") as GDScript).new()
		add_child(probe)
		probe.call(&"setup", float(options["net-probe"]))
	var port := int(options.get("port", str(NetProtocol.PORT)))
	if options.has("server") or OS.has_feature("dedicated_server"):
		_run_dedicated(port)
		return
	add_child(_remote)
	_build_label()
	var host := str(options.get("connect", ""))
	if host == "":
		# Ninguém indicou servidor: sobe um só desta máquina e conecta nele.
		server = NetServer.new()
		add_child(server)
		if server.start(port, true) != OK:
			# Porta ocupada: já há outro jogo aberto nesta máquina servindo. Entra nele.
			server.queue_free()
			server = null
		host = "127.0.0.1"
	_connect_to(host, port)
	Profile.changed.connect(_on_loadout_changed)
	HeroProgress.tree_changed.connect(func(_hero_id: StringName) -> void: _on_loadout_changed())


func _run_dedicated(port: int) -> void:
	server = NetServer.new()
	add_child(server)
	var error := server.start(port, false)
	if error != OK:
		push_error("Servidor não subiu na porta %d: %s" % [port, error_string(error)])
		get_tree().quit(1)
		return
	print("Servidor do Blightborn na porta %d (UDP), versão de rede %d." % [port, NetProtocol.VERSION])
	# Servidor não tem cena de jogo.
	get_tree().unload_current_scene.call_deferred()
	var timer := Timer.new()
	timer.wait_time = 10.0
	timer.autostart = true
	timer.timeout.connect(func() -> void: print(server.report()))
	add_child(timer)


func _connect_to(host: String, port: int) -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(host, port) != OK:
		return
	_api.root_path = get_path()
	_api.multiplayer_peer = peer
	_api.connected_to_server.connect(_on_connected)
	_api.server_disconnected.connect(_go_offline)
	_api.connection_failed.connect(_go_offline)
	_api.peer_packet.connect(_on_packet)
	status = Status.CONNECTING
	_connect_left = CONNECT_TIMEOUT
	_refresh_label()


# --- O que as cenas chamam -----------------------------------------------------------

## O herói [param hero] entrou na sala [param room_id] (hoje só o Refúgio).
## Enquanto o servidor não confirma, e sempre que não há servidor, o herói
## segue local.
func enter_room(room_id: StringName, hero: Hero, arrival: int = NetProtocol.ARRIVE_START) -> void:
	leave_room()
	_hero = hero
	_room_id = room_id
	_arrival = arrival
	_remote.attach(hero.get_parent())
	hero.tree_exiting.connect(leave_room, CONNECT_ONE_SHOT)
	if status == Status.ONLINE:
		_send_enter()


## O herói saiu da sala (trocou de cena).
func leave_room() -> void:
	if _hero == null:
		return
	if is_instance_valid(_hero):
		_hero.local_control = true
		if _hero.tree_exiting.is_connected(leave_room):
			_hero.tree_exiting.disconnect(leave_room)
	_hero = null
	_room_id = &""
	_remote.clear()
	if _joined and status == Status.ONLINE:
		var buffer := StreamPeerBuffer.new()
		buffer.put_u8(NetProtocol.LEAVE_ROOM)
		_send(buffer, true)
	_joined = false
	_refresh_label()


## Há outros jogadores na sala agora.
func others_in_room() -> int:
	return _remote.count()


# --- Passo de física -----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if status == Status.OFFLINE or _api.multiplayer_peer == null:
		return
	_api.poll()
	if status == Status.CONNECTING:
		_connect_left -= delta
		if _connect_left <= 0.0:
			_go_offline()
		return
	if not _joined or not is_instance_valid(_hero) or not _hero.is_node_ready():
		return
	# O mundo online não para: com menu, diálogo ou pausa aberta o herói
	# segue existindo, só que sem ninguém apertando nada.
	var input := HeroInput.new()
	if _hero.can_process() and not get_tree().paused:
		input = _bot_input() if bot else HeroInput.from_device()
	_tick += 1
	_inputs[_tick] = input.pack()
	_hero.tick(input, delta)
	_moments[_tick] = _hero.save_state()
	_inputs.erase(_tick - HISTORY)
	_moments.erase(_tick - HISTORY)
	_ticks_since_snapshot += 1
	_send_input()


func _process(delta: float) -> void:
	if not _joined or not is_instance_valid(_hero):
		return
	# O desenho do herói volta devagar para cima do corpo depois de uma correção.
	var visual := _hero.get_node(^"Visual") as Node2D
	visual.position = visual.position.lerp(Vector2.ZERO, minf(delta * 14.0, 1.0))
	_remote.render(float(_server_tick + _ticks_since_snapshot - NetProtocol.INTERP_TICKS), delta)


func _bot_input() -> HeroInput:
	var input := HeroInput.new()
	var phase := (_tick + my_id * 97) % 420
	if phase < 150:
		input.move = 127
		input.buttons |= HeroInput.RIGHT
	elif phase > 210 and phase < 360:
		input.move = -127
		input.buttons |= HeroInput.LEFT
	if phase % 70 < 6:
		input.buttons |= HeroInput.JUMP
	if phase % 110 > 100:
		input.buttons |= HeroInput.ATTACK
	if phase % 190 > 186:
		input.buttons |= HeroInput.DODGE
	return input


# --- Envio ---------------------------------------------------------------------------

func _on_connected() -> void:
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(NetProtocol.HELLO)
	buffer.put_u16(NetProtocol.VERSION)
	_sent_loadout = JSON.stringify(HeroLoadout.local().to_dict())
	buffer.put_utf8_string(JSON.stringify({"nick": nick, "loadout": HeroLoadout.local().to_dict()}))
	_send(buffer, true)


func _send_enter() -> void:
	_room_serial = (_room_serial + 1) % 256
	_joined = false
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(NetProtocol.ENTER_ROOM)
	buffer.put_u8(_room_serial)
	buffer.put_u8(_arrival)
	buffer.put_utf8_string(String(_room_id))
	_send(buffer, true)


func _send_input() -> void:
	var count := mini(NetProtocol.INPUT_REDUNDANCY, _tick)
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(NetProtocol.INPUT)
	buffer.put_u8(_room_serial)
	buffer.put_u32(_server_tick + _ticks_since_snapshot)
	buffer.put_u32(_tick)
	buffer.put_u8(count)
	for index: int in count:
		var packed: int = _inputs.get(_tick - (count - 1 - index), 0)
		buffer.put_u8(packed >> 16)
		buffer.put_u16(packed & 0xFFFF)
	_send(buffer, false)


func _on_loadout_changed() -> void:
	if status != Status.ONLINE:
		return
	var current := JSON.stringify(HeroLoadout.local().to_dict())
	if current == _sent_loadout:
		return
	_sent_loadout = current
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(NetProtocol.LOADOUT)
	buffer.put_utf8_string(current)
	_send(buffer, true)


func _send(buffer: StreamPeerBuffer, reliable: bool) -> void:
	var mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	_api.send_bytes(buffer.data_array, 1, mode, 0)


# --- Recebimento ---------------------------------------------------------------------

func _on_packet(_peer: int, packet: PackedByteArray) -> void:
	if packet.is_empty():
		return
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = packet
	match buffer.get_u8():
		NetProtocol.WELCOME:
			my_id = buffer.get_u16()
			nick = buffer.get_utf8_string()
			status = Status.ONLINE
			if _hero != null:
				_send_enter()
		NetProtocol.REJECT:
			reject_reason = buffer.get_utf8_string()
			_go_offline()
		NetProtocol.ROOM_JOINED:
			_on_room_joined(buffer)
		NetProtocol.PLAYER_JOINED:
			var info: Variant = JSON.parse_string(buffer.get_utf8_string())
			if _joined and info is Dictionary:
				_remote.add(info)
		NetProtocol.PLAYER_LEFT:
			_remote.remove(buffer.get_u16())
		NetProtocol.SNAPSHOT:
			_on_snapshot(buffer)
	_refresh_label()
	status_changed.emit()


func _on_room_joined(buffer: StreamPeerBuffer) -> void:
	if buffer.get_u8() != _room_serial or not is_instance_valid(_hero):
		return
	_joined = true
	_tick = 0
	_inputs.clear()
	_moments.clear()
	_server_tick = 0
	_ticks_since_snapshot = 0
	_hero.local_control = false
	var others: Variant = JSON.parse_string(buffer.get_utf8_string())
	if others is Array:
		for info: Variant in others:
			if info is Dictionary:
				_remote.add(info)


func _on_snapshot(buffer: StreamPeerBuffer) -> void:
	if buffer.get_u8() != _room_serial or not _joined or not is_instance_valid(_hero):
		return
	var tick := buffer.get_u32()
	var ack := buffer.get_u32()
	if tick <= _server_tick:
		return
	_server_tick = tick
	_ticks_since_snapshot = 0
	var official := {
		"position": Vector2(buffer.get_float(), buffer.get_float()),
		"velocity": Vector2(buffer.get_float(), buffer.get_float()),
		"state": NetProtocol.HERO_STATES[mini(buffer.get_u8(), NetProtocol.HERO_STATES.size() - 1)],
	}
	var flags := buffer.get_u8()
	official["facing"] = Vector2.RIGHT if flags & 1 else Vector2.LEFT
	official["grounded"] = flags & 2 != 0
	official["health"] = buffer.get_u16()
	official["mana"] = buffer.get_u16() / 10.0
	var others := {}
	for index: int in buffer.get_u8():
		var id := buffer.get_u16()
		var at := Vector2(buffer.get_16(), buffer.get_16()) / NetProtocol.POSITION_SCALE
		others[id] = {"pos": at, "animation": buffer.get_u16(), "serial": buffer.get_u8(), "flags": buffer.get_u8()}
	_remote.push(tick, others)
	_reconcile(ack, official)


## Confere a predição do passo [param ack] contra o que o servidor diz.
## Bateu: nada acontece (é o caso de quase sempre). Não bateu: volta àquele
## passo, aceita a palavra do servidor e refaz as entradas seguintes.
func _reconcile(ack: int, official: Dictionary) -> void:
	if not _moments.has(ack):
		return
	var predicted: Dictionary = _moments[ack]
	var same_place := (predicted["position"] as Vector2).distance_to(official["position"]) <= POSITION_TOLERANCE
	if same_place and predicted["state"] == official["state"] and predicted["health"] == official["health"]:
		return
	corrections += 1
	var before := _hero.global_position
	_hero.replaying = true
	_hero.load_state(predicted)
	if predicted["state"] != official["state"] and official["state"] in FORCIBLE:
		_hero.state_machine.transition_to(official["state"])
	_hero.global_position = official["position"]
	_hero.velocity = official["velocity"]
	_hero.set_facing(official["facing"])
	_hero.grounded = official["grounded"]
	_hero.health.current_health = official["health"]
	_hero.mana.current = official["mana"]
	_moments[ack] = _hero.save_state()
	for tick: int in range(ack + 1, _tick + 1):
		_hero.tick(HeroInput.unpack(_inputs.get(tick, 0)), 1.0 / NetProtocol.TICK_RATE)
		_moments[tick] = _hero.save_state()
	_hero.replaying = false
	var error := before - _hero.global_position
	if error.length() < SMOOTH_LIMIT:
		(_hero.get_node(^"Visual") as Node2D).position += error


func _go_offline() -> void:
	status = Status.OFFLINE
	_joined = false
	_remote.clear()
	if is_instance_valid(_hero):
		_hero.local_control = true
	_api.multiplayer_peer = null
	_refresh_label()
	status_changed.emit()


# --- Aviso na tela -------------------------------------------------------------------

func _build_label() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 8)
	_label.modulate = Color(0.8, 0.8, 0.75, 0.75)
	_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.position += Vector2(-6.0, 16.0)
	layer.add_child(_label)
	_refresh_label()


func _refresh_label() -> void:
	if _label == null:
		return
	match status:
		Status.CONNECTING:
			_label.text = "Conectando..."
		Status.ONLINE:
			_label.text = "Online (só nesta máquina)" if server != null else "Online"
			if _joined:
				_label.text += " · %d aqui" % (_remote.count() + 1)
		_:
			_label.text = reject_reason if reject_reason != "" else "Offline"


func _arguments() -> Dictionary:
	var options := {}
	for argument: String in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if not argument.begins_with("--"):
			continue
		var parts := argument.trim_prefix("--").split("=", true, 1)
		options[parts[0]] = parts[1] if parts.size() > 1 else ""
	return options
