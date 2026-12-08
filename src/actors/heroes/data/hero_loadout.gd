class_name HeroLoadout
extends RefCounted
## Com o que um herói entra em cena: quem é, a classe, os nós da árvore e o
## nível de cada habilidade.
##
## O herói do próprio jogador lê isso ao vivo do [code]Profile[/code] e do
## [code]HeroProgress[/code] (sem ficha, é o que o [Hero] faz). Esta ficha
## existe para montar o herói de OUTRO jogador: no servidor, que simula
## todos, e na tela de quem o vê. Viaja pela rede como dicionário.

var hero_id: StringName = &"wanderer"
var class_id: StringName = &""
## nó da árvore -> nível
var ranks: Dictionary[StringName, int] = {}
## habilidade -> nível
var skill_levels: Dictionary[StringName, int] = {}
## Provisões gastas na incursão em curso (valem como bônus).
var supplies: Array[StringName] = []
## Peças de equipamento vestidas.
var gear: Array[StringName] = []
## Nível do herói (dá Vida, Dano de Ataque, Dano Especial e Defesa).
var level: int = 1
## Barreiras do mapa que ainda prendem este herói ([WorldKeys.lock_mask]).
var lock_mask: int = 0


## A ficha do herói escolhido nesta máquina, como está agora.
static func local() -> HeroLoadout:
	var loadout := HeroLoadout.new()
	var data := HeroRoster.find(Profile.selected_hero)
	var hero_class := data.find_class(Profile.selected_class(data.id))
	loadout.hero_id = data.id
	loadout.class_id = hero_class.id
	loadout.level = HeroProgress.level(data.id)
	for talent: TalentData in data.talents:
		var rank := HeroProgress.rank(data.id, talent.id)
		if rank > 0:
			loadout.ranks[talent.id] = rank
	for skill: SkillData in hero_class.skills:
		loadout.skill_levels[skill.id] = Profile.skill_level(data.id, hero_class.id, skill)
	for piece: GearData in Profile.state.equipped_gear(data.id):
		loadout.gear.append(piece.id)
	loadout.lock_mask = WorldKeys.lock_mask(Profile.state)
	return loadout


## A ficha do herói escolhido na conta [param account] (servidor).
static func from_account(account: AccountState) -> HeroLoadout:
	var loadout := HeroLoadout.new()
	var data := HeroRoster.find(account.selected_hero)
	var hero_class := data.find_class(account.selected_class(data.id))
	loadout.hero_id = data.id
	loadout.class_id = hero_class.id
	loadout.level = account.level(data.id)
	for talent: TalentData in data.talents:
		var owned := account.rank(data.id, talent.id)
		if owned > 0:
			loadout.ranks[talent.id] = owned
	for skill: SkillData in hero_class.skills:
		var owned := account.rank(data.id, TalentData.skill_node_id(hero_class.id, skill.id))
		loadout.skill_levels[skill.id] = clampi(1 + owned, 1, skill.max_level())
	for piece: GearData in account.equipped_gear(data.id):
		loadout.gear.append(piece.id)
	loadout.lock_mask = WorldKeys.lock_mask(account)
	return loadout


func rank(node_id: StringName) -> int:
	return ranks.get(node_id, 0)


func skill_level(skill: SkillData) -> int:
	return clampi(skill_levels.get(skill.id, 1), 1, skill.max_level())


func to_dict() -> Dictionary:
	var rank_data := {}
	for id: StringName in ranks:
		rank_data[String(id)] = ranks[id]
	var level_data := {}
	for id: StringName in skill_levels:
		level_data[String(id)] = skill_levels[id]
	var supply_data: Array[String] = []
	for id: StringName in supplies:
		supply_data.append(String(id))
	var gear_data: Array[String] = []
	for id: StringName in gear:
		gear_data.append(String(id))
	return {"hero": String(hero_id), "class": String(class_id), "ranks": rank_data, "skills": level_data,
		"supplies": supply_data, "gear": gear_data, "level": level}


## Monta a ficha a partir do que veio da rede. Nada aqui é confiável:
## herói ou classe desconhecidos caem no padrão e os números são limitados.
static func from_dict(data: Dictionary) -> HeroLoadout:
	var loadout := HeroLoadout.new()
	var hero := HeroRoster.find(StringName(str(data.get("hero", ""))))
	loadout.hero_id = hero.id
	loadout.class_id = hero.find_class(StringName(str(data.get("class", "")))).id
	loadout.level = clampi(int(data.get("level", 1)), 1, LevelCurve.MAX_LEVEL)
	var rank_data: Variant = data.get("ranks")
	if rank_data is Dictionary:
		for talent: TalentData in hero.talents:
			if (rank_data as Dictionary).has(String(talent.id)):
				loadout.ranks[talent.id] = clampi(int(rank_data[String(talent.id)]), 0, 20)
	var level_data: Variant = data.get("skills")
	if level_data is Dictionary:
		for key: Variant in (level_data as Dictionary).keys().slice(0, 16):
			loadout.skill_levels[StringName(str(key))] = clampi(int(level_data[key]), 1, 3)
	var supply_data: Variant = data.get("supplies")
	if supply_data is Array:
		for id: Variant in (supply_data as Array).slice(0, 8):
			if SupplyCatalog.find(StringName(str(id))) != null:
				loadout.supplies.append(StringName(str(id)))
	var gear_data: Variant = data.get("gear")
	if gear_data is Array:
		for id: Variant in (gear_data as Array).slice(0, GearData.Slot.size()):
			if GearCatalog.find(StringName(str(id))) != null:
				loadout.gear.append(StringName(str(id)))
	return loadout
