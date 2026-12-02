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


## A ficha do herói escolhido nesta máquina, como está agora.
static func local() -> HeroLoadout:
	var loadout := HeroLoadout.new()
	var data := HeroRoster.find(Profile.selected_hero)
	var hero_class := data.find_class(Profile.selected_class(data.id))
	loadout.hero_id = data.id
	loadout.class_id = hero_class.id
	for talent: TalentData in data.talents:
		var rank := HeroProgress.rank(data.id, talent.id)
		if rank > 0:
			loadout.ranks[talent.id] = rank
	for skill: SkillData in hero_class.skills:
		loadout.skill_levels[skill.id] = Profile.skill_level(data.id, hero_class.id, skill)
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
	return {"hero": String(hero_id), "class": String(class_id), "ranks": rank_data, "skills": level_data}


## Monta a ficha a partir do que veio da rede. Nada aqui é confiável:
## herói ou classe desconhecidos caem no padrão e os números são limitados.
static func from_dict(data: Dictionary) -> HeroLoadout:
	var loadout := HeroLoadout.new()
	var hero := HeroRoster.find(StringName(str(data.get("hero", ""))))
	loadout.hero_id = hero.id
	loadout.class_id = hero.find_class(StringName(str(data.get("class", "")))).id
	var rank_data: Variant = data.get("ranks")
	if rank_data is Dictionary:
		for talent: TalentData in hero.talents:
			if (rank_data as Dictionary).has(String(talent.id)):
				loadout.ranks[talent.id] = clampi(int(rank_data[String(talent.id)]), 0, 20)
	var level_data: Variant = data.get("skills")
	if level_data is Dictionary:
		for key: Variant in (level_data as Dictionary).keys().slice(0, 16):
			loadout.skill_levels[StringName(str(key))] = clampi(int(level_data[key]), 1, 3)
	return loadout
