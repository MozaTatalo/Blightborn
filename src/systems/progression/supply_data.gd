class_name SupplyData
extends RefCounted
## Uma provisão vendida pela Coletora. Sem lógica: só dados.

enum Kind {
	## Carregada para a arena e usada na hora (ação use_item).
	CARRIED,
	## Gasta ao atravessar a Brecha; vale pela incursão inteira.
	RUN_BUFF,
}

var id: StringName
var title: String
var description: String
var cost: int
## Quantas cabem no alforje.
var max_count: int
var kind: Kind
## Para RUN_BUFF: chave de [HeroStats] (vazio = efeito próprio, ver quem usa).
var stat: StringName = &""
var amount: float = 0.0


static func make(supply_id: StringName, supply_title: String, supply_description: String, supply_cost: int,
		supply_max: int, supply_kind: Kind, supply_stat: StringName = &"", supply_amount: float = 0.0) -> SupplyData:
	var supply := SupplyData.new()
	supply.id = supply_id
	supply.title = supply_title
	supply.description = supply_description
	supply.cost = supply_cost
	supply.max_count = supply_max
	supply.kind = supply_kind
	supply.stat = supply_stat
	supply.amount = supply_amount
	return supply
