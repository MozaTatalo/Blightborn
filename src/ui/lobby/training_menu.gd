class_name TrainingMenu
extends ListMenu
## Quadro do Pátio de Treino: troca o nível de cada habilidade da classe em
## uso, de graça e só enquanto durar o treino. Confirmar numa linha passa
## para o nível seguinte e, depois do último, volta ao 1.


func _build() -> void:
	var hero_data := HeroRoster.find(Profile.selected_hero)
	var hero_class := hero_data.find_class(Profile.selected_class(hero_data.id))
	title = "TREINO  ·  %s" % hero_class.title.to_upper()
	subtitle = "aqui nada custa: sem mana, sem recarga, tudo no nível máximo"
	add_header("Confirmar troca o nível da habilidade")
	for skill: SkillData in hero_class.skills:
		var level := Profile.skill_level(hero_data.id, hero_class.id, skill)
		var marks := "●".repeat(level) + "○".repeat(skill.max_level() - level)
		add_row(skill.id, "%s  %s  %s" % [skill.tier_name(), skill.title, marks], skill.at_level(level).description,
			"nível %d de %d" % [level, skill.max_level()], skill.max_level() <= 1)


func _choose(row: Dictionary) -> void:
	var hero_data := HeroRoster.find(Profile.selected_hero)
	var hero_class := hero_data.find_class(Profile.selected_class(hero_data.id))
	for skill: SkillData in hero_class.skills:
		if skill.id == row["id"]:
			var level := Profile.skill_level(hero_data.id, hero_class.id, skill)
			Profile.set_practice_level(hero_data.id, hero_class.id, skill, level % skill.max_level() + 1)
			Sfx.play(&"bell", -10.0)
			refresh()
