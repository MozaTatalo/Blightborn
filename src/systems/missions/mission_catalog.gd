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
			MissionData.make(&"last_rites", "Últimos Ritos", "Desça a vala e derrube o Coveiro sem deixar a pira apagar",
				3, MissionData.Goal.BOSS, 20, 45, [
					"Ele cavava as covas da estrada. Agora desenterra o que cavou.",
					"Lá no fundo há uma pira acesa. Enquanto ela arder, o que ele levanta cai de novo.",
				]),
			MissionData.make(&"bone_debt", "Dívida de Ossos", "Desça o ossário e derrube quem o guarda",
				4, MissionData.Goal.BOSS, 18, 45, [
					"Lá embaixo os mortos antigos estão quietos. Os novos, não.",
					"No fundo há um que engordou comendo os outros. A dívida é com ele.",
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
