class_name RoomState
extends RefCounted
## O que mudou numa sala desde que o mundo "acordou": quem já morreu e
## quando o chefe caiu. Só números e nomes, nada de nós.
##
## É o pedaço do mundo que, no co-op, pertence ao servidor: todos os
## jogadores de uma sala enxergam o mesmo [RoomState]. Por isso ele sabe
## virar dicionário ([method to_dict]) e voltar ([method from_dict]).

## Moradores comuns mortos (id do [RoomSpawn]).
var dead: Dictionary[StringName, bool] = {}
## Hora (relógio do sistema, em s) em que o chefe caiu; -1 = está de pé.
var boss_defeated_at: float = -1.0


func is_dead(spawn_id: StringName) -> bool:
	return dead.has(spawn_id)


## Os moradores comuns voltam; o chefe segue o relógio dele.
func revive_common() -> void:
	dead.clear()


func to_dict() -> Dictionary:
	var names: Array[String] = []
	for spawn_id: StringName in dead:
		names.append(String(spawn_id))
	return {"dead": names, "boss_defeated_at": boss_defeated_at}


static func from_dict(data: Dictionary) -> RoomState:
	var state := RoomState.new()
	for spawn_id: Variant in data.get("dead", []):
		state.dead[StringName(str(spawn_id))] = true
	state.boss_defeated_at = float(data.get("boss_defeated_at", -1.0))
	return state
