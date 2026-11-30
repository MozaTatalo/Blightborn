class_name SupplyCatalog
extends RefCounted
## O que a Coletora vende. Tudo é pouco e caro de propósito.

const BANDAGE := &"bandage"
const BLADE_OIL := &"blade_oil"
const VOTIVE_CANDLE := &"votive_candle"

## Vida recuperada por atadura.
const BANDAGE_HEAL := 35
## Fração das cinzas que a vela votiva salva na morte.
const CANDLE_KEEP := 0.5

static var _supplies: Array[SupplyData] = []


static func all() -> Array[SupplyData]:
	if _supplies.is_empty():
		_supplies = [
			SupplyData.make(BANDAGE, "Atadura", "Na arena, Q recupera %d de vida. Perdida se você morrer." % BANDAGE_HEAL,
				6, 3, SupplyData.Kind.CARRIED),
			SupplyData.make(BLADE_OIL, "Óleo de Lâmina", "+20% de dano na próxima incursão.",
				10, 1, SupplyData.Kind.RUN_BUFF, &"damage_mult", 0.2),
			SupplyData.make(VOTIVE_CANDLE, "Vela Votiva", "Se você morrer na próxima incursão, metade das cinzas volta.",
				8, 1, SupplyData.Kind.RUN_BUFF),
		]
	return _supplies


static func find(supply_id: StringName) -> SupplyData:
	for supply: SupplyData in all():
		if supply.id == supply_id:
			return supply
	return null
