extends Node
## Ponto de entrada do protótipo.
##
## - Sem argumentos: sobe um servidor escondido e um cliente ligado nele
##   (é o modo do .exe: abrir e jogar).
## - [code]--server[/code]: só o servidor, sem tela (como rodaria num VPS).
## - [code]--connect=ENDERECO[/code]: só o cliente, ligado num servidor de fora.
## - [code]--selftest[/code]: cliente que joga sozinho e imprime os números.
##   Aceita [code]--rtt=MS --loss=PCT --bots=N --seconds=S --port=N --nocomp --nopredict[/code].

var _server: GameServer
var _client: GameClient
var _selftest: bool = false
var _seconds: float = 20.0
var _elapsed: float = 0.0
var _next_report: float = 5.0


func _ready() -> void:
	var options := _parse_arguments()
	_selftest = options.has("selftest")
	_seconds = float(options.get("seconds", "20"))
	var headless := DisplayServer.get_name() == "headless"
	var host := str(options.get("connect", ""))
	var server_only := options.has("server") or (headless and not _selftest and host == "")
	var bots := int(options.get("bots", "24"))
	var port := int(options.get("port", str(Protocol.PORT)))

	if host == "":
		_server = GameServer.new()
		add_child(_server)
		var error := _server.start(port, bots, not server_only)
		if error != OK:
			push_error("Servidor nao subiu (porta %d em uso?): %s" % [port, error_string(error)])
			get_tree().quit(1)
			return
		host = "127.0.0.1"
		# No teste automático, um golpe por vez: mede a rede, não a sorte.
		if _selftest:
			_server.max_attackers = 1
		if server_only:
			print("Servidor do prototipo na porta %d (UDP), %d herois falsos." % [port, bots])
			return

	_client = GameClient.new()
	_client.scripted = _selftest
	_client.predict = not options.has("nopredict")
	_client.compensation = not options.has("nocomp")
	_client.rtt_index = maxi(GameClient.RTT_OPTIONS.find(int(options.get("rtt", "100"))), 0)
	_client.loss_index = maxi(GameClient.LOSS_OPTIONS.find(float(options.get("loss", "0")) / 100.0), 0)
	_client.bot_index = maxi(GameClient.BOT_OPTIONS.find(bots), 0)
	add_child(_client)
	_client.start(host, port)


func _process(delta: float) -> void:
	_elapsed += delta
	if _client == null and _server != null and _elapsed >= _next_report:
		_next_report += 5.0
		print(_server.report())
	if _selftest and _elapsed >= _seconds:
		_print_selftest()
		get_tree().quit()


func _print_selftest() -> void:
	var rtt := GameClient.RTT_OPTIONS[_client.rtt_index]
	print("RESULTADO rtt=%d ms perda=%d%% comp=%s predicao=%s herois=%d" % [
		rtt, roundi(GameClient.LOSS_OPTIONS[_client.loss_index] * 100.0), _client.compensation, _client.predict, int(_client._stats["heroes"]),
	])
	print("  esquivas apertadas=%d  esquivou=%d  apanhou=%d" % [_client.dodge_presses, _client.dodges, _client.hits_taken])
	print("  correcoes=%d  maior correcao=%.1f px" % [_client.corrections, _client.worst_correction])
	print("  servidor=%.3f ms por passo  envio por jogador=%.1f KB/s  atraso medido=%d ms" % [
		float(_client._stats["step_usec"]) / 1000.0, float(_client._stats["bytes"]) / 1024.0, int(_client._stats["rtt"]),
	])


func _parse_arguments() -> Dictionary:
	var options := {}
	for argument: String in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if not argument.begins_with("--"):
			continue
		var parts := argument.trim_prefix("--").split("=", true, 1)
		options[parts[0]] = parts[1] if parts.size() > 1 else ""
	return options
