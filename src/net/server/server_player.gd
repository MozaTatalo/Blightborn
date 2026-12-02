class_name ServerPlayer
extends RefCounted
## Um jogador conectado, do ponto de vista do servidor.

var id: int = 0
var peer: int = 0
var nick: String = ""
var loadout := HeroLoadout.new()
var room: ServerRoom
## O herói oficial deste jogador, simulado no servidor.
var hero: Hero
## Conta as entradas em salas: retrato e entrada de uma sala anterior são descartados.
var room_serial: int = 0
## Passagem por onde saiu da última sala (vazio = não saiu por nenhuma). É
## o que autoriza a entrada na sala seguinte: ninguém pula pelo mapa.
var exit_taken: RoomExit
## Vida e mana levadas de uma sala do mundo para a outra ({} = começa do zero).
var carry: Dictionary = {}

## passo do cliente -> entrada empacotada ([method HeroInput.pack]).
var inputs: Dictionary[int, int] = {}
## Próximo passo do cliente que o servidor espera usar (-1 = ainda juntando folga).
var next_tick: int = -1
var last_input: int = HeroInput.new().pack()
## Último passo do cliente já aplicado (volta no retrato para a correção).
var ack: int = 0
## Ida e volta medida (passos), suavizada.
var rtt_ticks: float = 0.0

## Animação em curso e um contador que sobe a cada pedido (a mesma animação
## pedida duas vezes seguidas precisa recomeçar na tela dos outros).
var animation: int = 0
var animation_serial: int = 0


func reset_inputs() -> void:
	inputs.clear()
	next_tick = -1
	ack = 0
	last_input = HeroInput.new().pack()


func info() -> Dictionary:
	return {"id": id, "nick": nick, "hero": String(loadout.hero_id), "class": String(loadout.class_id)}
