class_name MissionData
extends RefCounted
## Uma missão predefinida: uma sequência de salas próprias, um final fixo e
## falas fixas. Sem lógica: só dados.
##
## As salas ficam em [MissionRooms]. Em cada uma é preciso derrubar todos
## para a passagem da frente abrir; a última sala é o final ([member goal]).

enum Goal {
	## A última sala guarda um chefe: derrubá-lo cumpre a missão.
	BOSS,
	## A última sala guarda algo a defender por [member defend_seconds].
	DEFEND,
}

var id: StringName
var title: String
## O que fazer, em uma linha.
var objective: String
## Quantas salas a missão tem, contando a do final.
var rooms: int = 3
var goal: Goal
## Final de defesa: quanto tempo (s) o grupo precisa segurar.
var defend_seconds: float = 90.0
## Prêmio de quem termina: cinzas guardadas e experiência.
var ashes: int
var xp: int
## O que a Abigail diz antes de o herói atravessar, sempre igual.
var briefing: Array[String] = []
## Sala do mundo aberto com a fogueira desta raid (&"" = ainda sem porta no
## mapa: a raid existe, mas ninguém chega a ela).
var fire_room: StringName = &""
## Raid que precisa estar cumprida antes desta (as raids vão em fila).
var after: StringName = &""
## Quem se vence no fim, para a fogueira e as placas.
var boss_title: String = ""


static func make(mission_id: StringName, mission_title: String, mission_objective: String, mission_rooms: int,
		mission_goal: Goal, mission_ashes: int, mission_xp: int, mission_briefing: Array[String]) -> MissionData:
	var mission := MissionData.new()
	mission.id = mission_id
	mission.title = mission_title
	mission.objective = mission_objective
	mission.rooms = mission_rooms
	mission.goal = mission_goal
	mission.ashes = mission_ashes
	mission.xp = mission_xp
	mission.briefing = mission_briefing
	return mission


## Pode-se fazer esta raid com a conta [param state]? (a anterior da fila cumprida)
func unlocked(state: AccountState) -> bool:
	return after == &"" or (state != null and state.mission_count(after) > 0)


## Nome da sala de número [param stage] (0 = a primeira).
func room_id(stage: int) -> StringName:
	return MissionRooms.room_id(id, stage)


## O final em poucas palavras, para o mural.
func goal_text() -> String:
	if goal == Goal.BOSS and boss_title != "":
		return "chefe: %s" % boss_title
	return "chefe no fim" if goal == Goal.BOSS else "defesa no fim"
