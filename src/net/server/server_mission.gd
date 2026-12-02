class_name ServerMission
extends RefCounted
## Uma missão em andamento no servidor: a sala só do grupo, o progresso e o
## Sinal de Socorro.
##
## Quem pede a missão entra com as ataduras contadas de sempre. Se o grupo
## acende o Sinal de Socorro, a missão aparece no mural do Refúgio; quem
## responde entra com metade das ataduras e fica até o fim.

## Quantos cabem numa missão, contando quem respondeu ao sinal.
const GROUP_MAX := 4
## Missão criada em que ninguém chegou é desfeita depois disto (s).
const EMPTY_PATIENCE := 30.0

var key: StringName
var data: MissionData
var room: ServerRoom
## O Sinal de Socorro está aceso, e quem o acendeu.
var sos: bool = false
var caller: String = ""
var done: bool = false
var created_at: float = 0.0


## Ataduras de quem responde ao sinal: metade, arredondada para cima.
static func helper_bandages(carry: int = SupplyCatalog.BANDAGE_CARRY) -> int:
	return ceili(carry / 2.0)


## Na missão só há a praga: os Saqueadores da planta não contam.
func total() -> int:
	if data.goal == MissionData.Goal.BOSS:
		return 1
	var count := 0
	for spawn: RoomSpawn in room.layout.spawns:
		if spawn.kind != RoomSpawn.RAIDER and not spawn.global_boss:
			count += 1
	return count


func progress() -> int:
	if data.goal == MissionData.Goal.CLEAR:
		return room.fallen.size()
	for index: int in room.layout.spawns.size():
		if room.layout.spawns[index].is_boss and not room.layout.spawns[index].global_boss and room.fallen.has(index):
			return 1
	return 0


func complete() -> bool:
	return room.layout != null and progress() >= total()


## Há lugar para mais um.
func open() -> bool:
	return not done and room.players.size() < GROUP_MAX


## A missão como aparece no mural do Refúgio.
func board_entry() -> Dictionary:
	return {"key": String(key), "mission": String(data.id), "caller": caller, "players": room.players.size()}


## A missão como viaja para quem está nela.
func state(helper: bool) -> Dictionary:
	return {"id": String(data.id), "progress": progress(), "total": total(), "sos": sos, "helper": helper}
