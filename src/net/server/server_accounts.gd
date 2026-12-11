class_name ServerAccounts
extends RefCounted
## As contas dos jogadores, guardadas no servidor.
##
## Cada conta é um arquivo em [code]user://server/accounts[/code] com o
## apelido e o [AccountState] (cinzas, níveis, árvore, provisões). O cliente
## nunca manda esses números: ele pede ("comprar este nó") e o servidor
## decide com as mesmas regras.
##
## Quem é quem: a conta é achada por uma identidade em texto. Hoje é
## [code]device:CHAVE[/code], uma chave secreta que o jogo gera e guarda na
## máquina do jogador. Com o login pelo Discord passa a ser
## [code]discord:ID[/code], sem mudar mais nada aqui.

const FOLDER := "user://server/accounts"

## Servidor só desta máquina: a primeira conta herda o progresso que o
## jogador já tinha no jogo offline.
var import_local_profile: bool = false

## identidade -> conta carregada
var _loaded: Dictionary[String, Dictionary] = {}


## A conta da [param identity], criada se não existir:
## { "id": String, "nick": String, "state": AccountState, "dirty": bool }.
func open(identity: String) -> Dictionary:
	if _loaded.has(identity):
		return _loaded[identity]
	var id := identity.sha256_text().left(24)
	var account := {"id": id, "nick": "", "state": AccountState.new(), "dirty": false}
	var path := _path(id)
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			account["nick"] = str((parsed as Dictionary).get("nick", ""))
			var saved: Variant = (parsed as Dictionary).get("state")
			if saved is Dictionary:
				(account["state"] as AccountState).load_dict(saved)
			if refund_run(account["state"], (parsed as Dictionary).get("run")):
				account["dirty"] = true
	elif import_local_profile:
		var old := Profile.read_disk()
		if not old.is_empty():
			(account["state"] as AccountState).load_dict(old)
		account["dirty"] = true
	_loaded[identity] = account
	return account


## Uma incursão ficou gravada na conta: o servidor fechou com o jogador fora
## do Refúgio. A culpa não é dele, então volta tudo como se tivesse chegado
## andando: as cinzas carregadas, as ataduras e as provisões levadas.
## Devolve se havia o que devolver.
static func refund_run(state: AccountState, run: Variant) -> bool:
	if not run is Dictionary:
		return false
	var data: Dictionary = run
	state.add_ashes(clampi(int(data.get("carried", 0)), 0, 1000000))
	state.return_supply(SupplyCatalog.BANDAGE, clampi(int(data.get("bandages", 0)), 0, SupplyCatalog.BANDAGE_CARRY))
	if data.get("supplies") is Array:
		for supply_id: Variant in data["supplies"]:
			if SupplyCatalog.find(StringName(str(supply_id))) != null:
				state.return_supply(StringName(str(supply_id)), 1)
	return true


## Passa a conta de [param from] para [param to], se [param to] ainda não
## tem conta e [param from] tem (a chave da máquina virando conta do Discord).
func adopt(from: String, to: String) -> void:
	var source := _path(from.sha256_text().left(24))
	var target := _path(to.sha256_text().left(24))
	if _loaded.has(from):
		_save(_loaded[from])
	if _loaded.has(to) or FileAccess.file_exists(target) or not FileAccess.file_exists(source):
		return
	DirAccess.copy_absolute(source, target)


## Grava as contas que mudaram.
func flush() -> void:
	for account: Dictionary in _loaded.values():
		if account["dirty"]:
			_save(account)


## O jogador saiu: grava e tira da memória.
func close(identity: String) -> void:
	if not _loaded.has(identity):
		return
	_save(_loaded[identity])
	_loaded.erase(identity)


func _save(account: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	# Grava ao lado e troca: um corte de energia no meio não estraga a conta.
	var path := _path(account["id"])
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_error("ServerAccounts: não consegui gravar %s" % path)
		return
	var data := {"nick": account["nick"], "state": (account["state"] as AccountState).to_dict()}
	if account.has("run"):
		data["run"] = account["run"]
	file.store_string(JSON.stringify(data))
	file.close()
	DirAccess.rename_absolute(path + ".tmp", path)
	account["dirty"] = false


func _path(id: String) -> String:
	return "%s/%s.json" % [FOLDER, id]
