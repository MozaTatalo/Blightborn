class_name MissionCatalog
extends RefCounted
## As missões predefinidas. Podem ser repetidas à vontade: é o jeito de
## enfrentar o que o estado do mundo não está pondo de pé agora.
##
## Cada missão acontece numa cópia de uma sala do mundo que é só do grupo:
## ninguém entra andando, ninguém volta depois de cair, e só sai quem
## cumpre ou morre. Regras em docs/04_Sistemas/Missoes e Sinal de Socorro.md.

## A região a que as missões pertencem (por enquanto o mundo tem uma só).
const REGION := &"hanged_vale"
const REGION_TITLE := "Vale dos Enforcados"

static var _missions: Array[MissionData] = []


static func all() -> Array[MissionData]:
	if _missions.is_empty():
		_missions = [
			MissionData.make(&"last_rites", "Últimos Ritos", "Derrube todas as carcaças da estrada",
				&"hanged_road", &"west", MissionData.Goal.CLEAR, 12, 30, [
					"Os da estrada ainda têm o que levavam nos bolsos. E o que levavam por dentro.",
					"Deite todos. Um que fique de pé acorda os outros.",
				]),
			MissionData.make(&"bone_debt", "Dívida de Ossos", "Limpe o ossário até o último",
				&"ossuary", &"top", MissionData.Goal.CLEAR, 18, 45, [
					"Lá embaixo os mortos antigos estão quietos. Os novos, não.",
					"Você desce por cima. Para subir, só quando não sobrar nenhum.",
				]),
			MissionData.make(&"one_body", "Um Corpo Só", "Derrube o Colosso de Carcaças",
				&"colossus_nave", &"west", MissionData.Goal.BOSS, 40, 120, [
					"Na nave elas se juntaram. Muitas carcaças, um corpo só.",
					"Sozinho você vira parte dele. Se a coisa apertar, acenda o sinal: alguém do Refúgio sempre deve alguma coisa.",
				]),
		]
	return _missions


static func find(mission_id: StringName) -> MissionData:
	for mission: MissionData in all():
		if mission.id == mission_id:
			return mission
	return null
