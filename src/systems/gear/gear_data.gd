class_name GearData
extends RefCounted
## Uma peça de equipamento. Sem lógica: só dados.
##
## Os bônus usam as mesmas chaves do [HeroStats] (max_health, attack_power...),
## então uma peça nova não pede código novo: basta entrar no [GearCatalog].

## Onde a peça é vestida. A ordem é a da tela de inventário.
enum Slot { WEAPON, HEAD, BODY, HANDS, FEET, AMULET, RING }

const SLOT_TITLES: Array[String] = ["Arma", "Cabeça", "Corpo", "Mãos", "Pés", "Amuleto", "Anel"]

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
