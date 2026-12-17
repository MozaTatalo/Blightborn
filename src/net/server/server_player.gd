class_name ServerPlayer
extends RefCounted
## Um jogador conectado, do ponto de vista do servidor.

var id: int = 0
var peer: int = 0
var nick: String = ""
## Quem é este jogador para o [ServerAccounts] e a conta dele.
var identity: String = ""
var account: Dictionary = {}
var loadout := HeroLoadout.new()
## Incursão em curso (fora do Refúgio): cinzas ainda não guardadas,
## ataduras e provisões levadas. Quem morre perde o que carrega.
var in_run: bool = false
var carried_ashes: float = 0.0
var bandages: int = 0
var run_supplies: Array[StringName] = []
## Missão em que está (vazio = no mundo ou no Refúgio) e se entrou
## respondendo a um Sinal de Socorro.
var mission: ServerMission
var helper: bool = false
## Missão para a qual foi chamado e ainda não chegou ("" = nenhuma).
var pending_mission: StringName = &""
var pending_helper: bool = false
## Foi chamado para a raid pela fogueira: desce no meio da incursão.
var from_fire: bool = false
## A conta ou a incursão mudou: o cliente precisa saber.
var profile_dirty: bool = true
## O botão da atadura estava apertado no passo anterior.
var item_held: bool = false
## A conexão caiu no meio do mundo: o herói fica na sala, parado e
## vulnerável, até esta hora (s, relógio do servidor). 0 = conectado.
var ghost_until: float = 0.0
## Acabou de reconectar: a próxima entrada na mesma sala retoma o herói onde está.
var resuming: bool = false
var room: ServerRoom
## O herói oficial deste jogador, simulado no servidor.
var hero: Hero
## Conta as entradas em salas: retrato e entrada de uma sala anterior são descartados.
var room_serial: int = 0
## Passagem por onde saiu da última sala (vazio = não saiu por nenhuma). É
## o que autoriza a entrada na sala seguinte: ninguém pula pelo mapa.
var exit_taken: RoomExit
## Modo Deus (teste, só no servidor desta máquina): não perde vida, mana sem fim.
var god_mode: bool = false
## Invisível para os inimigos (teste, só servidor desta máquina).
var unseen: bool = false
## Vida e mana levadas de uma sala do mundo para a outra ({} = começa do zero).
var carry: Dictionary = {}

## passo do cliente -> entrada empacotada ([method HeroInput.pack]).
var inputs: Dictionary[int, int] = {}
## Próximo passo do cliente que o servidor espera usar (-1 = ainda juntando folga).
var next_tick: int = -1
var last_input: int = HeroInput.new().pack()
## Passos seguidos dados com a entrada adivinhada (ver NetServer._step_player).
var guessed: int = 0
## Último passo do cliente já aplicado (volta no retrato para a correção).
var ack: int = 0
## Ida e volta medida (passos), suavizada.
var rtt_ticks: float = 0.0

## Animação em curso e um contador que sobe a cada pedido (a mesma animação
## pedida duas vezes seguidas precisa recomeçar na tela dos outros).
var animation: int = 0
var animation_serial: int = 0
## Pedidos de conta que ainda pode fazer, e quando foi o último.
var _asks: float = 0.0
var _asked_at: float = 0.0


## Gasta um pedido de conta, se ainda tem ([constant NetServer.ASK_BURST]).
func may_ask(now: float, burst: float, rate: float) -> bool:
	_asks = minf(_asks + (now - _asked_at) * rate, burst) if _asked_at > 0.0 else burst
	_asked_at = now
	if _asks < 1.0:
		return false
	_asks -= 1.0
	return true


func reset_inputs() -> void:
	inputs.clear()
	next_tick = -1
	ack = 0
	last_input = HeroInput.new().pack()
	guessed = 0


func info() -> Dictionary:
	return {"id": id, "nick": nick, "hero": String(loadout.hero_id), "class": String(loadout.class_id)}


func state() -> AccountState:
	return account["state"]


## Algo na conta mudou: grava depois e avisa o cliente.
func touch() -> void:
	account["dirty"] = true
	profile_dirty = true
	note_run()


## Anota na conta o que ele carrega agora, para ir junto ao disco: se o
## servidor cair ou for reiniciado, a conta devolve tudo na volta
## ([method ServerAccounts.refund_run]). Só suja a conta se mudou.
func note_run() -> void:
	if not in_run:
		if account.has("run"):
			account.erase("run")
			account["dirty"] = true
		return
	var supplies: Array[String] = []
	for supply_id: StringName in run_supplies:
		supplies.append(String(supply_id))
	var run := {"carried": floori(carried_ashes), "bandages": bandages, "supplies": supplies}
	if account.get("run") != run:
		account["run"] = run
		account["dirty"] = true


## Sai do Refúgio (mundo ou missão): separa o que vai junto. As ataduras
## são contadas por pessoa: até [param bandage_limit], o resto fica no estoque.
func begin_run(bandage_limit: int = SupplyCatalog.BANDAGE_CARRY) -> void:
	in_run = true
	carried_ashes = 0.0
	run_supplies.clear()
	for supply: SupplyData in SupplyCatalog.all():
		if supply.kind == SupplyData.Kind.RUN_BUFF and state().take_supply(supply.id, 1) > 0:
			run_supplies.append(supply.id)
	bandages = state().take_supply(SupplyCatalog.BANDAGE, bandage_limit)
	touch()


## Fecha a incursão. [param survived]: voltou andando ao Refúgio (guarda
## tudo) ou não (perde as cinzas e as ataduras; a vela votiva salva uma parte).
func finish_run(survived: bool) -> void:
	if not in_run:
		return
	in_run = false
	mission = null
	helper = false
	var kept := 0
	if survived:
		kept = floori(carried_ashes)
		state().return_supply(SupplyCatalog.BANDAGE, bandages)
	elif SupplyCatalog.VOTIVE_CANDLE in run_supplies:
		kept = floori(floori(carried_ashes) * SupplyCatalog.CANDLE_KEEP)
	state().add_ashes(kept)
	carried_ashes = 0.0
	bandages = 0
	run_supplies.clear()
	touch()


## A conta e a incursão, como viajam para o cliente.
func profile_dict() -> Dictionary:
	var supplies: Array[String] = []
	for id: StringName in run_supplies:
		supplies.append(String(id))
	return {
		"nick": nick,
		"god": god_mode,
		"unseen": unseen,
		"account": state().to_dict(),
		"run": {
			"in_run": in_run, "carried": floori(carried_ashes), "bandages": bandages, "supplies": supplies,
			"mission": mission.state(helper) if mission != null else {},
		},
	}
