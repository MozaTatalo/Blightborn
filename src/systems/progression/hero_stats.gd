class_name HeroStats
extends RefCounted
## Atributos do herói: nível + equipamento vestido (+ destraves da árvore).
## Ver docs/04_Sistemas/Atributos do Heroi.md.
##
## Só NOVE atributos crescem (Italo, 2026-12-08); todo o resto do herói é fixo:
## - por nível e equipamento (números): [code]max_health[/code] (soma em cima
##   da vida da classe), [code]attack_power[/code] (Dano de Ataque, golpes do Z),
##   [code]special_power[/code] (Dano Especial, as 4 habilidades),
##   [code]defense[/code] (ver [method damage_taken_mult]);
## - só por equipamento (frações, 1.0 = 100%): [code]crit_chance[/code] (sem
##   teto: acima de 1 vira crítico de 2º e 3º nível), [code]crit_damage[/code]
##   (bônus do crítico, nasce em +5%, teto +100%), [code]mana_gain[/code] (teto
##   +100%), [code]cooldown[/code] (recarga ÷ (1 + valor), teto 100%) e
##   [code]regen[/code] (fração da vida máxima por segundo, teto 1%).
##
## A árvore só destrava (valem 1 quando o nó foi pego): combo_finisher,
## signature_slots, unlock_side, unlock_rising, unlock_stab,
## unlock_dive (golpes direcionais, ver Hero.UNLOCK_STATS).
## Quem usa pergunta por [method value]; chave ausente vale 0.

## O Dano de Ataque e o Dano Especial no nível 1. Cada golpe tem um peso
## escondido: o dano da ficha do golpe ÷ este número (ex.: corte de 8 = 80%).
const BASE_POWER := 10.0
## Quanto cada nível acima do 1 soma (provisório, ajustar jogando).
const LEVEL_HEALTH := 5.0
const LEVEL_POWER := 1.0
const LEVEL_DEFENSE := 1.0
## Bônus do crítico que todo herói já tem (Italo, 2026-12-08).
const BASE_CRIT_DAMAGE := 0.05
## Tetos (Italo, 2026-12-08).
const CRIT_DAMAGE_CAP := 1.0
const MANA_GAIN_CAP := 1.0
const COOLDOWN_CAP := 1.0
const REGEN_CAP := 0.01
## O crítico vai até o 3º nível (chance acima de 200%).
const MAX_CRIT_TIER := 3

var _values: Dictionary[StringName, float] = {}


## Atributos do herói [param data]: os do nível, os destraves da árvore e o
## equipamento vestido.
##
## Com [param loadout] (herói de outro jogador, ou o oficial no servidor),
## nível, nós e peças vêm da ficha dele.
static func compute(data: HeroData, loadout: HeroLoadout = null) -> HeroStats:
	var stats := HeroStats.new()
	var level := loadout.level if loadout != null else HeroProgress.level(data.id)
	stats.add_level(level)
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
	return stats


func add(stat: StringName, amount: float) -> void:
	if amount != 0.0:
		_values[stat] = value(stat) + amount


## O que o nível dá sozinho (o resto começa em 0, menos o bônus do crítico).
func add_level(level: int) -> void:
	var above := float(maxi(level, 1) - 1)
	add(&"max_health", LEVEL_HEALTH * above)
	add(&"attack_power", BASE_POWER + LEVEL_POWER * above)
	add(&"special_power", BASE_POWER + LEVEL_POWER * above)
	add(&"defense", LEVEL_DEFENSE * above)
	add(&"crit_damage", BASE_CRIT_DAMAGE)


## Por quanto o dano recebido é multiplicado: 100 / (100 + Defesa). 100 de
## Defesa corta metade; nunca chega a zero.
func damage_taken_mult() -> float:
	return 100.0 / (100.0 + maxf(value(&"defense"), 0.0))


## Multiplicador do golpe do Z (peso escondido já vem no dano da ficha).
func attack_scale() -> float:
	return maxf(value(&"attack_power"), 0.0) / BASE_POWER


## Multiplicador das batidas das 4 habilidades.
func special_scale() -> float:
	return maxf(value(&"special_power"), 0.0) / BASE_POWER


func crit_chance() -> float:
	return maxf(value(&"crit_chance"), 0.0)


func crit_damage() -> float:
	return clampf(value(&"crit_damage"), 0.0, CRIT_DAMAGE_CAP)


func mana_gain() -> float:
	return clampf(value(&"mana_gain"), 0.0, MANA_GAIN_CAP)


## Por quanto o tempo de recarga é dividido (100% = volta 2x mais rápido).
func cooldown_divisor() -> float:
	return 1.0 + clampf(value(&"cooldown"), 0.0, COOLDOWN_CAP)


## Fração da vida máxima que volta por segundo.
func regen() -> float:
	return clampf(value(&"regen"), 0.0, REGEN_CAP)


## Sorteia o nível do crítico (0 = sem crítico) para a chance [param chance]:
## até 100% é a chance do 1º; o que passa de 100% é a do 2º, e de 200%, a do 3º.
static func roll_crit(chance: float) -> int:
	if chance <= 0.0:
		return 0
	var sure := mini(floori(chance), MAX_CRIT_TIER)
	if sure >= MAX_CRIT_TIER:
		return MAX_CRIT_TIER
	return sure + (1 if randf() < chance - float(sure) else 0)


## Dano de um golpe que deu crítico de nível [param tier]: o bônus se aplica
## uma vez por nível (com +100%: 2x, 4x, 8x). Todo crítico soma pelo menos
## 1 por nível: o bônus pequeno não some no arredondamento (Italo, 2026-12-17).
static func crit_amount(amount: int, tier: int, bonus: float) -> int:
	if tier <= 0:
		return amount
	return maxi(roundi(amount * pow(1.0 + bonus, tier)), amount + tier)


func value(stat: StringName) -> float:
	return _values.get(stat, 0.0)
