class_name ServerAuth
extends Node
## Quem é quem: o login pelo Discord e as sessões, do lado do servidor.
##
## O jogo nunca diz "eu sou fulano". Ele entrega um código de uso único que
## o Discord deu ao jogador no navegador, e é o SERVIDOR que troca esse
## código com o Discord e pergunta de quem ele é. A resposta (o id da conta
## do Discord) vira a identidade [code]discord:ID[/code].
##
## Para não abrir o navegador toda vez, o servidor entrega ao jogo uma
## sessão: um número aleatório grande. Aqui fica guardado só o resumo
## (sha256) dele, então nem quem copiar o arquivo de sessões entra na conta
## de ninguém.
##
## O segredo do aplicativo do Discord, quando existe, vem da variável de
## ambiente [code]BLIGHTBORN_DISCORD_SECRET[/code] ou de
## [constant SECRET_PATH]. Nunca do repositório nem do executável. Sem
## segredo, a troca é feita só com o PKCE (o aplicativo precisa estar
## marcado como "Public Client" no portal do Discord).

const SESSIONS_PATH := "user://server/sessions.json"
const SECRET_PATH := "user://server/discord.json"
const BANS_PATH := "user://server/banned.txt"
## Sessão sem uso por este tempo deixa de valer.
const SESSION_SECONDS := 30 * 24 * 3600
## Máquinas diferentes em que a mesma conta pode ficar lembrada.
const SESSIONS_PER_ACCOUNT := 3
const TIMEOUT := 10.0

## Endereço da API do Discord (os testes apontam para um Discord de mentira).
var api: String = "https://discord.com/api/v10"

var _secret: String = ""
## sha256 da sessão -> { "identity": String, "seen": int }
var _sessions: Dictionary = {}
var _dirty: bool = false


func _ready() -> void:
	_secret = OS.get_environment("BLIGHTBORN_DISCORD_SECRET").strip_edges()
	if _secret == "" and FileAccess.file_exists(SECRET_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SECRET_PATH))
		if parsed is Dictionary:
			_secret = str((parsed as Dictionary).get("client_secret", "")).strip_edges()
	if FileAccess.file_exists(SESSIONS_PATH):
		var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SESSIONS_PATH))
		if saved is Dictionary:
			_sessions = saved
	print("Login pelo Discord: %s." % ("com o segredo do aplicativo" if _secret != "" else "sem segredo (Public Client + PKCE)"))


## A identidade dona desta sessão, ou vazio se ela não vale (mais).
func identity_of(session: String) -> String:
	if session.length() != 64:
		return ""
	var key := session.sha256_text()
	if not _sessions.has(key):
		return ""
	var entry: Dictionary = _sessions[key]
	var now := int(Time.get_unix_time_from_system())
	if now - int(entry.get("seen", 0)) > SESSION_SECONDS:
		_sessions.erase(key)
		_dirty = true
		return ""
	# Anota o uso no máximo uma vez por hora: não precisa gravar a cada entrada.
	if now - int(entry.get("seen", 0)) > 3600:
		entry["seen"] = now
		_dirty = true
	return str(entry.get("identity", ""))


## Cria uma sessão para [param identity] e devolve o número que o jogo guarda.
func create_session(identity: String) -> String:
	var session := Crypto.new().generate_random_bytes(32).hex_encode()
	var now := int(Time.get_unix_time_from_system())
	# As mais antigas da mesma conta saem.
	var mine: Array[String] = []
	for key: String in _sessions:
		if str((_sessions[key] as Dictionary).get("identity", "")) == identity:
			mine.append(key)
	mine.sort_custom(func(a: String, b: String) -> bool: return int(_sessions[a]["seen"]) > int(_sessions[b]["seen"]))
	for index: int in range(SESSIONS_PER_ACCOUNT - 1, mine.size()):
		_sessions.erase(mine[index])
	_sessions[session.sha256_text()] = {"identity": identity, "seen": now}
	_dirty = true
	save()
	return session


## A conta desta identidade está suspensa (uma id do Discord por linha em [constant BANS_PATH]).
func is_banned(identity: String) -> bool:
	if not identity.begins_with("discord:") or not FileAccess.file_exists(BANS_PATH):
		return false
	var id := identity.trim_prefix("discord:")
	for line: String in FileAccess.get_file_as_string(BANS_PATH).split("\n"):
		if line.get_slice("#", 0).strip_edges() == id:
			return true
	return false


func save() -> void:
	if not _dirty:
		return
	DirAccess.make_dir_recursive_absolute(SESSIONS_PATH.get_base_dir())
	var file := FileAccess.open(SESSIONS_PATH + ".tmp", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_sessions))
	file.close()
	DirAccess.rename_absolute(SESSIONS_PATH + ".tmp", SESSIONS_PATH)
	_dirty = false


## Troca o código do navegador pela identidade. Chama
## [param done] com (identidade, motivo): identidade vazia = não deu, e o
## motivo é o texto que o jogador vê.
func exchange(code: String, verifier: String, done: Callable) -> void:
	if not _plain(code, 8, 128) or not _plain(verifier, 43, 128):
		done.call("", "Código de login inválido.")
		return
	var form := "grant_type=authorization_code&client_id=%s&code=%s&redirect_uri=%s&code_verifier=%s" % [
		NetProtocol.DISCORD_CLIENT_ID, code.uri_encode(), NetProtocol.DISCORD_REDIRECT.uri_encode(), verifier.uri_encode(),
	]
	if _secret != "":
		form += "&client_secret=" + _secret.uri_encode()
	var token_reply: Array = await _call(api + "/oauth2/token", HTTPClient.METHOD_POST,
		["Content-Type: application/x-www-form-urlencoded"], form)
	if not is_inside_tree():
		return
	var token := str((token_reply[1] as Dictionary).get("access_token", ""))
	if int(token_reply[0]) != 200 or token == "":
		var detail := str((token_reply[1] as Dictionary).get("error", token_reply[0]))
		print("Login recusado pelo Discord: %s %s" % [token_reply[0], detail])
		done.call("", "O Discord não aceitou o login (%s). Tente de novo." % detail if int(token_reply[0]) != 0
			else "O servidor não conseguiu falar com o Discord. Tente de novo.")
		return
	var user_reply: Array = await _call(api + "/users/@me", HTTPClient.METHOD_GET, ["Authorization: Bearer " + token], "")
	if not is_inside_tree():
		return
	var id := str((user_reply[1] as Dictionary).get("id", ""))
	if int(user_reply[0]) != 200 or not id.is_valid_int() or id.length() < 5 or id.length() > 24:
		done.call("", "O Discord não disse quem você é. Tente de novo.")
		return
	# O passe do Discord serviu só para esta pergunta: não é guardado.
	done.call("discord:" + id, "")


## [código HTTP (0 = não respondeu), corpo em dicionário].
func _call(url: String, method: HTTPClient.Method, headers: PackedStringArray, body: String) -> Array:
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	add_child(http)
	if http.request(url, headers, method, body) != OK:
		http.queue_free()
		return [0, {}]
	var reply: Array = await http.request_completed
	http.queue_free()
	var parsed: Variant = JSON.parse_string((reply[3] as PackedByteArray).get_string_from_utf8())
	return [int(reply[1]) if int(reply[0]) == HTTPRequest.RESULT_SUCCESS else 0, parsed if parsed is Dictionary else {}]


## Só letras, números e os sinais que um código do Discord ou um verificador PKCE usam.
func _plain(text: String, shortest: int, longest: int) -> bool:
	if text.length() < shortest or text.length() > longest:
		return false
	for index: int in text.length():
		var c := text.unicode_at(index)
		var ok := (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c in [45, 46, 95, 126]
		if not ok:
			return false
	return true
