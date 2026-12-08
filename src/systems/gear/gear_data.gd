class_name GearData
extends RefCounted
## Uma peça de equipamento. Sem lógica: só dados.
##
## Os bônus usam as mesmas chaves do [HeroStats] (max_health, attack_power...),
## então uma peça nova não pede código novo: basta entrar no [GearCatalog].

## Onde a peça é vestida. Casas novas entram SEMPRE no fim: a conta guarda
## o número da casa. Anel, pulseira e brinco têm duas casas cada (a segunda,
## _2, nunca é a casa de uma peça: ver [method pair]).
##
## Aba Equipamentos (Italo, 2026-12-08): arma, cabeça, corpo, mãos, pés,
## ombros, capa, cinto, pernas. Aba Acessórios: colar (AMULET), 2 anéis,
## 2 pulseiras, 2 brincos.
enum Slot { WEAPON, HEAD, BODY, HANDS, FEET, AMULET, RING, SHOULDERS, CAPE, BELT, LEGS,
	RING_2, BRACELET, BRACELET_2, EARRING, EARRING_2 }

const SLOT_TITLES: Array[String] = ["Arma", "Cabeça", "Corpo", "Mãos", "Pés", "Colar", "Anel", "Ombros",
	"Capa", "Cinto", "Pernas", "Anel", "Pulseira", "Pulseira", "Brinco", "Brinco"]
## Casa de uma peça -> as casas onde ela pode ser vestida, em ordem.
const PAIRS: Dictionary[int, Array] = {
	Slot.RING: [Slot.RING, Slot.RING_2],
	Slot.BRACELET: [Slot.BRACELET, Slot.BRACELET_2],
	Slot.EARRING: [Slot.EARRING, Slot.EARRING_2],
}

var id: StringName
var title: String
var description: String
var slot: Slot
## chave de [HeroStats] -> quanto soma
var stats: Dictionary[StringName, float] = {}


static func make(gear_id: StringName, gear_title: String, gear_slot: Slot, gear_description: String,
		gear_stats: Dictionary[StringName, float] = {}) -> GearData:
	var gear := GearData.new()
	gear.id = gear_id
	gear.title = gear_title
	gear.slot = gear_slot
	gear.description = gear_description
	gear.stats = gear_stats
	return gear


## As casas onde uma peça de [param gear_slot] pode ir (uma só, ou o par).
static func pair(gear_slot: int) -> Array:
	return PAIRS.get(gear_slot, [gear_slot])


static func slot_title(gear_slot: int) -> String:
	return SLOT_TITLES[clampi(gear_slot, 0, SLOT_TITLES.size() - 1)]


## Os bônus em uma linha, para a ficha ("+15 vida máxima · +5% dano").
func stats_line() -> String:
	var parts: PackedStringArray = []
	for stat: StringName in stats:
		parts.append(_stat_text(stat, stats[stat]))
	return "   ·   ".join(parts)


static func _stat_text(stat: StringName, amount: float) -> String:
	match stat:
		&"max_health":
			return "%+d vida máxima" % roundi(amount)
		&"attack_power":
			return "%+d dano de ataque" % roundi(amount)
		&"special_power":
			return "%+d dano especial" % roundi(amount)
		&"defense":
			return "%+d defesa" % roundi(amount)
		&"crit_chance":
			return "%+d%% chance crítica" % roundi(amount * 100.0)
		&"crit_damage":
			return "%+d%% dano crítico" % roundi(amount * 100.0)
		&"mana_gain":
			return "%+d%% ganho de mana" % roundi(amount * 100.0)
		&"cooldown":
			return "%+d%% cooldown" % roundi(amount * 100.0)
		&"regen":
			return "+%s%% vida por segundo" % String.num(amount * 100.0, 1)
	return "%s %+.2f" % [stat, amount]
