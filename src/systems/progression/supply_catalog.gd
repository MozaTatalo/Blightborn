class_name SupplyCatalog
extends RefCounted
## O que a Coletora vende. Tudo é pouco e caro de propósito.

const BANDAGE := &"bandage"
const VOTIVE_CANDLE := &"votive_candle"

## Ataduras que cada pessoa leva ao sair do Refúgio (mundo ou missão). O
## número é fixo: o resto fica no estoque do Refúgio, a salvo.
const BANDAGE_CARRY := 3
## Ataduras que cabem no estoque do Refúgio.
const BANDAGE_STOCK := 12
## Vida recuperada por atadura.
const BANDAGE_HEAL := 35
## Fração das cinzas que a vela votiva salva na morte.
const CANDLE_KEEP := 0.5

static var _supplies: Array[SupplyData] = []


static func all() -> Array[SupplyData]:
	if _supplies.is_empty():
		_supplies = [
			SupplyData.make(BANDAGE, "Atadura",
				"Recupera %d de vida. Você sai do Refúgio com até %d; o resto fica no estoque. As que levar se perdem se você morrer." % [BANDAGE_HEAL, BANDAGE_CARRY],
				6, BANDAGE_STOCK, SupplyData.Kind.CARRIED),
			SupplyData.make(VOTIVE_CANDLE, "Vela Votiva", "Se você morrer na próxima saída, metade das cinzas volta.",
				8, 1, SupplyData.Kind.RUN_BUFF),
		]
	return _supplies


static func find(supply_id: StringName) -> SupplyData:
	for supply: SupplyData in all():
		if supply.id == supply_id:
			return supply
	return null
