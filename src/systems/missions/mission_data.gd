class_name MissionData
extends RefCounted
## Uma missão predefinida: objetivo fixo, sala fixa, falas fixas. Sem lógica: só dados.

enum Goal {
	## Derrubar todos os moradores da sala.
	CLEAR,
	## Derrubar o chefe da sala.
	BOSS,
}

var id: StringName
var title: String
## O que fazer, em uma linha.
var objective: String
## Sala do [WorldAtlas] em que a missão acontece (uma cópia só do grupo).
var room: StringName
## Passagem da sala por onde o grupo chega.
var entry: StringName
var goal: Goal
## Prêmio de quem termina: cinzas guardadas e experiência.
var ashes: int
var xp: int
## O que a Coletora diz antes de o herói atravessar, sempre igual.
var briefing: Array[String] = []


static func make(mission_id: StringName, mission_title: String, mission_objective: String, mission_room: StringName,
		mission_entry: StringName, mission_goal: Goal, mission_ashes: int, mission_xp: int,
		mission_briefing: Array[String]) -> MissionData:
	var mission := MissionData.new()
	mission.id = mission_id
	mission.title = mission_title
	mission.objective = mission_objective
	mission.room = mission_room
	mission.entry = mission_entry
	mission.goal = mission_goal
	mission.ashes = mission_ashes
	mission.xp = mission_xp
	mission.briefing = mission_briefing
	return mission
