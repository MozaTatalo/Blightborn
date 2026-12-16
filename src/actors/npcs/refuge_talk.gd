class_name RefugeTalk
extends RefCounted
## O que o Refúgio tem a dizer agora: falas que reagem ao que o herói
## acabou de fazer e ao estado da região.
##
## Prioridade (ver docs/04_Sistemas/Mundo Vivo Online.md): os últimos
## minutos do jogador, depois o estado da região, depois conversa de fundo.
## Só vale no Refúgio; as missões têm as falas fixas delas. Só texto: os
## fatos vêm do [code]WorldState[/code], que os recebe do servidor.
##
## Também guarda os Ecos ([constant ECHOES]): a história do mundo contada
## aos pedaços pelos sobreviventes que andam pelo Refúgio.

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
		"Disseram que você desceu pela fogueira e terminou o serviço. Poucos terminam. Menos ainda voltam para contar.",
		"Cumpriu. Eles vão se erguer de novo, sempre se erguem. Mas hoje a conta fechou do seu lado.",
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
const GLOBAL_BOSS := "Ela acordou. Lá embaixo, nos Túneis. Uma vida só, do tamanho de todas as que ela comeu. Sozinho você não tira nem um dente dela."
const WORK_UP := "E a %s está de pé. Quem diria que essa gente ainda sabia erguer alguma coisa."
const WORK_DOWN := "A %s caiu. Duas horas até dar para mexer nos destroços. Eu avisei que ninguém ia manter."
## Vozes de fundo do acampamento, por faixa da praga (ver [RefugeMurmur]).
const MURMURS := [
	["\"...dormi a noite inteira. A noite inteira.\"", "\"Dizem que dá para ir até o Posto Avançado sem sacar a lâmina.\"", "\"Se durar, eu planto alguma coisa.\""],
	["\"...ainda tem atadura?\"", "\"Dois foram ontem. Voltou um.\"", "\"Enquanto o fogo estiver aceso, a gente fica.\""],
	["\"Ela está mais perto. Eu sinto no dente.\"", "\"Não olhe para a muralha de noite.\"", "\"...se o fogo apagar, corre para onde?\""],
]
const MURMUR_EVENT := ["", "\"Surto! Ela voltou a subir!\"", "\"É noite delas. Fecha a tenda.\"", "\"Saqueadores na estrada!\""]

## Ecos: o que cada sobrevivente que anda pelo Refúgio conta do mundo, aos
## poucos e na ordem. Cada um fala do que viu, e as versões não batem: aqui
## ninguém sabe direito o que aconteceu. Cada eco é [quando, fala]; "quando"
## vazio = sempre, id de sala = só depois de o herói ter pisado lá,
## "key:<chave>" = só depois de vencer a raid daquela chave ([WorldKeys]).
## Falas provisórias, para o Italo reescrever.
const ECHOES: Dictionary[StringName, Array] = {
	&"washer": [
		["", "Lavo roupa de morto. Alguém vai ter que usar depois."],
		["", "Você veio da pilha. Eu vi te trazerem. Não perguntei seu nome: você também não sabia."],
		["", "Eu lavava para o castelo. Lençol branco. Faz quanto tempo? Aqui ninguém mais sabe contar."],
		[&"hanged_road", "As forcas dos Arredores eram para os doentes. A gente achava que corda resolvia."],
		[&"cemetery", "Minha irmã está no Cemitério. Estava. Agora não sei por onde ela anda."],
		["key:gravedigger", "Dizem que o Coveiro chamava cada morto pelo nome. Será que chamou o da minha irmã?"],
	],
	&"peasant": [
		["", "Eu vim de fora. Três dias de estrada e nenhuma chaminé acesa."],
		["", "As carroças iam todas para o castelo. Ninguém fugia daqui. Fugiam para cá."],
		["", "Me disseram que a capital caiu primeiro. Quem disse já morreu, não dá para conferir."],
		[&"hanged_road", "Nos Arredores eu plantava nabo. Agora o chão devolve outra coisa."],
		[&"dry_cistern", "O Posto Avançado segurou uma semana. Depois os de dentro pararam de responder."],
		[&"rampart", "Da Passarela dá para ver as Casas do Reino. Não tem luz em nenhuma janela."],
	],
	&"woman": [
		["", "Quando fecharam o portão eu estava do lado errado. Hoje acho que era o certo."],
		["", "Ninguém sabe como começou. Cada um aqui conta de um jeito, e todos juram."],
		["", "Meu marido ficou nas Casas do Reino. Não vou buscar. Sei o que vou achar."],
		[&"cemetery", "Enterraram gente respirando no Cemitério. Eu ajudei a segurar a pá. Não me olhe assim."],
		[&"wall_breach", "A Falha na Muralha não foi a praga que abriu. Foi gente tentando sair."],
		["key:gravedigger", "O Coveiro caiu? Então quem é que continua cavando de noite?"],
	],
	&"elder": [
		["", "O céu não era dessa cor. Ou era. Velho mistura as coisas."],
		["", "Você acordou sem lembrar. Sorte a sua. Eu lembro de tudo e não durmo."],
		["", "Isso aqui é só um castelo. Um. Pense em quantos existem."],
		["", "Quem tiram vivo da pilha nunca sabe quem era. Já perguntei a todos."],
		[&"ossuary", "Aquilo nos Túneis não é daqui. Veio por baixo, de longe. E longe está pior."],
		["key:gravedigger", "O Coveiro era bom homem. Enterrou minha mulher de graça. Depois a trouxe de volta."],
	],
	&"guard_spear": [
		["", "Isso era o forte da estrada. Agora é tudo o que sobrou do reino do lado de fora."],
		["", "Ordem do castelo? A última foi \"fechem\". Depois, nada."],
		["", "Não pergunte quem manda aqui. Quem mandava está lá em cima, atrás do portão."],
		[&"dry_cistern", "Servi no Posto Avançado. A gente vigiava a estrada. O perigo veio pelas costas."],
		[&"rampart", "Na Passarela a ordem era atirar em quem corresse. Não diziam para que lado."],
		[&"wall_breach", "Depois da Falha tem uma torre. O Carrasco mora lá. Ele acha que a corda cura."],
	],
	&"guard_sword": [
		["", "A guarnição inteira subiu para segurar o portão do castelo. Não desceu ninguém."],
		["", "Eu devia ter subido com eles. Adoeci naquele dia. Doença comum, de barriga."],
		["", "Dizem que no portão tem uma coisa feita de soldado. Eu conheço cada um que está nela."],
		[&"hanged_road", "Alguns lá nos Arredores usavam o mesmo elmo que eu. Bato neles do mesmo jeito."],
		[&"ossuary", "Tem uma coisa grande nos Túneis. Quando ela acorda, o chão aqui treme."],
		["key:gravedigger", "Passou pelo Coveiro, então a Passarela abriu. Cuidado: lá em cima a guarda ainda atira."],
	],
	# O preso da cela do Pé da Torre, enquanto o Carrasco está de pé.
	&"prisoner": [
		["", "Não abre. Se faltar um aqui embaixo, ele desce para contar."],
		["", "Ele sobe um de nós por dia. Eu sou o último que ainda responde."],
		["", "Lá em cima ele chama de cura. Daqui eu ouço o que ele cura."],
		["", "Se você subir e ele cair, eu saio. Se não cair, não me conte."],
	],
	# O mesmo preso, solto, no Refúgio depois que o Carrasco caiu.
	&"prisoner_freed": [
		["", "A chave estava no cinto dele. Sempre esteve. Eu via de dentro."],
		["", "Durmo de porta aberta agora. Não consigo de outro jeito."],
		["", "Contei os que ele subiu. Trinta e um. Alguém tem que lembrar o número."],
	],
	&"guard_bow": [
		["", "Daqui eu conto as fogueiras no vale. Toda semana tem uma a menos."],
		["", "Os corvos não descem mais. Nem eles querem essa carne."],
		["", "Você é o terceiro que tiram da pilha este mês. Os outros dois também não lembravam de nada."],
		["", "Vi gente na estrada ontem. Viva e armada. Às vezes prefiro os mortos."],
		[&"cemetery", "De noite dá para ver uma lanterna andando entre as covas do Cemitério."],
		[&"rampart", "Eu atirava da Passarela. Não me pergunte em quem."],
	],
}
## Onde fica guardado, nesta máquina, quantos ecos de cada um já foram ouvidos.
const HEARD_FILE := "user://ecos.cfg"

static var _heard: Dictionary[StringName, int] = {}
static var _heard_loaded := false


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


## O próximo eco de [param who]: os que ele ainda não contou saem na ordem;
## contados todos os que o herói já pode ouvir, repete um deles ao acaso.
## "" = esse sobrevivente não tem o que contar.
static func echo(who: StringName) -> String:
	var open := _open_echoes(who)
	if open.is_empty():
		return ""
	_load_heard()
	var told: int = _heard.get(who, 0)
	if told >= open.size():
		return open.pick_random()
	_heard[who] = told + 1
	_save_heard()
	return open[told]


## Os ecos de [param who] que o herói já pode ouvir (salas pisadas, raids vencidas).
static func _open_echoes(who: StringName) -> Array[String]:
	var out: Array[String] = []
	for entry: Array in ECHOES.get(who, []):
		var need := str(entry[0])
		var ok := need == ""
		if need.begins_with("key:"):
			ok = WorldKeys.has(Profile.state, StringName(need.trim_prefix("key:")))
		elif need != "":
			ok = Profile.has_explored(StringName(need))
		if ok:
			out.append(str(entry[1]))
	return out


static func _load_heard() -> void:
	if _heard_loaded:
		return
	_heard_loaded = true
	var file := ConfigFile.new()
	if file.load(HEARD_FILE) != OK:
		return
	for who: String in file.get_section_keys("heard") if file.has_section("heard") else PackedStringArray():
		_heard[StringName(who)] = int(file.get_value("heard", who, 0))


static func _save_heard() -> void:
	var file := ConfigFile.new()
	for who: StringName in _heard:
		file.set_value("heard", String(who), _heard[who])
	file.save(HEARD_FILE)
