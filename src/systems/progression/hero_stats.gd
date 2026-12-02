class_name HeroStats
extends RefCounted
## Bônus somados de um herói: nós da árvore + provisões da incursão.
##
## Chaves conhecidas (todas somam; as "_mult" e "_discount" são frações):
## max_health, max_stamina, damage_mult, heavy_mult, knockback_mult,
## dodge_discount, perfect_refund, heal_on_kill, wave_heal, mercy, ash_mult,
## attack_speed (golpes do combo mais rápidos), dash_mult e air_mult (dano do
## golpe correndo e do golpe no ar), skill_mult (dano das habilidades),
## dodge_haste (recarga da esquiva), dodge_reach, perfect_mana,
## mana_gain, cooldown_discount, start_mana (quartos de mana a mais no começo)
## e as que valem 1 quando o nó foi pego: combo_finisher, double_jump.
## Quem usa pergunta por [method value]; chave ausente vale 0.

var _values: Dictionary[StringName, float] = {}


## Bônus do herói [param data] com os nós da árvore dele e, se houver uma
## incursão em andamento, as provisões gastas nela.
static func compute(data: HeroData) -> HeroStats:
	var stats := HeroStats.new()
	for talent: TalentData in data.talents:
		stats.add(talent.stat, talent.amount * HeroProgress.rank(data.id, talent.id))
	if RunRecord.in_run:
		for supply_id: StringName in RunRecord.active_supplies:
			var supply := SupplyCatalog.find(supply_id)
			if supply != null and supply.stat != &"":
				stats.add(supply.stat, supply.amount)
	return stats


func add(stat: StringName, amount: float) -> void:
	if amount != 0.0:
		_values[stat] = value(stat) + amount


func value(stat: StringName) -> float:
	return _values.get(stat, 0.0)
