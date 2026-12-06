class_name ServerRaidFires
extends RefCounted
## Os grupos sentados nas fogueiras das raids (decisão do Italo, 2026-12-06).
##
## Cada raid tem uma fogueira numa sala segura do mundo aberto
## ([member MissionData.fire_room]). Quem senta nela cria um grupo ou entra
## num que já está lá; quem acendeu o grupo é o líder e é ele quem manda
## descer. Levantar, sair da sala ou cair do jogo tira a pessoa do grupo; o
## grupo que fica sem ninguém se desfaz, e o que perde o líder passa a
## liderança para quem sentou primeiro depois dele.
##
## Aqui só se guarda quem está com quem. Quem leva o grupo para a raid é o
## [code]NetServer[/code].

## Um grupo à volta da fogueira.
class Party:
	extends RefCounted
	var key: StringName
	var mission: MissionData
	## Ids dos jogadores, na ordem em que sentaram (o primeiro é o líder).
	var members: Array[int] = []

	func leader() -> int:
		return members[0] if not members.is_empty() else -1

	func full() -> bool:
		return members.size() >= ServerMission.GROUP_MAX


var _parties: Dictionary[StringName, Party] = {}
var _serial: int = 0


## O grupo de [param player_id], ou [code]null[/code].
func party_of(player_id: int) -> Party:
	for party: Party in _parties.values():
		if player_id in party.members:
			return party
	return null


func find(key: StringName) -> Party:
	return _parties.get(key)


## Acende um grupo novo da raid [param mission] com [param player_id] de líder.
func create(mission: MissionData, player_id: int) -> Party:
	leave(player_id)
	_serial += 1
	var party := Party.new()
	party.key = StringName("fire_%d" % _serial)
	party.mission = mission
	party.members.append(player_id)
	_parties[party.key] = party
	return party


## Senta [param player_id] no grupo [param key]. Devolve se coube.
func join(key: StringName, player_id: int) -> bool:
	var party := find(key)
	if party == null or party.full() or player_id in party.members:
		return false
	leave(player_id)
	party.members.append(player_id)
	return true


## Levanta [param player_id] do grupo em que estiver. Devolve se estava num.
func leave(player_id: int) -> bool:
	var party := party_of(player_id)
	if party == null:
		return false
	party.members.erase(player_id)
	if party.members.is_empty():
		_parties.erase(party.key)
	return true


## O grupo desceu: some da fogueira.
func disband(key: StringName) -> void:
	_parties.erase(key)


## O primeiro grupo com lugar na fogueira da sala [param room_id].
func first_open(room_id: StringName) -> Party:
	for party: Party in _parties.values():
		if party.mission.fire_room == room_id and not party.full():
			return party
	return null


func all() -> Array[Party]:
	var out: Array[Party] = []
	out.assign(_parties.values())
	return out
