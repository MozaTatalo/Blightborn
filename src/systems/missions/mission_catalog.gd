class_name MissionCatalog
extends RefCounted
## As missões predefinidas. Podem ser repetidas à vontade: é o jeito de
## enfrentar o que o estado do mundo não está pondo de pé agora.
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
			MissionData.make(&"last_rites", "Últimos Ritos", "Abra caminho pela estrada e guarde a pira dos mortos",
				3, MissionData.Goal.DEFEND, 12, 30, [
					"Os da estrada ainda têm o que levavam nos bolsos. E o que levavam por dentro.",
					"No fim dela há uma pira acesa para queimar o que sobrou. Eles vão tentar apagá-la. Não deixe.",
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
	return _missions


static func find(mission_id: StringName) -> MissionData:
	for mission: MissionData in all():
		if mission.id == mission_id:
			return mission
	return null
