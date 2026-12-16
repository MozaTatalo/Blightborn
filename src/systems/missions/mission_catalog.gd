class_name MissionCatalog
extends RefCounted
## As raids (as missões viraram raids, decisão do Italo de 2026-12-05). Cada
## uma tem uma fogueira numa sala segura do mapa, onde o grupo se junta, e
## podem ser repetidas à vontade.
##
## Cada missão é uma sequência de salas só do grupo ([MissionRooms]): é
## preciso limpar cada uma para a passagem da frente abrir, e a última
## guarda o final (um chefe ou uma defesa). Ninguém entra andando, ninguém
## volta depois de cair, e só sai quem cumpre, abandona ou morre. Regras em
## docs/04_Sistemas/Missoes e Sinal de Socorro.md.

## A região a que as missões pertencem (por enquanto o mundo tem uma só).
const REGION := &"hanged_vale"
const REGION_TITLE := "Vale dos Enforcados"

static var _missions: Array[MissionData] = []


static func all() -> Array[MissionData]:
	if _missions.is_empty():
		_missions = [
			MissionData.make(&"last_rites", "Últimos Ritos", "Desça a vala e derrube o Coveiro",
				3, MissionData.Goal.BOSS, 20, 45, [
					"Ele cavava as covas da estrada. Agora desenterra o que cavou.",
					"Ele não está sozinho lá no fundo. O que ele levanta fica do lado dele.",
				]),
			MissionData.make(&"tower_trial", "Torre do Carrasco", "Suba a torre e derrube o Carrasco",
				4, MissionData.Goal.BOSS, 30, 80, [
					"Ele enforcava os condenados na porta da vila. Agora enforca quem passa, e chama de cura.",
					"A guarda da torre foi a primeira. Suba com cuidado: nem todos ficaram na corda.",
				]),
			MissionData.make(&"one_body", "Um Corpo Só", "Atravesse a nave e derrube o Colosso de Carcaças",
				6, MissionData.Goal.BOSS, 40, 120, [
					"Na nave elas se juntaram. Muitas carcaças, um corpo só.",
					"O caminho até ele é comprido. Se a coisa apertar, acenda o sinal: alguém do Refúgio sempre deve alguma coisa.",
				]),
		]
		# Raid 1 do capítulo 1: a fogueira fica na Área do Coveiro, ao lado do Cemitério.
		_missions[0].fire_room = &"gravedigger_yard"
		_missions[0].boss_title = "o Coveiro"
		# Raid 2: a fogueira fica no Pé da Torre, pela porta leste da Falha na
		# Muralha. Só depois de vencer o Coveiro (as raids vão em fila).
		_missions[1].fire_room = &"tower_foot"
		_missions[1].boss_title = "o Carrasco"
		_missions[1].after = &"last_rites"
		# Raid 3: a fogueira fica na Frente do Portão, no alto das Escadarias
		# do Castelo. Por enquanto leva às salas antigas da nave; a raid do
		# Portão do Castelo toma o lugar dela na etapa seguinte.
		_missions[2].fire_room = &"castle_front"
		_missions[2].boss_title = "o Colosso"
		_missions[2].after = &"tower_trial"
	return _missions


## As raids que já têm fogueira no mapa (as outras ainda não se alcançam).
static func raids() -> Array[MissionData]:
	var out: Array[MissionData] = []
	for mission: MissionData in all():
		if mission.fire_room != &"":
			out.append(mission)
	return out


## A raid cuja fogueira está na sala [param room_id], ou [code]null[/code].
static func at_fire(room_id: StringName) -> MissionData:
	for mission: MissionData in all():
		if mission.fire_room != &"" and mission.fire_room == room_id:
			return mission
	return null


static func find(mission_id: StringName) -> MissionData:
	for mission: MissionData in all():
		if mission.id == mission_id:
			return mission
	return null
