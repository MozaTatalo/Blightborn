class_name RefugeTalk
extends RefCounted
## O que o Refúgio tem a dizer agora: falas que reagem ao que o herói
## acabou de fazer e ao estado da região.
##
## Prioridade (ver docs/04_Sistemas/Mundo Vivo Online.md): os últimos
## minutos do jogador, depois o estado da região, depois conversa de fundo.
## Só vale no Refúgio; as missões têm as falas fixas delas. Só texto: os
## fatos vêm do [code]WorldState[/code], que os recebe do servidor.

## O que o herói acabou de fazer -> o que a Coletora diz disso.
const DEEDS := {
	&"died": [
		"Arrastaram você pelos pés. As cinzas ficaram onde você caiu, e alguém já deve ter achado.",
		"Morreu lá fora e voltou aqui. Não se acostume: a praga não devolve duas vezes igual.",
	],
	&"returned": [
		"Voltou andando e com os bolsos cheios. Hoje o corvo vai dormir com fome.",
		"Inteiro. Sujo, mas inteiro. Mostre o que trouxe antes que esfrie.",
	],
	&"mission_won": [
		"Disseram que você terminou o serviço do outro lado da Brecha. Poucos terminam. Menos ainda voltam para contar.",
		"Cumpriu. A Brecha vai erguer tudo de novo, mas hoje a conta fechou do seu lado.",
	],
	&"sos_helped": [
		"Ouvi que você atravessou por causa do sinal de outro. Aqui isso tem nome: dívida. E agora ela é sua para cobrar.",
		"Respondeu a um sinal e voltou. Quem acendeu vai lembrar da sua cara. Isso vale mais que cinza.",
	],
	&"mission_abandoned": [
		"Largou o serviço no meio. Não julgo: os que insistem eu conheço pelo que sobra deles.",
		"Voltou antes do fim. Esperto. Covarde também, mas esperto dura mais.",
	],
	&"mission_failed": [
		"Deixaram apagar. Agora o que era para virar cinza está de pé de novo, e com o seu cheiro na memória.",
		"O que você foi guardar caiu. Acontece. Só não acontece duas vezes com quem aprende.",
	],
	&"boss": [
		"O grande caiu, e dizem que foi pela sua mão. Ele se ergue de novo, sempre se ergue. Mas hoje não.",
		"Derrubou o que ninguém queria olhar de perto. Traga um pedaço da próxima vez; eu pago bem por prova.",
	],
	&"event_won": [
		"A região inteira bateu de volta, e bateu junto. Faz tempo que eu não via isso sem alguém ganhar por fora.",
	],
	&"event_lost": [
		"Não deu. A praga levou a noite e o chão que tínhamos ganho. Amanhã custa mais caro.",
	],
}
## Estado da região -> o que se diz dele.
const DOMINATED := "A praga tomou tudo e trancou a porta por dentro. Por umas horas não adianta bater: ela não baixa."
const DEFEATED := "Vencida. Você ouviu direito. Por umas horas o chão é nosso, e eu nem sei o que cobrar por isso."
const EVENTS := [
	"",
	"Ela estava quase morta e resolveu morder. É surto: ou a região responde agora, ou perde o que limpou.",
	"É noite delas. Saem todas de uma vez. Quem for lá fora vai render mais cinza, se render alguma coisa.",
	"Saqueadores na estrada. Gente viva, com fome e com faca. Às vezes eu prefiro as carcaças.",
]
const BANDS := [
	[
		"A praga recuou. Dá para ouvir os Saqueadores comemorando daqui. Aproveite: região limpa não dura.",
		"Está calmo lá fora. Calmo demais para o meu gosto, mas calmo.",
	],
	[
		"Nem nossa, nem dela. A região está em disputa, e disputa é o que mais me dá freguês.",
		"Praga de um lado, Saqueadores do outro, e você no meio. Leve atadura.",
	],
	[
		"A praga está ganhando. Os Saqueadores sumiram, e eles só somem do que não dá para roubar.",
		"Lá fora elas voltam antes de você terminar de limpar a lâmina. Não vá sozinho se puder.",
	],
]
const GLOBAL_BOSS := "Ela acordou. Lá embaixo, no ossário. Uma vida só, do tamanho de todas as que ela comeu. Sozinho você não tira nem um dente dela."
const WORK_UP := "E a %s está de pé. Quem diria que essa gente ainda sabia erguer alguma coisa."
const WORK_DOWN := "A %s caiu. Duas horas até dar para mexer nos destroços. Eu avisei que ninguém ia manter."
## Vozes de fundo do acampamento, por faixa da praga (ver [RefugeMurmur]).
const MURMURS := [
	["\"...dormi a noite inteira. A noite inteira.\"", "\"Dizem que dá para ir até a cisterna sem sacar a lâmina.\"", "\"Se durar, eu planto alguma coisa.\""],
	["\"...ainda tem atadura?\"", "\"Dois foram ontem. Voltou um.\"", "\"Enquanto o fogo estiver aceso, a gente fica.\""],
	["\"Ela está mais perto. Eu sinto no dente.\"", "\"Não olhe para a Brecha de noite.\"", "\"...se o fogo apagar, corre para onde?\""],
]
const MURMUR_EVENT := ["", "\"Surto! Ela voltou a subir!\"", "\"É noite delas. Fecha a tenda.\"", "\"Saqueadores na estrada!\""]


## O que a Coletora diz sobre o agora, na ordem em que diz: primeiro o que
## o herói acabou de fazer (uma vez só), depois a região.
static func lines() -> Array[String]:
	var out: Array[String] = []
	var deed := WorldState.take_deed()
	if DEEDS.has(deed):
		out.append((DEEDS[deed] as Array).pick_random())
	var region := region_line()
	if region != "":
		out.append(region)
	return out


## Uma fala sobre o estado da região ("" = sem notícia do servidor).
static func region_line() -> String:
	if WorldState.plague < 0:
		return ""
	if WorldState.plague_lock == ServerRegion.Lock.DOMINATED and WorldState.plague_lock_minutes > 0:
		return DOMINATED
	if WorldState.plague_lock == ServerRegion.Lock.DEFEATED and WorldState.plague_lock_minutes > 0:
		return DEFEATED
	if WorldState.global_boss_awake:
		return GLOBAL_BOSS
	if WorldState.region_event != 0:
		return EVENTS[clampi(WorldState.region_event, 0, 3)]
	var line: String = (BANDS[clampi(WorldState.plague_band, 0, 2)] as Array).pick_random()
	var work := _work_news()
	return line + (" " + work if work != "" else "")


## A voz de fundo do acampamento agora.
static func murmur() -> String:
	if WorldState.region_event != 0:
		return MURMUR_EVENT[clampi(WorldState.region_event, 0, 3)]
	return (MURMURS[clampi(WorldState.plague_band, 0, 2)] as Array).pick_random() if WorldState.plague >= 0 else ""


## Novidade das obras: a primeira destruída, senão a primeira de pé.
static func _work_news() -> String:
	var up := ""
	for entry: Variant in WorldState.works:
		var work := WorkCatalog.find(StringName(str(entry.get("id", ""))))
		if work == null:
			continue
		if int(entry.get("state", 0)) == ServerWorks.State.DESTROYED:
			return WORK_DOWN % work.title
		if int(entry.get("state", 0)) == ServerWorks.State.ACTIVE and up == "":
			up = WORK_UP % work.title
	return up
