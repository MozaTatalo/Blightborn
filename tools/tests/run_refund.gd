extends SceneTree
## Incursão interrompida pelo servidor: o que o jogador carregava volta para a conta.
##
## O servidor grava na conta, a cada 5 s, o que cada um leva na incursão
## (cinzas, ataduras, provisões). Se ele cair ou for reiniciado, a conta
## devolve tudo no próximo login. Este teste confere a devolução e que uma
## conta sem incursão gravada não muda.
##
## Uso: godot --headless -s tools/tests/run_refund.gd

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var accounts: GDScript = load("res://src/net/server/server_accounts.gd")
	var state_script: GDScript = load("res://src/core/app/account_state.gd")
	var state: Object = state_script.new()
	var ashes: int = state.get("ashes")
	var bandages: int = state.call("supply_count", &"bandage")
	_check(not accounts.call("refund_run", state, null), "conta sem incursão gravada não muda")
	_check(state.get("ashes") == ashes, "cinzas iguais sem incursão")
	var run := {"carried": 37, "bandages": 2, "supplies": ["bandage", "nao_existe"]}
	_check(accounts.call("refund_run", state, run), "incursão gravada é devolvida")
	_check(state.get("ashes") == ashes + 37, "cinzas carregadas voltaram (%d)" % state.get("ashes"))
	var now: int = state.call("supply_count", &"bandage")
	_check(now > bandages, "ataduras voltaram ao estoque (%d -> %d)" % [bandages, now])
	var cheat := {"carried": -500, "bandages": 9999}
	var before: int = state.get("ashes")
	var stock: int = state.call("supply_count", &"bandage")
	accounts.call("refund_run", state, cheat)
	_check(state.get("ashes") == before, "valor negativo não tira cinzas")
	_check(int(state.call("supply_count", &"bandage")) - stock <= 3, "ataduras devolvidas respeitam a carga")
	print("PASSOU" if _failed == 0 else "FALHOU: %d" % _failed)
	quit(1 if _failed > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FALHA ") + what)
	if not ok:
		_failed += 1
