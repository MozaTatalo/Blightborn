class_name HeroStats
extends RefCounted
## Bônus somados de um herói: nós da árvore + equipamento vestido + provisões
## da incursão.
##
## Chaves conhecidas (todas somam; as "_mult" e "_discount" são frações):
## max_health, damage_mult, heavy_mult, knockback_mult,
## heal_on_kill, wave_heal, mercy, ash_mult,
## attack_speed (golpes do combo mais rápidos), dash_mult e air_mult (dano do
## golpe correndo e do golpe no ar), skill_mult (dano das habilidades),
## dodge_haste (recarga da esquiva), dodge_reach, perfect_mana,
## mana_gain, cooldown_discount, start_mana (quartos de mana a mais no começo)
## defense (fração do dano recebido que some),
## dir_side, dir_up e dir_down (graus do golpe direcional: 1 libera, os
## seguintes somam [constant DIRECTIONAL_STEP] de dano naquele golpe)
## e as que valem 1 quando o nó foi pego: combo_finisher, double_jump.
## Quem usa pergunta por [method value]; chave ausente vale 0.

## Dano a mais num golpe direcional por grau além do que libera.
const DIRECTIONAL_STEP := 0.15
## Teto da defesa: nunca tira mais que esta fração do dano.
const DEFENSE_CAP := 0.6
## Chave do grau de cada golpe direcional ([ClassData]).
const DIRECTIONAL_STATS: Dictionary[StringName, StringName] = {
	&"side": &"dir_side", &"up": &"dir_up", &"down": &"dir_down",
}

var _values: Dictionary[StringName, float] = {}


## Bônus do herói [param data] com os nós da árvore dele e, se houver uma
## incursão em andamento, as provisões gastas nela.
##
## Com [param loadout] (herói de outro jogador, ou o oficial no servidor),
## os nós e as provisões vêm da ficha dele.
static func compute(data: HeroData, loadout: HeroLoadout = null) -> HeroStats:
	var stats := HeroStats.new()
	for talent: TalentData in data.talents:
		var rank := loadout.rank(talent.id) if loadout != null else HeroProgress.rank(data.id, talent.id)
		stats.add(talent.stat, talent.amount * rank)
	var pieces: Array[GearData] = []
	if loadout != null:
		for gear_id: StringName in loadout.gear:
			if GearCatalog.find(gear_id) != null:
				pieces.append(GearCatalog.find(gear_id))
	else:
		pieces = Profile.state.equipped_gear(data.id)
	for piece: GearData in pieces:
		for stat: StringName in piece.stats:
			stats.add(stat, piece.stats[stat])
	var supplies: Array[StringName] = []
	if loadout != null:
		supplies = loadout.supplies
	elif RunRecord.in_run:
		supplies = RunRecord.active_supplies
	for supply_id: StringName in supplies:
		var supply := SupplyCatalog.find(supply_id)
		if supply != null and supply.stat != &"":
			stats.add(supply.stat, supply.amount)
	return stats


func add(stat: StringName, amount: float) -> void:
	if amount != 0.0:
		_values[stat] = value(stat) + amount


## Graus do golpe direcional [param key] (0 = ainda trancado).
func directional_rank(key: StringName) -> int:
	return roundi(value(DIRECTIONAL_STATS.get(key, &"")))


## Dano a mais (fração) do golpe direcional [param key].
func directional_bonus(key: StringName) -> float:
	return maxi(directional_rank(key) - 1, 0) * DIRECTIONAL_STEP


## Por quanto o dano recebido é multiplicado (1 = sem defesa).
func damage_taken_mult() -> float:
	return 1.0 - clampf(value(&"defense"), 0.0, DEFENSE_CAP)


func value(stat: StringName) -> float:
	return _values.get(stat, 0.0)
