class_name ServerMission
extends RefCounted
## Uma missão em andamento no servidor: a sala em que o grupo está, o
## progresso e o Sinal de Socorro.
##
## A missão é uma fila de salas ([MissionRooms]), uma viva por vez
## ([member room]). Limpa a sala, a passagem da frente abre; quando todos os
## vivos do grupo se juntam nela, a sala seguinte nasce e vão todos juntos. A
## última guarda o final: um chefe, ou uma defesa contra o relógio.
##
## Quem pede a missão entra com as ataduras contadas de sempre. Se o grupo
## acende o Sinal de Socorro, a missão aparece no mural do Refúgio; quem
## responde entra com metade das ataduras, na sala em que o grupo estiver,
## e fica até o fim.

## Quantos cabem numa missão, contando quem respondeu ao sinal.
const GROUP_MAX := 4
## Missão sem ninguém (o jogo fechou no caminho) é desfeita depois disto (s).
const EMPTY_PATIENCE := 30.0

var key: StringName
var data: MissionData
## Sala em que a missão está agora e o número dela (0 = a primeira).
var room: ServerRoom
var stage: int = 0
## O Sinal de Socorro está aceso, e quem o acendeu.
var sos: bool = false
var caller: String = ""
var done: bool = false
var created_at: float = 0.0
## Desde quando (s) não há ninguém nela (0 = há alguém).
var empty_since: float = 0.0
## Quantos do grupo estão na passagem da frente e quantos precisam estar.
var at_gate: Vector2i = Vector2i.ZERO


## Ataduras de quem responde ao sinal: metade, arredondada para cima.
static func helper_bandages(carry: int = SupplyCatalog.BANDAGE_CARRY) -> int:
	return ceili(carry / 2.0)


func last_stage() -> bool:
	return stage >= data.rooms - 1


func defending() -> bool:
	return last_stage() and data.goal == MissionData.Goal.DEFEND


## Quantos precisam cair nesta sala. Na defesa a conta é o relógio.
func total() -> int:
	if defending():
		return ceili(data.defend_seconds)
	return room.stage_total() if room.layout != null else 0


func progress() -> int:
	if defending():
		return clampi(floori(room.defence_clock), 0, total())
	return room.stage_fallen()


## A sala de agora foi limpa (a passagem da frente pode abrir).
func stage_cleared() -> bool:
	return room.layout != null and not defending() and room.stage_fallen() >= room.stage_total()


## O chefe da última sala caiu.
func boss_down() -> bool:
	if not last_stage() or data.goal != MissionData.Goal.BOSS or room.layout == null:
		return false
	for index: int in room.layout.spawns.size():
		if room.layout.spawns[index].is_boss and room.fallen.has(index):
			return true
	return false


## A defesa chegou ao fim do relógio com a pira de pé.
func defence_held() -> bool:
	return defending() and room.defence_clock >= data.defend_seconds and room.ward != null \
		and not room.ward.health.is_dead


## Há lugar para mais um.
func open() -> bool:
	return not done and room.players.size() < GROUP_MAX


## A missão como aparece no mural do Refúgio.
func board_entry() -> Dictionary:
	return {"key": String(key), "mission": String(data.id), "caller": caller, "players": room.players.size(),
		"stage": stage + 1}


## A missão como viaja para quem está nela.
func state(helper: bool) -> Dictionary:
	var out := {
		"id": String(data.id), "stage": stage + 1, "progress": progress(), "total": total(), "sos": sos,
		"helper": helper, "open": room.layout != null and room.layout.gate_open,
		"at_gate": at_gate.x, "group": at_gate.y,
	}
	if defending() and room.ward != null:
		out["ward"] = roundi(room.ward.ratio() * 100.0)
	return out
