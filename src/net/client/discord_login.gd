class_name DiscordLogin
extends Node
## O login pelo Discord, do lado do jogo.
##
## Abre o navegador na tela de autorização do Discord (só a permissão
## [code]identify[/code]: id e nome) e espera o Discord devolver o jogador
## para um endereço desta própria máquina, onde este nó está ouvindo. O que
## chega é um código de uso único, que o jogo repassa ao servidor. O jogo
## nunca vê senha, e o código sozinho não serve a mais ninguém: a troca só
## vale junto do verificador (PKCE) que nasceu aqui.
##
## Ver docs/04_Sistemas/Arquitetura Online.md.

## O navegador voltou com o código: mandar os dois ao servidor.
signal finished(code: String, verifier: String)
signal failed(reason: String)

const AUTHORIZE := "https://discord.com/oauth2/authorize"
## Quanto tempo (s) o jogo espera o jogador autorizar no navegador.
const PATIENCE := 300.0
const PAGE := """<!doctype html><html lang="pt-br"><meta charset="utf-8"><title>Blightborn</title>
<body style="background:#0d0a0c;color:#d1c7b3;font-family:Georgia,serif;text-align:center;padding-top:18vh">
<h1 style="font-weight:normal;letter-spacing:.2em">BLIGHTBORN</h1><p>%s</p></body></html>"""

## Teste: em vez de abrir o navegador, só escreve o endereço no console.
var print_only: bool = false

var _listener := TCPServer.new()
var _clients: Array[StreamPeerTCP] = []
var _state: String = ""
var _verifier: String = ""
var _left: float = 0.0


func _ready() -> void:
	set_process(false)


## Está esperando o jogador no navegador.
func is_waiting() -> bool:
	return _listener.is_listening()


func start() -> void:
	cancel()
	var port := int(NetProtocol.DISCORD_REDIRECT.get_slice(":", 2).get_slice("/", 0))
	if _listener.listen(port, "127.0.0.1") != OK:
		failed.emit("Outro programa (ou outra janela do jogo) está usando a porta %d do login. Feche e tente de novo." % port)
		return
	var crypto := Crypto.new()
	_state = crypto.generate_random_bytes(16).hex_encode()
	_verifier = _base64url(crypto.generate_random_bytes(48))
	var url := "%s?response_type=code&client_id=%s&scope=identify&redirect_uri=%s&state=%s&code_challenge=%s&code_challenge_method=S256" % [
		AUTHORIZE, NetProtocol.DISCORD_CLIENT_ID, NetProtocol.DISCORD_REDIRECT.uri_encode(), _state,
		_base64url(_verifier.sha256_buffer()),
	]
	_left = PATIENCE
	set_process(true)
	if print_only:
		print("LOGIN_URL %s" % url)
		FileAccess.open("user://login_url.txt", FileAccess.WRITE).store_string(url)
	elif OS.shell_open(url) != OK:
		cancel()
		failed.emit("Não consegui abrir o navegador.")


func cancel() -> void:
	for client: StreamPeerTCP in _clients:
		client.disconnect_from_host()
	_clients.clear()
	_listener.stop()
	set_process(false)


func _exit_tree() -> void:
	cancel()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		cancel()
		failed.emit("O login demorou demais. Tente de novo.")
		return
	while _listener.is_connection_available():
		_clients.append(_listener.take_connection())
	for client: StreamPeerTCP in _clients.duplicate():
		client.poll()
		if client.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			if client.get_status() != StreamPeerTCP.STATUS_CONNECTING:
				_clients.erase(client)
			continue
		if client.get_available_bytes() <= 0:
			continue
		var request := client.get_utf8_string(mini(client.get_available_bytes(), 4096))
		_clients.erase(client)
		if _answer(client, request.get_slice("\r\n", 0)):
			return


## Responde ao navegador. Devolve [code]true[/code] quando o login terminou (bem ou mal).
func _answer(client: StreamPeerTCP, first_line: String) -> bool:
	# "GET /callback?code=...&state=... HTTP/1.1"
	var target := first_line.get_slice(" ", 1)
	var path := NetProtocol.DISCORD_REDIRECT.get_slice("/", 3)
	if not first_line.begins_with("GET ") or target.get_slice("?", 0) != "/" + path:
		_reply(client, "404 Not Found", "Nada aqui.")
		return false
	var query := {}
	for pair: String in target.get_slice("?", 1).split("&", false):
		query[pair.get_slice("=", 0)] = pair.get_slice("=", 1).uri_decode()
	# O estado prova que esta volta é a resposta ao pedido que saiu daqui.
	if str(query.get("state", "")) != _state:
		_reply(client, "400 Bad Request", "Este link de login não é o que o jogo abriu. Volte ao jogo e tente de novo.")
		return false
	var code := str(query.get("code", ""))
	var verifier := _verifier
	if code == "":
		_reply(client, "200 OK", "Login cancelado. Pode fechar esta aba e voltar ao jogo.")
		cancel()
		failed.emit("Você não autorizou o login no Discord.")
		return true
	_reply(client, "200 OK", "Login feito. Pode fechar esta aba e voltar ao jogo.")
	cancel()
	finished.emit(code, verifier)
	return true


func _reply(client: StreamPeerTCP, status: String, message: String) -> void:
	var body := (PAGE % message).to_utf8_buffer()
	var head := "HTTP/1.1 %s\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % [status, body.size()]
	client.put_data(head.to_utf8_buffer() + body)
	# Dá tempo de o navegador receber antes de a conexão fechar.
	get_tree().create_timer(1.0).timeout.connect(client.disconnect_from_host)


func _base64url(bytes: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(bytes).replace("+", "-").replace("/", "_").replace("=", "")
