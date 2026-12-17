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
## - mostra os inimigos, que vivem no servidor ([RemoteEnemies]), e os
##   efeitos do que acontece com eles.
##
## Sem [code]--connect[/code], o jogo abre um servidor só desta máquina em
## outro processo (o mesmo executável, sem tela) e conecta nele: o jogo
## roda sempre do mesmo jeito, com o servidor mandando. Sem servidor ao
## alcance o jogo segue local.
## Com [code]--server[/code] este nó vira só o servidor, sem cena de jogo
## ([code]--local[/code]: só aceita esta máquina e fecha quando fica vazio).
##
## Ver docs/04_Sistemas/Arquitetura Online.md.

signal status_changed

enum Status { OFFLINE, CONNECTING, ONLINE }

## Quanto o servidor e a predição podem discordar (px) sem contar como erro.
const POSITION_TOLERANCE := 1.5
## Erro até este tamanho (px) é desfeito aos poucos na tela; acima, pula de vez.
const SMOOTH_LIMIT := 48.0
const CONNECT_TIMEOUT := 6.0
## Tentativas de conexão ao servidor desta máquina (ele leva um instante para subir).
const LOCAL_RETRIES := 3
const KEY_PATH := "user://account.json"
const HISTORY := 180
## Estados em que dá para pôr o herói à força quando o servidor discorda.
const FORCIBLE: Array[StringName] = [&"Idle", &"Move", &"Air", &"Hurt", &"Dead", &"Knockdown", &"GetUp", &"Hanged"]

var status: Status = Status.OFFLINE
var my_id: int = 0
var nick: String = ""
## Mensagem do servidor ao recusar a conexão (versão diferente).
var reject_reason: String = ""
## Correções feitas desde que o jogo abriu (para medir a predição).
var corrections: int = 0
var server: NetServer
## Este processo é o servidor: nada de som, tremor ou progresso de jogador.
var is_server: bool = false
## O servidor em uso é o desta máquina.
var local_server: bool = false
## Modo Deus (teste) ligado para este jogador, como o servidor diz.
var god_mode: bool = false
## Invisível para os inimigos (teste; o servidor confirma na conta).
var unseen: bool = false
## Teste: o herói anda sozinho em vez de ler o teclado.
var bot: bool = false
var bot_mode: String = ""
## Teste: atraso artificial de ida e volta (ms), com [code]--net-lag=MS[/code].
var fake_lag_msec: int = 0
## Teste: variação do atraso (ms) e perda de pacotes não confiáveis (0 a 1),
## com [code]--net-jitter=MS[/code] e [code]--net-loss=PORCENTO[/code].
var fake_jitter_msec: int = 0
var fake_loss: float = 0.0
## Entra pela chave desta máquina em vez do Discord (robôs de teste e
## [code]--no-login[/code]). Só o servidor de desenvolvimento aceita.
var device_login: bool = false

var _api := SceneMultiplayer.new()
var _connect_left: float = 0.0
var _remote := RemoteHeroes.new()
var _enemies := RemoteEnemies.new()
var _host: String = ""
var _port: int = NetProtocol.PORT
var _retries_left: int = 0

## Herói e sala em que o jogador está agora (vazio = fora das salas do servidor).
var _hero: Hero
var _room_id: StringName = &""
var _arrival: StringName = &""
var _room_serial: int = 0
## O servidor confirmou a entrada: a partir daqui o herói é dele.
var _joined: bool = false
var _tick: int = 0
## passo -> entrada empacotada / momento do herói depois dela.
var _inputs: Dictionary[int, int] = {}
var _moments: Dictionary[int, Dictionary] = {}
var _server_tick: int = 0
var _ticks_since_snapshot: int = 0
## A conta do servidor já chegou alguma vez nesta sessão.
var _got_profile: bool = false
## A conta ainda não tem apelido: pergunta quando o herói estiver no Refúgio.
var _needs_nick: bool = false
## Hora (ms) até a qual o jogo segue tentando voltar ao servidor (0 = não está tentando).
var _reconnect_until: int = 0
## O jogo abriu com uma incursão esperando no servidor: retoma em vez de começar outra.
var _resume_run: bool = false
var _label: Label
## Pacotes segurados pelo atraso artificial: [hora de soltar (ms), pacote, confiável].
var _held_out: Array[Array] = []
var _held_in: Array[Array] = []
## O servidor está esperando o login: a conexão fica aberta sem prazo.
var _awaiting_login: bool = false
var _discord := DiscordLogin.new()
var _login_prompt: LoginPrompt
## Teste: código de login pronto, sem navegador ([code]--discord-code=CÓDIGO[/code]).
var _test_code: String = ""
## Teste com código pronto: não lê nem guarda sessão.
var _test_login: bool = false
## Teste: endereço de um Discord de mentira, repassado ao servidor desta máquina.
var _discord_api: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var options := _arguments()
	bot = options.has("net-bot")
	bot_mode = str(options.get("net-bot", ""))
	fake_lag_msec = int(options.get("net-lag", "0"))
	fake_jitter_msec = int(options.get("net-jitter", "0"))
	fake_loss = float(options.get("net-loss", "0")) / 100.0
	_test_code = str(options.get("discord-code", ""))
	_test_login = _test_code != ""
	_discord_api = str(options.get("discord-api", ""))
	device_login = (bot and _test_code == "") or options.has("no-login")
	if options.has("net-probe"):
		var probe: Node = (load("res://tools/tests/net_probe.gd") as GDScript).new()
		add_child(probe)
		probe.call(&"setup", float(options["net-probe"]))
		probe.set(&"shots", str(options.get("net-shots", "")))
		probe.set(&"drop_at", float(options.get("net-drop", "0")))
		if options.has("net-ask"):
			probe.set(&"asks", str(options["net-ask"]).split(";", false))
	var port := int(options.get("port", str(NetProtocol.PORT)))
	if options.has("server") or OS.has_feature("dedicated_server"):
		_run_dedicated(port, options)
		return
	_discord.print_only = options.has("discord-print")
	_discord.finished.connect(_on_discord_code)
	_discord.failed.connect(_on_discord_failed)
	add_child(_discord)
	add_child(_remote)
	add_child(_enemies)
	_build_label()
	var host := str(options.get("connect", NetProtocol.DEFAULT_HOST))
	# Scripts de teste (-s) rodam sem servidor, a não ser que peçam um com
	# --connect: cada teste fica sozinho, igual em toda rodada, e não sobra
	# processo de servidor dividido com o teste seguinte.
	if host == "" and get_tree().get_script() != null and not options.has("local-server"):
		return
	if host == "":
		# Ninguém indicou servidor: usa o desta máquina, abrindo um se não houver.
		host = "127.0.0.1"
		local_server = true
		# No servidor desta máquina o jogo abre direto, sem login: é o jeito
		# prático de testar. O login só é pedido num servidor de verdade (ou
		# aqui, com --discord, para testar a tela).
		if not options.has("discord") and not _test_login:
			device_login = true
		_retries_left = LOCAL_RETRIES
		if _port_free(port):
			_launch_local_server(port)
	_connect_to(host, port)


## A porta está livre nesta máquina (ou seja, não há servidor local de pé).
func _port_free(port: int) -> bool:
	var probe := PacketPeerUDP.new()
	var free := probe.bind(port, "127.0.0.1") == OK
	probe.close()
	return free


## Abre o servidor desta máquina: este mesmo executável, sem tela, em outro
## processo. Ele fecha sozinho pouco depois de o último jogo sair.
func _launch_local_server(port: int) -> void:
	var arguments := PackedStringArray(["--headless"])
	if not OS.has_feature("template"):
		arguments.append_array(["--path", ProjectSettings.globalize_path("res://")])
	arguments.append_array(["--", "--server", "--local", "--port=%d" % port])
	if _discord_api != "":
		arguments.append("--discord-api=" + _discord_api)
	OS.create_process(OS.get_executable_path(), arguments)


func _run_dedicated(port: int, options: Dictionary) -> void:
	var local_only := options.has("local")
	is_server = true
	Sfx.muted = true
	GameFeel.muted = true
	AudioServer.set_bus_mute(0, true)
	server = NetServer.new()
	server.bind_ip = str(options.get("bind", ""))
	server.quit_when_empty = options.has("quit-when-empty")
	server.discord_api = str(options.get("discord-api", ""))
	add_child(server)
	var error := server.start(port, local_only)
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
	_host = host
	_port = port
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(host, port) != OK:
		return
	_api.root_path = get_path()
	_api.multiplayer_peer = peer
	if not _api.peer_packet.is_connected(_on_packet):
		_api.connected_to_server.connect(_on_connected)
		_api.server_disconnected.connect(_lost_connection)
		_api.connection_failed.connect(_connection_failed)
		_api.peer_packet.connect(_on_packet)
	status = Status.CONNECTING
	_connect_left = CONNECT_TIMEOUT
	_refresh_label()


# --- O que as cenas chamam -----------------------------------------------------------

## O herói [param hero] entrou na sala [param room_id], chegando pela
## passagem [param arrival] (vazio = não veio andando). Enquanto o servidor
## não confirma, e sempre que não há servidor, o herói segue local.
func enter_room(room_id: StringName, hero: Hero, arrival: StringName = &"") -> void:
	leave_room()
	_hero = hero
	hero.set_god_mode(god_mode)
	hero.set_unseen(unseen, not is_online())
	# Na introdução ninguém morre: a vida para em 1 (o servidor faz igual).
	hero.health.floor_one = room_id in WorldAtlas.INTRO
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
	_release_hero()
	if is_instance_valid(_hero) and _hero.tree_exiting.is_connected(leave_room):
		_hero.tree_exiting.disconnect(leave_room)
	_hero = null
	_room_id = &""
	_remote.clear()
	_enemies.clear()
	if _joined and status == Status.ONLINE:
		var buffer := StreamPeerBuffer.new()
		buffer.put_u8(NetProtocol.LEAVE_ROOM)
		_send(buffer, true)
	_joined = false
	_refresh_label()


## O jogo está ligado a um servidor: as salas e os inimigos são dele.
func is_online() -> bool:
	return status == Status.ONLINE


## O herói voltou a ser só desta máquina (saiu da sala ou caiu a conexão).
func _release_hero() -> void:
	GameFeel.visual_only = false
	if is_instance_valid(_hero):
		_hero.local_control = true
		_hero.gains_mana = true


## O herói do jogador está numa sala do servidor (ele não manda mais em nada).
func in_server_room() -> bool:
	return _joined


## Há outros jogadores na sala agora.
func others_in_room() -> int:
	return _remote.count()


## Inimigos da sala que o servidor está mostrando agora.
func enemies_in_room() -> int:
	return _enemies.count()


# --- Passo de física -----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if status == Status.OFFLINE or _api.multiplayer_peer == null:
		return
	_api.poll()
	_release_held()
	if status == Status.CONNECTING:
		if not _awaiting_login:
			_connect_left -= delta
		if _connect_left <= 0.0:
			_connection_failed()
		return
	if not _joined or not is_instance_valid(_hero) or not _hero.is_node_ready():
		return
	# O mundo online não para: com menu, diálogo ou pausa aberta o herói
	# segue existindo, só que sem ninguém apertando nada.
	var input := HeroInput.new()
	if _hero.can_process() and not get_tree().paused:
		input = _bot_input() if bot else HeroInput.from_device()
	# O que o jogo aperta pelo jogador (gesto do mapa) vale mesmo com menu aberto.
	input.buttons |= _hero.take_requested_buttons()
	_tick += 1
	_inputs[_tick] = input.pack()
	_hero.tick(input, delta)
	_moments[_tick] = _hero.save_state()
	_inputs.erase(_tick - HISTORY)
	_moments.erase(_tick - HISTORY)
	_ticks_since_snapshot += 1
	_send_input()


func _process(delta: float) -> void:
	# O aviso de rede some enquanto um menu está aberto, para não riscar o painel.
	if _label != null:
		_label.visible = get_tree().get_node_count_in_group(Interactable.MODAL_GROUP) == 0
	if not _joined or not is_instance_valid(_hero):
		return
	# O desenho do herói volta devagar para cima do corpo depois de uma correção.
	var visual := _hero.get_node(^"Visual") as Node2D
	visual.position = visual.position.lerp(Vector2.ZERO, minf(delta * 14.0, 1.0))
	var target := float(_server_tick + _ticks_since_snapshot - NetProtocol.INTERP_TICKS)
	_remote.render(target, delta)
	_enemies.render(_remote.render_tick())


## Teste: joga sozinho. No Refúgio anda para a saída; lá fora vai até o
## inimigo mais perto, bate e esquiva quando o aviso do golpe está no fim.
## [code]--net-bot=tank[/code] não esquiva; [code]--net-bot=dodge[/code] não bate;
## [code]--net-bot=wait[/code] não sai do Refúgio nem da fogueira por conta própria (raids);
## [code]--net-bot=skills[/code] não esquiva e usa as habilidades I e III.
## [code]--net-bot=far[/code] fica a uns 200 px do inimigo sem bater (alvo do laço).
## Enforcado, corta a corda no Z (menos o [code]victim[/code], que espera o tranco).
func _bot_input() -> HeroInput:
	var input := HeroInput.new()
	var side := 1.0
	if bot_mode == "return" and (WorldState.kills >= 2 or RunRecord.runs > 0):
		# Já matou dois: volta andando ao Refúgio com o que juntou e fica lá.
		side = -1.0 if _room_id != WorldAtlas.REFUGE else 0.0
	elif bot_mode == "wait" and WorldState.mission_id == &"" \
			and (_room_id == WorldAtlas.REFUGE or MissionCatalog.at_fire(_room_id) != null):
		# Fica no Refúgio ou sentado na fogueira: só sai chamado para uma raid.
		side = 0.0
	elif _room_id != WorldAtlas.REFUGE:
		var enemy := _enemies.strongest() if bot_mode in ["far", "victim"] else _enemies.nearest(_hero.global_position)
		if enemy == null and WorldState.mission_id != &"":
			# Em missão o caminho é sempre para a frente.
			side = 1.0
		elif enemy == null:
			side = 1.0 if (_tick / 240) % 2 == 0 else -1.0
		else:
			var offset := enemy.global_position - _hero.global_position
			side = signf(offset.x) if absf(offset.x) > 18.0 else 0.0
			if bot_mode == "far" or bot_mode == "victim":
				# Fica a uns 200 px, no alcance do laço, sem bater.
				side = signf(offset.x) if absf(offset.x) > 240.0 else (-signf(offset.x) if absf(offset.x) < 170.0 else 0.0)
				if enemy.animation_now == &"lurk" or _hero.global_position.x < 40.0:
					side = signf(offset.x) if absf(offset.x) > 150.0 else 0.0
			if bot_mode != "dodge" and bot_mode != "victim" and bot_mode != "far" and absf(offset.x) < 30.0 and absf(offset.y) < 30.0 and _tick % 24 < 3:
				input.buttons |= HeroInput.ATTACK
			# Solta as habilidades quando dá (o servidor recusa sem mana ou em recarga).
			if bot_mode == "skills" and absf(offset.x) < 40.0 and _tick % 24 >= 12 and _tick % 24 < 15:
				input.buttons |= [HeroInput.SKILL_1, HeroInput.SKILL_3][(_tick / 24) % 2]
			if not bot_mode in ["tank", "victim", "skills", "far"] and enemy.windup_progress > 0.72 and absf(offset.x) < 60.0:
				input.buttons |= HeroInput.DODGE
			if offset.y < -30.0 and absf(offset.x) < 60.0 and _tick % 50 < 4:
				input.buttons |= HeroInput.JUMP
	# Enforcado (fase 2 do Carrasco): corta a corda no Z; o "victim" fica pendurado.
	if _hero.is_hanged() and bot_mode != "victim" and _tick % 20 < 2:
		input.buttons |= HeroInput.ATTACK
	if RunRecord.bandages > 0 and _hero.health.current_health < _hero.health.max_health - 30 and _tick % 30 < 2:
		input.buttons |= HeroInput.ITEM
	# Degrau no caminho: pula.
	if _hero.is_on_wall() and _tick % 40 < 12:
		input.buttons |= HeroInput.JUMP
	if side > 0.0:
		input.move = 127
		input.buttons |= HeroInput.RIGHT
	elif side < 0.0:
		input.move = -127
		input.buttons |= HeroInput.LEFT
	return input


# --- Envio ---------------------------------------------------------------------------

func _on_connected() -> void:
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(NetProtocol.HELLO)
	buffer.put_u16(NetProtocol.VERSION)
	buffer.put_utf8_string(JSON.stringify({"session": _session(), "key": _account_key(), "device": device_login}))
	_send(buffer, true)


## O que esta máquina guarda sobre a conta ([constant KEY_PATH]).
func _account_file() -> Dictionary:
	if FileAccess.file_exists(KEY_PATH):
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(KEY_PATH))
		if saved is Dictionary:
			return saved
	return {}


func _save_account_file(data: Dictionary) -> void:
	var file := FileAccess.open(KEY_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))


## A chave secreta desta máquina, gerada uma vez. No servidor de
## desenvolvimento é a identidade dos robôs de teste, e é por ela que o
## progresso de antes do login passa para a conta do Discord.
func _account_key() -> String:
	var data := _account_file()
	if str(data.get("key", "")).length() >= 16:
		return str(data["key"])
	data["key"] = Crypto.new().generate_random_bytes(24).hex_encode()
	_save_account_file(data)
	return str(data["key"])


## A sessão que este servidor deu no último login (vazio = nunca entrou nele).
func _session() -> String:
	if device_login or _test_login:
		return ""
	var sessions: Variant = _account_file().get("sessions")
	return str((sessions as Dictionary).get("%s:%d" % [_host, _port], "")) if sessions is Dictionary else ""


func _save_session(session: String) -> void:
	if _test_login:
		return
	var data := _account_file()
	var sessions: Dictionary = data["sessions"] if data.get("sessions") is Dictionary else {}
	sessions["%s:%d" % [_host, _port]] = session
	data["sessions"] = sessions
	_save_account_file(data)


# --- Login pelo Discord ------------------------------------------------------------

## O servidor não sabe quem é o jogador: mostra a tela de login.
func _on_auth_needed(reason: String) -> void:
	_awaiting_login = true
	if _test_code != "":
		# Teste: usa o código uma vez; se o servidor recusar, desiste.
		var code := _test_code
		_test_code = ""
		if reason == "":
			_on_discord_code(code, "v".repeat(64))
		else:
			reject_reason = reason
			_go_offline()
		return
	if device_login or bot:
		reject_reason = reason if reason != "" else "Este servidor só aceita login pelo Discord."
		_go_offline()
		return
	if _login_prompt == null:
		_login_prompt = LoginPrompt.new()
		_login_prompt.login_pressed.connect(_start_login)
		add_child(_login_prompt)
	if reason != "":
		_login_prompt.show_status(reason, false)
	elif _discord.print_only:
		_start_login()


func _start_login() -> void:
	if _discord.is_waiting() or _login_prompt == null:
		return
	_login_prompt.show_status("O navegador abriu. Autorize o Blightborn no Discord e volte para cá.", true)
	_discord.start()


func _on_discord_code(code: String, verifier: String) -> void:
	if status != Status.CONNECTING or not _awaiting_login:
		return
	if _login_prompt != null:
		_login_prompt.show_status("Conferindo com o Discord...", true)
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(NetProtocol.LOGIN)
	buffer.put_utf8_string(JSON.stringify({"code": code, "verifier": verifier}))
	_send(buffer, true)


func _on_discord_failed(reason: String) -> void:
	if _login_prompt != null:
		_login_prompt.show_status(reason, false)


func _close_login() -> void:
	_awaiting_login = false
	_discord.cancel()
	if _login_prompt != null:
		_login_prompt.queue_free()
		_login_prompt = null


## O Modo Deus pode ser ligado aqui: servidor desta máquina (ou jogo sem
## servidor). No servidor de verdade o pedido é ignorado.
func god_mode_allowed() -> bool:
	return local_server or not is_online()


## Liga ou desliga o Modo Deus. Com servidor, quem decide é ele (a resposta
## volta na conta); sem servidor, vale na hora.
func set_god_mode(on: bool) -> void:
	if not god_mode_allowed():
		return
	if is_online():
		request({"do": "debug_god", "on": on})
		return
	god_mode = on
	if is_instance_valid(_hero):
		_hero.set_god_mode(on)


## Invisível para os inimigos (teste, mesma trava do Modo Deus).
func set_unseen(on: bool) -> void:
	if not god_mode_allowed():
		return
	if is_online():
		request({"do": "debug_unseen", "on": on})
		return
	unseen = on
	if is_instance_valid(_hero):
		_hero.set_unseen(on)


## Limpa (true) ou põe de pé (false) todos os inimigos da sala (teste).
func debug_enemies(clear: bool) -> void:
	if not god_mode_allowed():
		return
	if is_online():
		request({"do": "debug_clear" if clear else "debug_summon"})
	elif clear:
		for enemy: Node in Scope.nodes(get_tree().current_scene, &"enemies"):
			enemy.queue_free()
	elif not SceneFlow.is_busy() and WorldState.mission_id == &"":
		# Sem servidor, quem está de pé é o que a sala cria ao abrir.
		WorldState.room_state(WorldState.room_id).revive_common()
		SceneFlow.go_to_room()


## Raid (teste): o grupo passa para a sala seguinte sem limpar esta.
func debug_next_room() -> void:
	if god_mode_allowed() and is_online() and WorldState.mission_id != &"":
		request({"do": "debug_next"})


## Vai direto para a sala [param room_id] do mundo (teste), chegando pela
## primeira passagem dela, como se tivesse vindo andando.
func warp(room_id: StringName) -> void:
	if not god_mode_allowed() or SceneFlow.is_busy() or WorldState.mission_id != &"" or room_id not in WorldAtlas.ROOMS:
		return
	if is_instance_valid(_hero) and _hero.health.is_dead:
		return
	var layout := WorldAtlas.build(room_id)
	if is_online():
		request({"do": "debug_warp", "room": String(room_id)})
	WorldState.room_id = room_id
	WorldState.arrival_exit = layout.exits.keys()[0]
	SceneFlow.go_to_room()


## Volta ao Refúgio na hora (teste, mesma trava do Modo Deus). Sem custo:
## guarda as cinzas e as ataduras como quem chega andando. Em missão ou raid
## conta como abandonar (volta sem as cinzas de lá; o grupo segue).
func return_home() -> void:
	if not god_mode_allowed() or SceneFlow.is_busy():
		return
	if is_instance_valid(_hero) and _hero.health.is_dead:
		return
	if WorldState.mission_id != &"" and is_online():
		request({"do": "mission_leave"})
		return
	if is_online():
		request({"do": "debug_home"})
	RunRecord.finish(0, WorldState.kills, true)
	WorldState.arrival_exit = &""
	WorldState.rest()
	SceneFlow.go_to_lobby()


## Está numa das telas da introdução (o menu do Esc oferece pular).
func in_intro() -> bool:
	return _room_id in WorldAtlas.INTRO and WorldState.mission_id == &""


## Pula o resto da introdução e chega ao Refúgio (qualquer conta, não é teste).
func skip_intro() -> void:
	if not in_intro() or SceneFlow.is_busy():
		return
	if is_online():
		request({"do": "skip_intro"})
	RunRecord.finish(0, WorldState.kills, true)
	WorldState.arrival_exit = &""
	WorldState.rest()
	SceneFlow.go_to_lobby()


## Teste (mesma trava do Modo Deus): acorda de novo na Pilha, do Refúgio.
func replay_intro() -> void:
	if not god_mode_allowed() or SceneFlow.is_busy() or WorldState.mission_id != &"":
		return
	WorldState.room_id = WorldAtlas.INTRO[0]
	WorldState.arrival_exit = &""
	SceneFlow.go_to_room()


## Pede ao servidor uma mudança na conta (comprar um nó, trocar de classe).
## Quem chama já aplicou a mudança no espelho local; a resposta do servidor
## é a conta como ficou, e vence. Sem servidor, não faz nada.
func request(ask: Dictionary) -> void:
	if status != Status.ONLINE:
		return
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(NetProtocol.REQUEST)
	buffer.put_utf8_string(JSON.stringify(ask))
	_send(buffer, true)


func _send_enter() -> void:
	_room_serial = (_room_serial + 1) % 256
	_joined = false
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(NetProtocol.ENTER_ROOM)
	buffer.put_u8(_room_serial)
	buffer.put_utf8_string(String(_room_id))
	buffer.put_utf8_string(String(_arrival))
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
		buffer.put_u32(packed)
	_send(buffer, false)


func _send(buffer: StreamPeerBuffer, reliable: bool) -> void:
	if not reliable and fake_loss > 0.0 and randf() < fake_loss:
		return
	if fake_lag_msec > 0:
		_held_out.append([_release_time(_held_out), buffer.data_array, reliable])
		return
	_send_now(buffer.data_array, reliable)


## Hora (ms) de soltar um pacote segurado: metade do atraso de ida e volta,
## mais a variação. Nunca antes do anterior da fila, para a ordem se manter.
func _release_time(queue: Array[Array]) -> int:
	@warning_ignore("integer_division")
	var at := Time.get_ticks_msec() + fake_lag_msec / 2 + randi_range(0, fake_jitter_msec)
	return at if queue.is_empty() else maxi(at, int(queue.back()[0]))


func _send_now(packet: PackedByteArray, reliable: bool) -> void:
	var mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	_api.send_bytes(packet, 1, mode, 0)


## Solta os pacotes que já cumpriram o atraso artificial.
func _release_held() -> void:
	var now := Time.get_ticks_msec()
	while not _held_out.is_empty() and int(_held_out[0][0]) <= now:
		var held: Array = _held_out.pop_front()
		if _api.multiplayer_peer != null and status != Status.OFFLINE:
			_send_now(held[1], held[2])
	while not _held_in.is_empty() and int(_held_in[0][0]) <= now:
		_handle_packet((_held_in.pop_front() as Array)[1])


# --- Recebimento ---------------------------------------------------------------------

func _on_packet(peer: int, packet: PackedByteArray) -> void:
	# Só o servidor fala com este jogo; pacote de outro jogador é forjado.
	if peer != MultiplayerPeer.TARGET_PEER_SERVER:
		return
	# O retrato é o único pacote não confiável que chega: é o que pode se perder.
	if fake_loss > 0.0 and not packet.is_empty() and packet[0] == NetProtocol.SNAPSHOT and randf() < fake_loss:
		return
	if fake_lag_msec > 0:
		_held_in.append([_release_time(_held_in), packet])
		return
	_handle_packet(packet)


func _handle_packet(packet: PackedByteArray) -> void:
	if packet.is_empty():
		return
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = packet
	match buffer.get_u8():
		NetProtocol.WELCOME:
			my_id = buffer.get_u16()
			nick = buffer.get_utf8_string()
			_needs_nick = buffer.get_available_bytes() > 0 and buffer.get_u8() == 0
			var waiting_in := StringName(buffer.get_utf8_string()) if buffer.get_available_bytes() > 0 else &""
			status = Status.ONLINE
			_reconnect_until = 0
			_close_login()
			if waiting_in != &"" and waiting_in != _room_id:
				# O herói ficou esperando numa sala do mundo (o jogo fechou e
				# abriu de novo a tempo): volta para ela.
				_resume_run = true
				WorldState.room_id = waiting_in
				WorldState.arrival_exit = &""
				SceneFlow.go_to_surely(SceneFlow.ROOM, true)
			elif _hero != null:
				_send_enter()
		NetProtocol.REJECT:
			reject_reason = buffer.get_utf8_string()
			_go_offline()
		NetProtocol.AUTH_NEEDED:
			_on_auth_needed(buffer.get_utf8_string())
		NetProtocol.AUTH_OK:
			_save_session(buffer.get_utf8_string())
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
		NetProtocol.EVENT:
			_on_event(buffer)
		NetProtocol.PROFILE:
			_on_profile(buffer)
		NetProtocol.MISSION_GO:
			var mission_id := StringName(buffer.get_utf8_string())
			var mission_room := StringName(buffer.get_utf8_string())
			var mission_entry := StringName(buffer.get_utf8_string())
			var mission_bandages := buffer.get_u8()
			if buffer.get_u8() != 0:
				# Já está na missão: o grupo passou de sala e ele vai junto.
				WorldState.call_to_mission_room(mission_room)
			else:
				WorldState.start_mission(mission_id, mission_room, mission_entry, mission_bandages)
		NetProtocol.MISSION_END:
			var outcome := buffer.get_u8()
			buffer.get_utf8_string()
			var prize := buffer.get_u16()
			if outcome == NetProtocol.MISSION_ABANDONED:
				WorldState.mission_abandoned.emit()
			elif outcome == NetProtocol.MISSION_FAILED:
				WorldState.mission_failed.emit()
			else:
				WorldState.mission_ended.emit(outcome == NetProtocol.MISSION_WON, prize)
		NetProtocol.WORKS:
			var works: Variant = JSON.parse_string(buffer.get_utf8_string())
			WorldState.set_works(works if works is Array else [])
		NetProtocol.RAID_BOARD:
			var board: Variant = JSON.parse_string(buffer.get_utf8_string())
			WorldState.set_raid_board(board if board is Array else [])
		NetProtocol.CLOCK:
			DayCycle.sync(buffer.get_float())
		NetProtocol.REGION:
			WorldState.plague = buffer.get_u8()
			WorldState.plague_band = buffer.get_u8()
			WorldState.plague_lock = buffer.get_u8()
			WorldState.plague_lock_minutes = buffer.get_u16()
			WorldState.apply_region_event(buffer.get_u8(), buffer.get_u16(), buffer.get_u16(), buffer.get_u16(),
				buffer.get_u8(), buffer.get_u8() == 1)
			WorldState.apply_global_boss(buffer.get_u8() == 1, buffer.get_u8())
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
	# Com menu ou diálogo aberto o herói é desligado, mas online ele segue
	# existindo no mundo: o corpo continua na física.
	_hero.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE
	_hero.gains_mana = false
	GameFeel.visual_only = true
	var others: Variant = JSON.parse_string(buffer.get_utf8_string())
	if others is Array:
		for info: Variant in others:
			if info is Dictionary:
				_remote.add(info)
	var room: Variant = JSON.parse_string(buffer.get_utf8_string())
	var room_info: Dictionary = room if room is Dictionary else {}
	WorldState.boss_slayers[_room_id] = str(room_info.get("boss_by", ""))
	_enemies.attach(_hero, _room_id, float(room_info.get("boss_left", 0.0)))
	if bool(room_info.get("gate", false)):
		_open_gate(true)
	if _needs_nick and _room_id == WorldAtlas.REFUGE and not bot:
		_needs_nick = false
		var prompt := NickPrompt.new()
		prompt.chosen.connect(func(wanted: String) -> void: request({"do": "nick", "nick": wanted}))
		add_child(prompt)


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
	official["signature"] = buffer.get_u8() / 50.0
	var others := {}
	for index: int in buffer.get_u8():
		var id := buffer.get_u16()
		var at := Vector2(buffer.get_16(), buffer.get_16()) / NetProtocol.POSITION_SCALE
		others[id] = {"pos": at, "animation": buffer.get_u16(), "serial": buffer.get_u8(), "flags": buffer.get_u8()}
	_remote.push(tick, others)
	var enemies := {}
	if buffer.get_available_bytes() > 0:
		for index: int in buffer.get_u8():
			var id := buffer.get_u8()
			var at := Vector2(buffer.get_16(), buffer.get_16()) / NetProtocol.POSITION_SCALE
			enemies[id] = {"pos": at, "animation": buffer.get_u8(), "serial": buffer.get_u8(), "flags": buffer.get_u8(),
				"health": buffer.get_u16(), "windup": buffer.get_u8() / 255.0,
				"aim": Vector2(buffer.get_8(), buffer.get_8()) * NetProtocol.SPIT_AIM_STEP}
	_enemies.push(tick, enemies)
	_reconcile(ack, official)


## A conta e a incursão como o servidor as tem: passam a valer aqui.
func _on_profile(buffer: StreamPeerBuffer) -> void:
	var parsed: Variant = JSON.parse_string(buffer.get_utf8_string())
	if not parsed is Dictionary:
		return
	var data: Dictionary = parsed
	nick = str(data.get("nick", nick))
	if bool(data.get("god", false)) != god_mode:
		god_mode = bool(data.get("god", false))
		if is_instance_valid(_hero):
			_hero.set_god_mode(god_mode)
	if bool(data.get("unseen", false)) != unseen:
		unseen = bool(data.get("unseen", false))
		if is_instance_valid(_hero):
			_hero.set_unseen(unseen, false)
	var hero_before := Profile.selected_hero
	var class_before := Profile.selected_class(hero_before)
	if data.get("account") is Dictionary:
		Profile.apply_server(data["account"])
	if data.get("spoil") is Dictionary:
		WorldState.spoil = data["spoil"]
	if data.get("run") is Dictionary:
		# Voltando a uma incursão que ficou esperando no servidor: ela segue valendo aqui.
		if _resume_run and bool((data["run"] as Dictionary).get("in_run", false)):
			RunRecord.in_run = true
		_resume_run = false
		RunRecord.apply_server(data["run"])
		if (data["run"] as Dictionary).get("mission") is Dictionary:
			WorldState.apply_mission((data["run"] as Dictionary)["mission"])
	# A conta do servidor tem outro herói ou outra classe que a desta máquina:
	# o herói que está na tela foi montado com a ficha errada. Monta de novo.
	var differs := Profile.selected_hero != hero_before or Profile.selected_class(Profile.selected_hero) != class_before
	if not _got_profile and _wants_intro():
		# Nunca jogou: acorda na Pilha, fora dos muros, e chega ao Refúgio andando.
		WorldState.room_id = WorldAtlas.INTRO[0]
		WorldState.arrival_exit = &""
		SceneFlow.go_to_surely(SceneFlow.ROOM, true)
	elif not _got_profile and differs and _room_id == WorldAtlas.REFUGE:
		SceneFlow.go_to_surely(SceneFlow.LOBBY)
	_got_profile = true


## A conta ainda não passou pela introdução, e o jogo está no Refúgio
## esperando (robôs de teste e o ataque direto ao mapa pulam a introdução).
func _wants_intro() -> bool:
	var scene := get_tree().current_scene
	# Scripts de teste (-s) abrem a sala que querem: nada de introdução.
	if get_tree().get_script() != null:
		return false
	return not bot and scene != null and scene.scene_file_path == "res://src/world/lobby/lobby.tscn" \
		and WorldState.room_id == WorldAtlas.REFUGE and not RunRecord.in_run \
		and not Profile.state.has_explored(WorldAtlas.INTRO[0]) and not OS.get_cmdline_user_args().has("--no-intro")


## Algo aconteceu na sala: aqui só se mostra (som, sangue, números) e se
## guarda a recompensa. Quem decidiu foi o servidor.
func _on_event(buffer: StreamPeerBuffer) -> void:
	if not _joined or not is_instance_valid(_hero):
		return
	match buffer.get_u8():
		NetProtocol.EV_ENEMY_HIT:
			_enemies.show_hit(buffer.get_u8(), buffer.get_u16(), buffer.get_u8())
		NetProtocol.EV_ENEMY_DIED:
			var index := buffer.get_u8()
			buffer.get_u16()
			var by := buffer.get_u16()
			# O "golpe final de..." é só do chefe: abate comum não troca o nome.
			if _is_boss_spawn(index):
				WorldState.boss_slayers[_room_id] = nick if by == my_id else _remote.nick_of(by)
			_enemies.show_death(index)
		NetProtocol.EV_HERO_HIT:
			var id := buffer.get_u16()
			var amount := buffer.get_u16()
			var side := Vector2(buffer.get_8(), 0.0)
			if id == my_id:
				_hero.feedback.damaged(amount, side)
			else:
				_remote.show_hit(id, amount, side)
		NetProtocol.EV_PERFECT_DODGE:
			if buffer.get_u16() == my_id:
				_hero.feedback.perfect_dodge()
				_hero.perfect_dodge.emit()
		NetProtocol.EV_STRIKE:
			var id := buffer.get_u16()
			if id != my_id:
				_remote.show_strike(id, buffer.get_u16(), buffer.get_u8() != 0)
		NetProtocol.EV_GATE:
			_open_gate(false)
			WorldState.mission_open = true
			WorldState.gate_opened.emit()
		NetProtocol.EV_HEAL:
			var id := buffer.get_u16()
			var amount := buffer.get_u16()
			var at := _hero.global_position if id == my_id else _remote.position_of(id)
			if at != Vector2.INF:
				Sfx.play(&"bandage", -6.0)
				Vfx.ring(at, Color(0.85, 0.8, 0.7), 20.0)
				Vfx.damage_number(at, amount, Color(0.6, 0.85, 0.5))


## O morador de número [param index] da sala de agora é o chefe dela.
func _is_boss_spawn(index: int) -> bool:
	var map := get_tree().get_first_node_in_group(&"room_map") as RoomMap
	if map == null or map.layout == null or index < 0 or index >= map.layout.spawns.size():
		return false
	return map.layout.spawns[index].is_boss


## Missão: a passagem da frente da sala abriu ([param instant]: já estava
## aberta quando o herói chegou).
func _open_gate(instant: bool) -> void:
	var map := get_tree().get_first_node_in_group(&"room_map") as RoomMap
	if map != null:
		map.open_gate(instant)


## Confere a predição do passo [param ack] contra o que o servidor diz.
## Bateu: nada acontece (é o caso de quase sempre). Não bateu: volta àquele
## passo, aceita a palavra do servidor e refaz as entradas seguintes.
##
## Vida e mana não são previstas (só o gasto de mana): a diferença para o
## servidor é somada ao herói e à história, sem refazer nada.
func _reconcile(ack: int, official: Dictionary) -> void:
	if not _moments.has(ack):
		return
	var predicted: Dictionary = _moments[ack]
	var health_gap := int(official["health"]) - int(predicted["health"])
	var mana_gap := float(official["mana"]) - float(predicted["mana"])
	if health_gap != 0 or absf(mana_gap) > 0.06:
		for tick: int in range(ack, _tick + 1):
			if _moments.has(tick):
				var moment: Dictionary = _moments[tick]
				moment["health"] = clampi(int(moment["health"]) + health_gap, 0, _hero.health.max_health)
				moment["mana"] = clampf(float(moment["mana"]) + mana_gap, 0.0, _hero.mana.max_mana)
		_hero.health.current_health = clampi(_hero.health.current_health + health_gap, 0, _hero.health.max_health)
		_hero.mana.current = clampf(_hero.mana.current + mana_gap, 0.0, _hero.mana.max_mana)
		_hero.mana.changed.emit(_hero.mana.current, _hero.mana.max_mana)
	# A carga do recurso próprio também só sobe pelo servidor (a queima é prevista).
	var predicted_charge := float((predicted.get("signature", {}) as Dictionary).get("charge", 0.0))
	var charge_gap := float(official["signature"]) - predicted_charge
	if absf(charge_gap) > 0.03:
		for tick: int in range(ack, _tick + 1):
			if _moments.has(tick) and _moments[tick].has("signature"):
				var saved: Dictionary = _moments[tick]["signature"]
				saved["charge"] = clampf(float(saved.get("charge", 0.0)) + charge_gap, 0.0, float(_hero.signature.max_charge()))
		_hero.signature.set_charge(_hero.signature.charge + charge_gap)
	if int(official["health"]) <= 0:
		_hero.die_by_server()
	var same_place := (predicted["position"] as Vector2).distance_to(official["position"]) <= POSITION_TOLERANCE
	if same_place and predicted["state"] == official["state"]:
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
	_moments[ack] = _hero.save_state()
	for tick: int in range(ack + 1, _tick + 1):
		_hero.tick(HeroInput.unpack(_inputs.get(tick, 0)), 1.0 / NetProtocol.TICK_RATE)
		_moments[tick] = _hero.save_state()
	_hero.replaying = false
	var error := before - _hero.global_position
	if error.length() < SMOOTH_LIMIT:
		(_hero.get_node(^"Visual") as Node2D).position += error


## A conexão caiu com o jogo em andamento. O servidor segura o herói na
## sala por [constant NetProtocol.RECONNECT_GRACE] segundos: o jogo tenta
## voltar sozinho nesse tempo, com o herói parado na tela.
func _lost_connection() -> void:
	if status == Status.OFFLINE:
		return
	if not _joined:
		_go_offline()
		return
	_joined = false
	_remote.clear()
	_enemies.clear()
	_reconnect_until = Time.get_ticks_msec() + int(NetProtocol.RECONNECT_GRACE * 1000.0)
	_connect_to(_host, _port)


## Solta a conexão de propósito (teste de queda).
func drop_connection() -> void:
	if _api.multiplayer_peer != null:
		_api.multiplayer_peer.close()
	_lost_connection()


## A conexão não saiu. O servidor desta máquina pode ainda estar subindo, e
## depois de uma queda o jogo insiste até o prazo: tenta de novo antes de desistir.
func _connection_failed() -> void:
	if _reconnect_until > 0 and Time.get_ticks_msec() < _reconnect_until:
		_connect_to(_host, _port)
		return
	_reconnect_until = 0
	if local_server and _retries_left > 0:
		_retries_left -= 1
		_connect_to(_host, _port)
		return
	_go_offline()


func _go_offline() -> void:
	status = Status.OFFLINE
	_close_login()
	_joined = false
	_remote.clear()
	_enemies.clear()
	_release_hero()
	WorldState.plague = -1
	DayCycle.forget()
	WorldState.region_event = 0
	WorldState.global_boss_awake = false
	WorldState.set_raid_board([])
	WorldState.set_works([])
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
	_label.position += Vector2(-6.0, 40.0)
	layer.add_child(_label)
	_refresh_label()


func _refresh_label() -> void:
	if _label == null:
		return
	match status:
		Status.CONNECTING:
			_label.text = "Reconectando..." if _reconnect_until > 0 else ("" if _awaiting_login else "Conectando...")
		Status.ONLINE:
			# Conectado é o normal: nada na tela. A praga, o evento e o chefe
			# global já aparecem no medidor do alto e no mapa.
			_label.text = ""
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
