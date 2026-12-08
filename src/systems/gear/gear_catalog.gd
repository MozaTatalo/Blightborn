class_name GearCatalog
extends RefCounted
## Todas as peças de equipamento que existem.
##
## PROVISÓRIO: o jogo ainda não tem equipamento de verdade. As peças
## daqui são de teste (nome, texto e números inventados só para exercitar o
## inventário); só chegam à conta pela linha de teste do Pátio de Treino.

const TEST_PIECES: Array[StringName] = [&"test_blade", &"test_hood", &"test_charm", &"test_ring", &"test_ring"]

static var _gear: Array[GearData] = []


static func all() -> Array[GearData]:
	if _gear.is_empty():
		_gear = [
			GearData.make(&"test_blade", "Lâmina de Teste", GearData.Slot.WEAPON,
				"Peça provisória, só para testar o inventário.", {&"attack_power": 3.0, &"crit_chance": 0.25}),
			GearData.make(&"test_hood", "Capuz de Teste", GearData.Slot.HEAD,
				"Peça provisória, só para testar o inventário.", {&"max_health": 15.0, &"defense": 20.0}),
			GearData.make(&"test_charm", "Colar de Teste", GearData.Slot.AMULET,
				"Peça provisória, só para testar o inventário.", {&"mana_gain": 0.10, &"cooldown": 0.20, &"regen": 0.005}),
			GearData.make(&"test_ring", "Anel de Teste", GearData.Slot.RING,
				"Peça provisória, só para testar o inventário.", {&"defense": 5.0}),
		]
	return _gear


static func find(gear_id: StringName) -> GearData:
	for gear: GearData in all():
		if gear.id == gear_id:
			return gear
	return null
